// Flowing water: the pattern runs along the river, fast or slow, and breaks up where it is steep.
precision highp float;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_at;
varying vec4 v_clip;
uniform vec3 u_eye;
uniform vec4 u_flow;            // time, fastest, size of the pattern, strength of the waves
uniform vec4 u_look;            // roughness, foam, how clear, haze
uniform vec3 u_shallow;
uniform vec3 u_deep;
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;

vec3 sky(vec3 d)
{
    float up = max(d.z, 0.0);
    vec3 c = mix(u_horizon, u_zenith, 1.0 - exp(-up * 3.2));
    float s = max(dot(d, u_sun), 0.0);
    return c + u_sun_colour * (pow(s, 6.0) * 0.10 + pow(s, 60.0) * 0.22);
}

void main()
{
    float speed = v_colour.r * u_flow.y;
    // two copies that take turns: the pattern can run at another speed at each place without being torn
    float turn = u_flow.x * 0.45;
    float a = fract(turn);
    float b = fract(turn + 0.5);
    float mixed = abs(a * 2.0 - 1.0);
    vec2 at = v_at / u_flow.z;
    float stretch = 1.0 / (1.0 + speed * 0.22);
    vec2 p = at * vec2(1.0, stretch);
    float run = speed * stretch / u_flow.z / 0.45;
    vec4 t1 = texture2D(gm_BaseTexture, p - vec2(0.0, (a - 0.5) * run));
    vec4 t2 = texture2D(gm_BaseTexture, p - vec2(0.0, (b - 0.5) * run) + vec2(0.37, 0.61));
    vec4 t3 = texture2D(gm_BaseTexture, p * 0.31 - vec2(0.0, (a - 0.5) * run * 0.31) + vec2(0.11, 0.0));
    vec4 t4 = texture2D(gm_BaseTexture, p * 0.31 - vec2(0.0, (b - 0.5) * run * 0.31) + vec2(0.71, 0.4));
    vec4 t = mix(t1, t2, mixed);
    vec4 l = mix(t3, t4, mixed);

    vec3 look = v_world - u_eye;
    float away = length(look);
    look /= away;
    vec3 n = normalize(v_normal);
    vec3 side = normalize(cross(vec3(n.y, -n.x, 0.0001) + vec3(0.0, 1.0, 0.0) * step(abs(n.x) + abs(n.y), 0.001), n));
    vec3 along = cross(n, side);
    vec2 slope = (t.xy - 0.5) * clamp(1.6 - away * 0.03 / u_flow.z, 0.15, 1.0) + (l.xy - 0.5) * 0.9;
    n = normalize(n - (side * slope.x + along * slope.y) * u_flow.w * (0.5 + 0.5 * v_colour.r + v_colour.g));
    float facing = max(-dot(look, n), 0.03);
    float fresnel = (0.02 + 0.98 * pow(1.0 - facing, 5.0)) * 0.9;

    float bank = v_colour.b;
    float deep = (1.0 - bank * bank) * 1.6 + 0.05;
    vec3 left = exp(-u_shallow * deep / max(0.2, facing));
    vec3 light = u_sun_colour * max(u_sun.z, 0.0) + (u_horizon + u_zenith) * 0.35;
    vec3 body = u_deep * light;
    float clear = dot(left, vec3(0.334)) * u_look.z;
    float cover = 1.0 - clear * (1.0 - fresnel);
    vec3 back = reflect(look, n);
    back = normalize(vec3(back.xy, abs(back.z) + 0.02));
    vec3 colour = body * (1.0 - clear) * (1.0 - fresnel) + sky(back) * fresnel;
    vec3 h = normalize(u_sun - look);
    float nh = max(dot(n, h), 0.0);
    colour += u_sun_colour * min(pow(nh, 1.0 / max(0.0005, u_look.x * u_look.x * 0.4)) * 1.6, 4.0);

    // white water: steep places, and lines along the banks
    float bubbles = t.z * 0.6 + l.z * 0.4;
    float white = clamp(v_colour.g * 1.15 + smoothstep(0.72, 1.0, bank) * (0.30 + 0.5 * l.w) * (0.4 + 0.6 * v_colour.r) + smoothstep(0.62, 0.95, l.w) * 0.35 * v_colour.r, 0.0, 1.0) * u_look.y;
    float foam = smoothstep(1.0 - white, 1.38 - white * 0.62, bubbles + white * 0.3) * min(1.0, white * 3.0);
    vec3 foam_light = u_sun_colour * (0.35 + 0.65 * max(dot(n, u_sun), 0.0)) + (u_horizon + u_zenith) * 0.30;
    colour = mix(colour, min(foam_light, vec3(1.15)) * (0.78 + 0.22 * bubbles), foam * 0.95);
    cover = max(cover, foam * 0.95);
    float fade = 1.0 - exp(-away * u_look.w);
    colour = mix(colour, u_horizon * cover, fade);
    float soft = smoothstep(0.0, 0.05, 1.0 - bank);
    gl_FragColor = vec4(colour, cover) * soft;
}
