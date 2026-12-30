// Made once: a pattern that repeats. Red and green: slopes of small waves. Blue: bubbles of foam. Alpha: soft patches.
precision highp float;
varying vec2 v_at;

float dice(vec2 p, float s)
{
    vec3 q = fract(vec3(p.x, p.y, s) * vec3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// distance to the nearest and second nearest of points spread over n x n squares
vec2 spots(vec2 p, float n, float s)
{
    p *= n;
    vec2 c = floor(p);
    vec2 f = p - c;
    vec2 best = vec2(9.0);
    for (int j = -1; j <= 1; j++)
    for (int i = -1; i <= 1; i++)
    {
        vec2 o = vec2(float(i), float(j));
        vec2 q = mod(c + o + n, n);
        vec2 d = o + vec2(dice(q, s), dice(q, s + 7.0)) - f;
        float l = dot(d, d);
        if (l < best.x) { best.y = best.x; best.x = l; }
        else if (l < best.y) best.y = l;
    }
    return sqrt(best);
}

float soft(vec2 p, float n, float s)
{
    p *= n;
    vec2 c = floor(p);
    vec2 f = p - c;
    f = f * f * (3.0 - 2.0 * f);
    float a = dice(mod(c, n), s);
    float b = dice(mod(c + vec2(1.0, 0.0), n), s);
    float d = dice(mod(c + vec2(0.0, 1.0), n), s);
    float e = dice(mod(c + vec2(1.0, 1.0), n), s);
    return mix(mix(a, b, f.x), mix(d, e, f.x), f.y);
}

void main()
{
    vec2 slope = vec2(0.0);
    for (int i = 0; i < 40; i++)
    {
        float k = float(i);
        float size = 3.0 + 20.0 * pow(dice(vec2(k, 1.0), 3.0), 1.6);
        float turn = 6.2831853 * dice(vec2(k, 2.0), 5.0);
        vec2 w = floor(vec2(cos(turn), sin(turn)) * size + 0.5);
        float l = max(1.0, length(w));
        slope += w / l * cos(6.2831853 * (dot(w, v_at) + dice(vec2(k, 3.0), 9.0))) * pow(l, -0.35);
    }
    vec2 bent = v_at + vec2(soft(v_at, 8.0, 3.0), soft(v_at, 8.0, 4.0)) * 0.05;
    vec2 a = spots(bent, 9.0, 1.0);
    vec2 b = spots(bent + 0.31, 21.0, 2.0);
    vec2 c = spots(v_at + 0.77, 46.0, 3.0);
    // walls between bubbles, large ones and small ones
    float bubbles = (1.0 - smoothstep(0.0, 0.42, a.y - a.x)) * 0.62 + (1.0 - smoothstep(0.0, 0.5, b.y - b.x)) * 0.48 + (1.0 - smoothstep(0.0, 0.6, c.y - c.x)) * 0.26;
    float patches = soft(v_at, 4.0, 11.0) * 0.5 + soft(v_at, 9.0, 12.0) * 0.3 + soft(v_at, 19.0, 13.0) * 0.2;
    gl_FragColor = vec4(clamp(slope * 0.075 + 0.5, 0.0, 1.0), clamp(bubbles * 0.86, 0.0, 1.0), clamp((patches - 0.5) * 1.7 + 0.5, 0.0, 1.0));
}
