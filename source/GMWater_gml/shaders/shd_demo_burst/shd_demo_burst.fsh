precision highp float;
varying vec2 v_at;
varying vec4 v_seed;
uniform vec4 u_tint;        // colour, how thick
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
void main()
{
    float d = length(v_at);
    vec2 p = v_at * 2.6 + v_seed.xy * 61.0;
    // first a sheet of water, then drops, then mist
    float n = soft(p) * 0.5 + soft(p * 2.7) * 0.32 + soft(p * 7.0) * 0.18;
    float body = clamp(1.0 - d, 0.0, 1.0);
    float a = smoothstep(0.25 + v_seed.z * 0.34, 0.62 + v_seed.z * 0.22, n * (0.55 + body)) * body;
    a += body * body * 0.09;
    a *= (1.0 - v_seed.z) * min(1.0, v_seed.z * 14.0) * u_tint.a * v_seed.w;
    a = clamp(a, 0.0, 1.0);
    gl_FragColor = vec4(u_tint.rgb * (0.80 + 0.35 * n) * a, a);
}
