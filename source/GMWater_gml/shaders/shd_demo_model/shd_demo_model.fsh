// The demo's models. Kinds: 0 painted, 1 planks, 2 sails, 3 gives light, 4 ground, 5 leaves, 6 fish, 7 coral, 8 rock (its number: how clear its layers are), 9 smooth and
// shiny, 10 a painted wall.
precision highp float;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_kind;
varying vec3 v_shadow;
varying vec3 v_local;
uniform vec3 u_eye;
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;
uniform vec3 u_shallow;
uniform vec3 u_deep;
uniform vec3 u_fog;         // what the water looks like from inside
uniform vec4 u_water;       // its height, light patterns, 1 / their size, is the camera in it
uniform vec4 u_haze;        // the air's haze, is this what is seen through the surface, wet deck, lightning
uniform vec4 u_lamp;        // where the lantern is, how bright
uniform vec4 u_shade;       // is there a shadow picture, one texel, 0, 0
uniform sampler2D u_caustics;
uniform sampler2D u_shadow_map;

float dice(vec2 p)
{
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float soft(vec2 p)
{
    vec2 c = floor(p);
    vec2 f = p - c;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(dice(c), dice(c + vec2(1.0, 0.0)), f.x), mix(dice(c + vec2(0.0, 1.0)), dice(c + vec2(1.0, 1.0)), f.x), f.y);
}
float lit_at(vec2 at, float z)
{
    vec4 c = texture2D(u_shadow_map, at);
    return step(z, dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)) + 0.0012);
}
// The grain of stone at a place: large, middle and fine, times part; its slope is added to slope.
vec3 stone(vec2 on, float close, inout vec2 slope, float part)
{
    float large = soft(on * 0.55);
    float mid = soft(on * 1.9 + 7.0);
    float fine = soft(on * 6.5 + 3.0);
    float e = 0.13;
    vec2 a = vec2(soft((on + vec2(e, 0.0)) * 1.9 + 7.0) - mid, soft((on + vec2(0.0, e)) * 1.9 + 7.0) - mid) * 2.6;
    vec2 b = vec2(soft((on + vec2(e * 0.3, 0.0)) * 6.5 + 3.0) - fine, soft((on + vec2(0.0, e * 0.3)) * 6.5 + 3.0) - fine) * 1.3;
    slope += (a + b * close) * part;
    return vec3(large, mid, fine) * part;
}

void main()
{
    vec3 n = normalize(v_normal);
    vec3 to = v_world - u_eye;
    float away = length(to);
    vec3 look = to / away;
    float kind = floor(v_kind.x + 0.5);
    vec3 paint = v_colour.rgb;
    float shine = 0.12;
    float thin = 0.0;
    if (kind == 2.0 || kind == 5.0 || kind == 6.0) { if (dot(n, look) > 0.0) n = -n; thin = kind == 2.0 ? 0.55 : 0.4; if (kind == 6.0) thin = 0.1; }
    if (kind == 1.0)
    {
        // planks along the ship
        float row = v_kind.y * 1.0;
        float gap = abs(fract(row) - 0.5) * 2.0;
        float butt = fract(v_local.x * 0.21 + dice(vec2(floor(row), 3.0)));
        paint *= 0.80 + 0.32 * dice(vec2(floor(row), floor(v_local.x * 0.21 + dice(vec2(floor(row), 3.0)))));
        paint *= 0.90 + 0.18 * soft(vec2(v_local.x * 1.6, row * 9.0));
        paint *= mix(1.0, 0.42, smoothstep(0.86, 0.97, gap) * clamp(2.0 - away * 0.02, 0.0, 1.0));
        paint *= mix(1.0, 0.6, step(butt, 0.012));
        shine = 0.25;
    }
    if (kind == 2.0)
    {
        float seam = abs(fract(v_local.y * 0.9) - 0.5) * 2.0;
        paint *= 0.94 + 0.08 * soft(v_local.yz * 2.0);
        paint *= mix(1.0, 0.86, smoothstep(0.93, 0.98, seam));
    }
    if (kind == 4.0)
    {
        float grain = soft(v_world.xy * 0.9) * 0.6 + soft(v_world.xy * 3.7) * 0.4;
        paint *= 0.84 + 0.26 * grain;
        // ripples in the sand under water
        float under_it = clamp((u_water.x - v_world.z) * 1.0, 0.0, 1.0);
        float wave = v_world.x * 2.6 + v_world.y * 1.1 + soft(v_world.xy * 0.35) * 9.0;
        n = normalize(n + vec3(0.92, 0.38, 0.0) * cos(wave) * 0.16 * under_it * clamp(1.6 - away * 0.02, 0.0, 1.0));
        paint *= mix(1.0, 0.72, (1.0 - smoothstep(0.0, 0.5, abs(v_world.z - u_water.x - 0.15))) * 0.8);
    }
    if (kind == 7.0) paint *= 0.70 + 0.5 * soft(v_local.xy * 5.0 + v_local.z * 3.0);
    if (kind == 8.0)
    {
        // cracks and grain; layers of stone with their own colours
        vec3 w = v_world;
        float up = abs(n.z);
        // the side and the top are looked up on their own and then mixed (mixing the places instead would draw rings)
        float flat_part = smoothstep(0.5, 0.8, up);
        float close = clamp(1.5 - away * 0.018, 0.0, 1.0);
        vec2 slope = vec2(0.0);
        vec3 grain = vec3(0.0);
        if (flat_part < 0.999) grain += stone(vec2(w.x + w.y * 0.8, w.z * 1.5), close, slope, 1.0 - flat_part);
        if (flat_part > 0.001) grain += stone(w.xy, close, slope, flat_part);
        float large = grain.x;
        float mid = grain.y;
        float fine = grain.z;
        vec3 side = normalize(vec3(-n.y, n.x, 0.001));
        vec3 rise = mix(vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0), smoothstep(0.5, 0.8, up));
        side = mix(side, vec3(1.0, 0.0, 0.0), smoothstep(0.5, 0.8, up));
        n = normalize(n - side * slope.x - rise * slope.y);
        paint *= 0.55 + 0.35 * large + 0.35 * mid + 0.22 * fine;
        float layer = w.z * 0.85 + large * 1.3 + soft(w.xy * 0.06) * 3.0;
        float which = dice(vec2(floor(layer), 5.0));
        float next = dice(vec2(floor(layer) + 1.0, 5.0));
        which = mix(which, next, smoothstep(0.82, 1.0, fract(layer)));
        vec3 band = mix(vec3(0.62, 0.50, 0.50), vec3(1.34, 1.24, 1.10), which);
        band *= 0.94 + 0.10 * soft(vec2(layer * 4.0, 2.0));
        paint *= mix(vec3(1.0), band, v_kind.y * (1.0 - 0.7 * smoothstep(0.6, 0.9, up)));
        // dark and wet near the water
        float low = 1.0 - smoothstep(0.6, 3.8, w.z - u_water.x + (mid - 0.5) * 2.5);
        paint *= mix(1.0, 0.50, low);
        shine = 0.05 + low * 0.9 + u_haze.z * 0.35;
    }
    if (kind == 9.0 && dot(n, look) > 0.0) n = -n;
    if (kind == 10.0) paint *= 0.86 + 0.16 * soft(vec2(v_world.x + v_world.y, v_world.z * 0.35) * 2.2) + 0.06 * soft(v_world.xz * 9.0 + v_world.y * 9.0);
    if (kind == 6.0) { shine = 0.9; paint *= 0.75 + 0.45 * smoothstep(-0.1, 0.15, v_local.z); }
    float board = step(kind, 1.5);
    paint *= mix(1.0, 0.72, u_haze.z * board);
    shine += u_haze.z * 0.5 * board;

    // is something between here and the sun
    float lit = 1.0;
    if (u_shade.x > 0.5)
    {
        vec3 s = v_shadow;
        if (abs(s.x) < 0.98 && abs(s.y) < 0.98 && s.z < 1.0)
        {
            vec2 at = vec2(s.x * 0.5 + 0.5, s.y * 0.5 * u_shade.z + 0.5);
            float t = u_shade.y;
            float z = s.z - 0.0010 * (kind == 8.0 ? 3.5 : 1.0);
            lit = (lit_at(at + vec2(-0.7, -0.3) * t, z) + lit_at(at + vec2(0.3, -0.7) * t, z) + lit_at(at + vec2(0.7, 0.3) * t, z) + lit_at(at + vec2(-0.3, 0.7) * t, z) + lit_at(at, z)) * 0.2;
        }
    }
    float deep = u_water.x - v_world.z;
    float wet = clamp(deep * 4.0, 0.0, 1.0);
    float sun = max(dot(n, u_sun), 0.0);
    float behind = max(dot(-n, u_sun), 0.0) * thin;
    vec3 around = mix(u_horizon * 0.85, u_zenith, n.z * 0.5 + 0.5) * (0.46 + 0.16 * n.z);
    vec3 light = around + u_sun_colour * (sun + behind) * lit;
    // light goes a little way into it: the side in shadow stays warm
    // walls of stone light each other up
    if (kind == 8.0) light += u_sun_colour * vec3(0.30, 0.21, 0.15) * v_kind.y * (0.75 + 0.25 * n.z);
    if (kind == 9.0) light = mix(light, vec3(dot(light, vec3(0.34))), 0.55) * 1.12 + u_sun_colour * (0.16 + 0.14 * dot(n, u_sun));
    light += u_sun_colour * u_haze.w * 0.0 + vec3(0.75, 0.82, 1.0) * u_haze.w * max(0.25, dot(n, normalize(vec3(-0.6, 0.4, 0.7))));
    vec3 lamp = u_lamp.xyz - v_world;
    float far = dot(lamp, lamp);
    light += vec3(1.0, 0.56, 0.20) * u_lamp.w * max(0.15, dot(n, lamp / sqrt(far + 0.001))) / (0.6 + far * 0.35);
    vec2 spot = (v_world.xy + u_sun.xy / max(u_sun.z, 0.3) * deep * 0.7) * u_water.z;
    float lines = texture2D(u_caustics, spot).r;
    light += u_sun_colour * ((lines - 0.30) * 2.2 * u_water.y * wet * (0.35 + 0.65 * max(n.z, 0.0)) * lit * exp(-deep * 0.05));
    vec3 colour = paint * max(light, 0.0);
    vec3 h = normalize(u_sun - look);
    colour += u_sun_colour * pow(max(dot(n, h), 0.0), 40.0) * shine * lit * (1.0 - wet);
    if (kind == 6.0) colour += (u_horizon + u_sun_colour * lines) * 0.35 * pow(1.0 - abs(dot(n, look)), 2.0);
    if (kind == 9.0)
    {
        // the sky in it, and a small bright sun
        vec3 back = reflect(look, n);
        float f = 0.04 + 0.55 * pow(1.0 - max(-dot(n, look), 0.0), 4.0);
        colour = mix(colour, mix(u_horizon * 1.05, u_zenith, clamp(back.z, 0.0, 1.0)) * (0.55 + 0.45 * step(0.0, back.z)), f);
        colour += u_sun_colour * pow(max(dot(n, h), 0.0), 220.0) * 1.5 * lit * (1.0 - wet);
    }
    if (kind == 3.0) colour = v_colour.rgb * v_kind.y;

    float path = max(deep, 0.0) * 0.55;
    if (u_haze.y > 0.5) path = max(deep, 0.0) * (0.55 + min(3.0, away / max(0.001, u_eye.z - v_world.z)) * 0.62);
    if (u_water.w > 0.5) path = path * 0.5 + away * 0.45;
    vec3 left = exp(-u_shallow * path);
    vec3 body = u_deep * (u_sun_colour * max(u_sun.z, 0.0) + (u_horizon + u_zenith) * 0.35);
    if (u_water.w > 0.5) body = u_fog * (0.75 + 0.35 * (look.z + 1.0));
    colour = colour * left + body * (1.0 - left);
    float fade = 1.0 - exp(-away * u_haze.x);
    float s2 = max(dot(look, u_sun), 0.0);
    colour = mix(colour, u_horizon + u_sun_colour * (pow(s2, 6.0) * 0.10 + pow(s2, 60.0) * 0.22), fade);
    gl_FragColor = vec4(colour, 1.0);
}
