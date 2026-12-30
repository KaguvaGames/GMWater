// The demo's sky: clouds in two layers, lit by a low or a high sun, with rain and lightning when there is a storm.
precision highp float;
varying vec3 v_way;
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;
uniform vec4 u_sky;     // time, how much cloud, how dark, lightning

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
float cloud(vec2 p)
{
    float a = 0.5;
    float s = 0.0;
    for (int i = 0; i < 6; i++)
    {
        s += soft(p) * a;
        p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1;
        a *= 0.5;
    }
    return s;
}
void main()
{
    vec3 d = normalize(v_way);
    float up = max(d.z, 0.0);
    float s = max(dot(d, u_sun), 0.0);
    vec3 c = mix(u_horizon, u_zenith, 1.0 - exp(-up * 3.2));
    c += u_sun_colour * (pow(s, 6.0) * 0.10 + pow(s, 60.0) * 0.22);
    // the sun itself, behind the clouds
    float disc = smoothstep(0.99955, 0.99985, s) * 3.0 + pow(s, 900.0) * 0.8;
    vec2 p = d.xy / (up + 0.10) * 1.1 + u_sky.x * vec2(0.012, 0.005);
    p += (vec2(soft(p * 0.9 + 7.0), soft(p * 0.9 + 31.0)) - 0.5) * 1.1;
    float n = cloud(p);
    float toward = cloud(p + normalize(u_sun.xy + 0.0001) * 0.16);
    float have = smoothstep(1.0 - u_sky.y, 1.28 - u_sky.y * 0.85, n + 0.18);
    float lit = clamp(0.55 + (n - toward) * 2.4, 0.0, 1.0);
    vec3 shade = mix(u_horizon * 0.62 + u_zenith * 0.30, vec3(0.10, 0.12, 0.16), u_sky.z);
    vec3 bright = u_sun_colour * (mix(0.62, 0.16, u_sky.z) + 0.95 * pow(s, 4.0)) + u_horizon * 0.35;
    vec3 body = mix(shade, bright, lit * (1.0 - u_sky.z * 0.45));
    body += vec3(0.75, 0.82, 1.0) * u_sky.w * smoothstep(0.35, 0.8, n) * (0.4 + pow(max(dot(d, normalize(vec3(-0.75, 0.55, 0.3))), 0.0), 6.0) * 1.6);
    float rise = smoothstep(0.0, 0.16, up);
    c += u_sun_colour * disc * (1.0 - have);
    c = mix(c, body, have * rise * 0.96);
    gl_FragColor = vec4(c, 1.0);
}
