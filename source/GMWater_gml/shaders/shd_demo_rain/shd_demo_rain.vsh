attribute vec3 in_Position;         // where in a box of 1 x 1 x 1
attribute vec2 in_TextureCoord;     // side, and end of the drop
uniform vec4 u_vEye;                // the camera, size of the box
uniform vec4 u_vFall;               // how far it has fallen, length of a streak
varying float v_side;
varying float v_far;
void main()
{
    vec3 fall = u_vFall.xyz;
    vec3 way = normalize(vec3(0.42, 0.18, -1.0));
    vec3 p = fract(in_Position + (fall - u_vEye.xyz) / u_vEye.w) - 0.5;
    p *= u_vEye.w;
    vec3 side = normalize(cross(way, p + 0.001));
    float far = length(p);
    p += way * in_TextureCoord.y * u_vFall.w + side * in_TextureCoord.x * (0.004 + far * 0.0007);
    v_side = in_TextureCoord.x;
    v_far = far;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(p + u_vEye.xyz, 1.0);
}
