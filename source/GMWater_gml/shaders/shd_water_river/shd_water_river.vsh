attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;           // red: how fast, green: white water, blue: how near the bank
attribute vec2 in_TextureCoord;     // across and along, in units
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_at;
varying vec4 v_clip;
void main()
{
    v_world = in_Position;
    v_normal = in_Normal;
    v_colour = in_Colour;
    v_at = in_TextureCoord;
    v_clip = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
    gl_Position = v_clip;
}
