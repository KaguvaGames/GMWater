precision highp float;
varying vec2 v_at;
varying vec4 v_colour;
void main()
{
    float d = length(v_at);
    float a = clamp(1.0 - d, 0.0, 1.0);
    a *= a * v_colour.a;
    gl_FragColor = vec4(v_colour.rgb * a, a);
}
