attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;     // what it is made of, and a number for that
uniform vec4 u_vMove;               // time, how strongly leaves and fish move, sails' wind, 0
uniform mat4 u_vLight;              // the sun's camera
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_kind;
varying vec3 v_shadow;
varying vec3 v_local;
void main()
{
    vec3 p = in_Position;
    v_local = p;
    float kind = floor(in_TextureCoord.x + 0.5);
    vec4 w = gm_Matrices[MATRIX_WORLD] * vec4(p, 1.0);
    if (kind == 5.0) w.xyz += vec3(sin(u_vMove.x * 1.3 + w.x * 0.3 + w.z), cos(u_vMove.x * 1.1 + w.y * 0.3), sin(u_vMove.x * 1.9 + w.x)) * in_TextureCoord.y * u_vMove.y * 0.14;
    if (kind == 6.0) w.xyz += (gm_Matrices[MATRIX_WORLD] * vec4(0.0, sin(u_vMove.x * 9.0 - p.x * 5.0 + w.z * 3.0) * 0.09 * (0.4 - p.x), 0.0, 0.0)).xyz;
    if (kind == 2.0) w.xyz += (gm_Matrices[MATRIX_WORLD] * vec4(sin(u_vMove.x * 7.0 + p.z * 1.3 + p.y) * 0.05 * u_vMove.z * in_TextureCoord.y, 0.0, 0.0, 0.0)).xyz;
    v_world = w.xyz;
    v_normal = (gm_Matrices[MATRIX_WORLD] * vec4(in_Normal, 0.0)).xyz;
    v_colour = in_Colour;
    v_kind = in_TextureCoord;
    v_shadow = (u_vLight * w).xyz;
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * (gm_Matrices[MATRIX_VIEW] * w);
}
