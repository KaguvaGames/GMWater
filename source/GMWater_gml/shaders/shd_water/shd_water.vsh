// The surface: a flat grid around the camera, moved by the waves. Places are measured from the camera, so it stays exact far from the world's middle.
attribute vec3 in_Position;     // whole steps on the grid
uniform vec4 u_vWave[16];       // kx, ky, height, phase
uniform vec4 u_vLevel;          // step, middle x, middle y, steps from the middle to the edge
uniform vec4 u_vShape;          // how sharp, step of the smallest level, steps from the middle to the edge of the coarsest look, 0
varying vec3 v_rest;            // where it is when the sea is still; z: how high the waves lift it
varying vec3 v_pos;
varying vec4 v_clip;
void main()
{
    vec2 grid = in_Position.xy;
    float far = max(abs(grid.x), abs(grid.y)) / u_vLevel.w;
    // near its edge a level turns into the next, coarser one: no cracks
    float turn = clamp((far - 0.70) / 0.22, 0.0, 1.0);
    vec2 odd = grid - 2.0 * floor(grid * 0.5);
    grid -= odd * turn;
    vec2 p = grid * u_vLevel.x + u_vLevel.yz;
    float away = length(p);
    float cell = max(u_vShape.y, away / u_vShape.z);
    vec3 moved = vec3(0.0);
    for (int i = 0; i < 16; i++)
    {
        vec4 w = u_vWave[i];
        float k = length(w.xy);
        // waves too short for the triangles here are left to the normals
        float seen = clamp(2.0 - 4.0 * cell * k / 6.2831853, 0.0, 1.0);
        float t = dot(w.xy, p) + w.w;
        float a = w.z * seen;
        moved.xy -= w.xy * (sin(t) * a * u_vShape.x / k);
        moved.z += cos(t) * a;
    }
    v_rest = vec3(p, moved.z);
    vec4 at = vec4(p + moved.xy, moved.z, 1.0);
    v_pos = (gm_Matrices[MATRIX_WORLD] * at).xyz;
    v_clip = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * at;
    gl_Position = v_clip;
}
