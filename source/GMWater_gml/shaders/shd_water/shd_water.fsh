// What the water looks like: sky and scene mirrored in it, what lies in it, foam, and light through crests and on the ground.
precision highp float;
varying vec3 v_rest;
varying vec3 v_pos;
varying vec4 v_clip;
uniform vec4 u_fWave[16];       // kx, ky, height, phase
uniform vec4 u_fShape;          // how sharp, one pixel's angle, height of the waves, time
uniform vec4 u_hole;            // middle and half size of the finer level inside this one
uniform vec4 u_area;            // the water's edges, from the camera
uniform vec4 u_tile;            // where the camera is in the small pattern and in the large one
uniform vec4 u_tile_size;       // their sizes, strength of the painted waves, foam
uniform vec4 u_look;            // roughness, glow, how sharp a crest must be to foam, refraction
uniform vec4 u_shore;           // foam at the shore, its width, light patterns, their size
uniform vec4 u_ground;          // map of the ground: scale and start
uniform vec4 u_ground_on;       // is there one, its range, patterns' start
uniform vec4 u_ripple;          // splashes: scale and start
uniform vec4 u_ripple_on;       // strength, foam, 0, 0
uniform vec4 u_screen;          // is there a mirrored picture, one of the underwater, which way up they are, is the camera under water
uniform vec3 u_shallow;         // light left after one unit of water, as -log
uniform vec3 u_deep;
uniform vec3 u_fog;             // what the water looks like from inside
uniform vec3 u_glow_colour;
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;
uniform vec4 u_haze;            // how fast, 1: things in the water have their own water colour, blend by alpha
uniform sampler2D u_reflection;
uniform sampler2D u_underwater;
uniform sampler2D u_ground_map;
uniform sampler2D u_ripple_map;
uniform sampler2D u_caustics;

vec3 sky(vec3 d)
{
    float up = max(d.z, 0.0);
    vec3 c = mix(u_horizon, u_zenith, 1.0 - exp(-up * 3.2));
    float s = max(dot(d, u_sun), 0.0);
    return c + u_sun_colour * (pow(s, 6.0) * 0.10 + pow(s, 60.0) * 0.22);
}

void main()
{
    vec2 rest = v_rest.xy;
    vec2 in_hole = abs(rest - u_hole.xy);
    if (max(in_hole.x, in_hole.y) < u_hole.z) discard;
    if (v_pos.x < u_area.x || v_pos.y < u_area.y || v_pos.x > u_area.z || v_pos.y > u_area.w) discard;

    float away = length(v_pos);
    vec3 look = v_pos / away;
    float under = u_screen.w;
    // one pixel on the water; at flat angles it is long
    float pixel = away * u_fShape.y;
    float flat_pixel = pixel / max(0.08, sqrt(abs(look.z)));

    // the waves again, all of them, for each pixel
    vec2 slope = vec2(0.0);
    vec3 squeeze = vec3(0.0);
    float lost = 0.0;
    for (int i = 0; i < 16; i++)
    {
        vec4 w = u_fWave[i];
        float k = length(w.xy);
        float seen = clamp(1.6 - flat_pixel * k * 0.5, 0.0, 1.0);
        float t = dot(w.xy, rest) + w.w;
        float s = sin(t) * w.z;
        float c = cos(t) * w.z * u_fShape.x / k;
        slope -= w.xy * (s * seen);
        squeeze += vec3(w.x * w.x, w.x * w.y, w.y * w.y) * c;
        lost += w.z * w.z * k * k * (1.0 - seen * seen);
    }
    float sharp = (1.0 - squeeze.x) * (1.0 - squeeze.z) - squeeze.y * squeeze.y;
    vec3 n = vec3(-slope.x, -slope.y, max(0.15, 1.0 - squeeze.x - squeeze.z));

    // small waves from the pattern, in two sizes, each drifting its own way
    float time = u_fShape.w;
    vec2 at1 = rest / u_tile_size.x + u_tile.xy;
    vec2 at2 = rest / u_tile_size.y + u_tile.zw;
    vec4 t1 = texture2D(gm_BaseTexture, at1 + vec2(0.021, 0.013) * time);
    vec4 t2 = texture2D(gm_BaseTexture, vec2(at1.y, -at1.x) * 1.0 + vec2(-0.017, 0.024) * time);
    vec4 t3 = texture2D(gm_BaseTexture, at2 + vec2(0.007, 0.004) * time);
    float near1 = clamp(1.5 - flat_pixel * 40.0 / u_tile_size.x, 0.0, 1.0);
    float near3 = clamp(1.5 - flat_pixel * 40.0 / u_tile_size.y, 0.0, 1.0);
    vec2 small = (t1.xy - 0.5) * near1 + vec2(0.5 - t2.y, t2.x - 0.5) * near1 + (t3.xy - 0.5) * 1.3 * near3;
    n.xy -= small * u_tile_size.z * 0.55;
    lost += u_tile_size.z * u_tile_size.z * 0.006 * (2.0 - near1 - near3);

    // splashes and wakes
    vec2 rat = v_pos.xy * u_ripple.xy + u_ripple.zw;
    vec4 ripple = texture2D(u_ripple_map, clamp(rat, 0.004, 0.996));
    vec2 rim = clamp((0.5 - abs(rat - 0.5)) * 14.0, 0.0, 1.0);
    float ripples = rim.x * rim.y;
    n.xy -= (ripple.xy - 0.5) * 2.0 * u_ripple_on.x * ripples;
    float ripple_foam = ripple.w * ripples * u_ripple_on.y;
    n = normalize(n);
    if (under > 0.5) n = -n;
    // a face that looks away can't be seen: turn it towards the eye
    float facing = -dot(look, n);
    if (facing < 0.02) { n = normalize(n + look * (facing - 0.02) * 1.02); facing = 0.02; }

    // how deep it is here
    vec2 gat = v_pos.xy * u_ground.xy + u_ground.zw;
    float g = texture2D(u_ground_map, clamp(gat, 0.004, 0.996)).r * 2.0 - 1.0;
    float deep = mix(100000.0, g * abs(g) * u_ground_on.y + v_rest.z, u_ground_on.x);

    // foam: at sharp crests, behind them, at the shore, and from splashes
    float bubbles = t1.z * 0.55 + t3.z * 0.45;
    bubbles = mix(bubbles, 0.42, clamp(flat_pixel * 14.0 / u_tile_size.x, 0.0, 1.0));
    float patches = t3.w;
    float white = clamp((u_look.z + (patches - 0.5) * 0.5 - sharp) / 0.42, 0.0, 1.0);
    white = white * white * 1.25 + clamp((u_look.z + 0.24 - sharp) * 1.5, 0.0, 0.35) * smoothstep(0.35, 0.75, patches);
    float shore = clamp(1.0 - deep / u_shore.y, 0.0, 1.0);
    float bands = sin(deep / u_shore.y * 9.0 + time * 1.1 + patches * 5.0) * 0.5 + 0.5;
    float edge = shore * shore * (0.55 + 0.75 * bands * (1.0 - shore)) + smoothstep(0.82, 1.0, shore) * 0.5;
    float cover = clamp(white * u_tile_size.w + edge * u_shore.x + ripple_foam * 1.3, 0.0, 1.0);
    float foam = smoothstep(1.0 - cover, 1.38 - cover * 0.62, bubbles + cover * 0.22) * min(1.0, cover * 3.0);
    // far away single bubbles are too small to see: their mean
    foam = mix(foam, cover * cover * 0.9, clamp(flat_pixel * 14.0 / u_tile_size.x - 0.5, 0.0, 1.0));

    vec2 screen = v_clip.xy / v_clip.w * vec2(0.5, 0.5 * u_screen.z) + 0.5;
    float fresnel = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
    float rough = clamp(u_look.x + sqrt(lost) * 0.45, 0.03, 0.6);
    fresnel *= 1.0 - rough * 0.45;
    vec3 colour;
    float cover_all = 1.0;

    // light that went into the water and comes back out
    vec3 light = u_sun_colour * max(u_sun.z, 0.0) + (u_horizon + u_zenith) * 0.35;
    float high = clamp(v_rest.z / max(0.001, u_fShape.z) + 0.5, 0.0, 2.0);
    float through = pow(max(dot(look, u_sun), 0.0), 4.0) * pow(0.5 - 0.5 * dot(u_sun, n) , 2.0) * high * 2.6 + high * 0.06;
    vec3 body = u_deep * light * (0.75 + 0.25 * n.z) + u_glow_colour * u_sun_colour * (through * u_look.y * (1.0 - under));

    if (under < 0.5)
    {
        // what lies in the water, bent by the surface
        vec3 bent = refract(look, n, 0.752);
        // without a map of the ground things count as if they were a third of the clear distance deep
        float path = (u_ground_on.x > 0.5 || u_screen.y < 0.5 ? max(0.0, deep) : u_ground_on.y) / max(0.25, -bent.z);
        float shift = u_look.w * min(1.0, deep * 0.6 + 0.02) / (1.0 + away * 0.06);
        vec2 at = clamp(screen + n.xy * vec2(1.0, u_screen.z) * shift * 0.09, 0.002, 0.998);
        vec4 thing = texture2D(u_underwater, at) * u_screen.y;
        vec3 left = mix(exp(-u_shallow * path), exp(-u_shallow * max(0.0, v_rest.z) * 1.6), u_haze.y * thing.a);
        // light patterns where that ray meets the ground
        vec2 spot = (v_pos.xy + bent.xy / max(0.25, -bent.z) * max(0.0, deep) + u_sun.xy * deep * 0.4) / u_shore.w + u_ground_on.zw;
        float lines = texture2D(u_caustics, spot).r - 0.30;
        thing.rgb *= 1.0 + lines * u_shore.z * 2.4 * clamp(deep * 1.5, 0.0, 1.0) * (1.0 - u_haze.y) * max(u_sun.z, 0.0);
        float have = max(thing.a, 1.0 - u_screen.y);
        colour = body * (1.0 - left * have) + thing.rgb * left;
        float clear = dot(left, vec3(0.334));
        cover_all = mix(1.0, 1.0 - clear * (1.0 - fresnel) * (1.0 - foam), (1.0 - u_screen.y) * u_haze.z);

        vec3 back = reflect(look, n);
        back.z = abs(back.z) + 0.02;
        back = normalize(back);
        vec3 mirrored = sky(back);
        vec2 mat = clamp(screen + n.xy * vec2(1.0, u_screen.z) * 0.10 / (1.0 + away * 0.012), 0.002, 0.998);
        vec4 m = texture2D(u_reflection, mat) * u_screen.x;
        mirrored = mirrored * (1.0 - m.a) + m.rgb;
        colour = mix(colour, mirrored, fresnel);

        // the sun
        vec3 h = normalize(u_sun - look);
        float nh = max(dot(n, h), 0.0);
        float a = rough * rough;
        float d = nh * nh * (a * a - 1.0) + 1.0;
        float shine = a * a / (3.14159 * d * d + 0.00001);
        float hv = max(dot(h, -look), 0.0);
        shine *= (0.02 + 0.98 * pow(1.0 - hv, 5.0)) * clamp(u_sun.z * 8.0 + 0.4, 0.0, 1.0) * max(dot(n, u_sun), 0.0) / (4.0 * mix(facing, 1.0, 0.25) + 0.05);
        colour += u_sun_colour * min(shine * 2.2, 6.0);
    }
    else
    {
        // from below: the sky in a round window, and a mirror around it
        vec3 bent = refract(look, n, 1.33);
        float open = clamp((dot(bent, bent) > 0.0 ? 1.0 : 0.0) * (1.0 - pow(1.0 - clamp(bent.z, 0.0, 1.0), 6.0)), 0.0, 1.0);
        vec2 at = clamp(screen + n.xy * vec2(1.0, u_screen.z) * 0.12, 0.002, 0.998);
        vec4 thing = texture2D(u_reflection, at) * u_screen.x;
        vec3 above = sky(normalize(bent + vec3(0.0, 0.0, 0.001))) * (1.0 - thing.a) + thing.rgb;
        above += u_sun_colour * pow(max(dot(normalize(bent + vec3(0.0, 0.0, 0.001)), u_sun), 0.0), 90.0) * 2.0;
        // the mirror: the ground below, with its light patterns
        vec3 down = reflect(look, n);
        float fall = max(0.0, deep) / max(0.12, -down.z);
        vec2 spot = (v_pos.xy + down.xy * min(fall, 60.0) + u_sun.xy * deep * 0.4) / u_shore.w + u_ground_on.zw;
        float lines = texture2D(u_caustics, spot).r;
        vec3 mirrored = u_fog * 1.1 + light * vec3(0.80, 0.74, 0.60) * (0.55 + lines * u_shore.z) * exp(-u_shallow * (fall * 0.45 + 1.0)) * 0.34 * u_ground_on.x;
        colour = mix(mirrored, above, open);
        colour = mix(u_fog * (0.75 + 0.35 * (look.z + 1.0)), colour, exp(-u_shallow * away * 0.45));
        foam *= 0.4;
    }

    vec3 foam_light = u_sun_colour * (0.30 + 0.70 * max(dot(abs(n.z) * vec3(n.xy * 0.6, 1.0), u_sun), 0.0)) + (u_horizon + u_zenith) * 0.42;
    foam_light = mix(foam_light, vec3(dot(foam_light, vec3(0.36, 0.44, 0.20))), 0.40);
    colour = mix(colour, min(foam_light, vec3(1.15)) * (0.80 + 0.20 * bubbles), foam * 0.94);
    // the distance
    float fade = (1.0 - exp(-away * u_haze.x)) * (1.0 - under);
    colour = mix(colour, sky(normalize(vec3(look.xy, 0.012))), fade);
    gl_FragColor = vec4(colour * cover_all, mix(cover_all, 1.0, fade));
}
