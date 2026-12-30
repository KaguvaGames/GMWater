precision highp float;
varying float v_side;
varying float v_far;
uniform vec4 u_colour;
void main() { float a = (1.0 - v_side * v_side) * u_colour.a * clamp(v_far * 0.5 - 0.4, 0.0, 1.0); gl_FragColor = vec4(u_colour.rgb * a, a); }
