// Spray: a cloud of drops that flies up and falls. Nothing is sent to it but where, how hard and how long ago.
attribute vec3 in_Position;         // three dice: which way round, how far out, how fast
attribute vec4 in_Colour;           // four dice: size, life, delay, place on the line
attribute vec2 in_TextureCoord;     // corner
uniform vec4 u_vFrom;               // where, seconds since it began
uniform vec4 u_vGo;                 // how fast up and where to, how fast out
uniform vec4 u_vLine;               // half of the line where it starts, how wide
uniform vec4 u_vHow;                // size, life, weight, air
uniform vec3 u_vRight;
uniform vec3 u_vUp;
varying vec2 v_at;
varying vec4 v_seed;                // dice, dice, age 0 to 1, how near the eye
void main()
{
    float life = u_vHow.y * (0.45 + 0.55 * in_Colour.g);
    float age = u_vFrom.w - in_Colour.b * 0.22 * u_vHow.y;
    float k = clamp(age / life, 0.0, 1.0);
    float a = in_Position.x * 6.2831853;
    vec3 side = vec3(cos(a), sin(a), 0.0);
    vec3 v = u_vGo.xyz * (0.18 + 0.92 * in_Position.z) + side * u_vGo.w * in_Position.y * (0.5 + 0.5 * in_Position.z);
    float t = max(age, 0.0);
    vec3 p = u_vFrom.xyz + u_vLine.xyz * (in_Colour.a * 2.0 - 1.0) + side * u_vLine.w * in_Position.y;
    p += v * (1.0 - exp(-t * u_vHow.w)) / u_vHow.w;
    p.z -= 0.5 * u_vHow.z * t * t;
    float size = u_vHow.x * (0.25 + in_Colour.r * in_Colour.r * 1.3) * (0.35 + 1.5 * k);
    size *= step(0.0, age) * step(k, 0.999);
    p += (u_vRight * in_TextureCoord.x + u_vUp * in_TextureCoord.y) * size;
    v_at = in_TextureCoord;
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * (gm_Matrices[MATRIX_VIEW] * vec4(p, 1.0));
    v_seed = vec4(in_Colour.r, in_Colour.a, k, clamp(gl_Position.w / (size * 2.5 + 0.01) - 0.4, 0.0, 1.0));
}
