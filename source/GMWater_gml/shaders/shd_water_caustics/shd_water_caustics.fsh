// Light patterns on the ground, made new for each frame: how much the surface gathers the light that falls through it. It repeats.
precision highp float;
varying vec2 v_at;
uniform vec2 u_now;     // time, how deep the ground is

void main()
{
    // where the light that arrives here went through the surface: found in a few steps
    vec2 p = v_at;
    vec3 bend = vec3(0.0);
    for (int step_nr = 0; step_nr < 3; step_nr++)
    {
        vec2 slope = vec2(0.0);
        bend = vec3(0.0);
        for (int i = 0; i < 9; i++)
        {
            float k = float(i);
            float turn = k * 2.399963 + 0.4;
            float size = 2.0 + mod(k * 1.618, 4.0) + step(5.5, k) * 2.0;
            vec2 w = floor(vec2(cos(turn), sin(turn)) * size + 0.5);
            float l = length(w);
            float t = 6.2831853 * dot(w, p) + k * 1.7 + u_now.x * sqrt(l) * (0.75 + 0.1 * mod(k, 3.0));
            float a = u_now.y / (l * l);
            slope += w * (cos(t) * a * 0.159155);
            bend -= vec3(w.x * w.x, w.x * w.y, w.y * w.y) * (sin(t) * a);
        }
        p = v_at + slope;
    }
    float d = abs((1.0 - bend.x) * (1.0 - bend.z) - bend.y * bend.y);
    float light = 0.30 / (d + 0.14);
    gl_FragColor = vec4(vec3(clamp(light * 0.42, 0.0, 1.0)), 1.0);
}
