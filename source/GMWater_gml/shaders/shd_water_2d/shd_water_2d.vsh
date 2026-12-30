attribute vec3 in_Position;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
varying vec4 v_colour;
varying vec2 v_at;          // how far under the surface, and the place along it
varying vec4 v_clip;
void main()
{
    v_colour = in_Colour;
    v_at = in_TextureCoord;
    v_clip = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
    gl_Position = v_clip;
}
