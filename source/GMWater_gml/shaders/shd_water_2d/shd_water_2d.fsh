// Water seen from the side: what lies in it sways, what stands over it is mirrored near the surface, light falls in from above.
precision highp float;
varying vec4 v_colour;
varying vec2 v_at;
varying vec4 v_clip;
uniform vec4 u_look;        // time, how clear, light, size of a wave
uniform vec4 u_view;        // one unit on the screen, which way up, is there a picture of the scene
uniform vec4 u_mirror;      // strength, how far down it is seen, foam line, sway
uniform vec3 u_shallow;
uniform vec3 u_deep;
uniform sampler2D u_scene;
uniform sampler2D u_caustics;
void main()
{
    float deep = v_at.x;
    vec2 at = v_clip.xy / v_clip.w * vec2(0.5, 0.5 * u_view.z) + 0.5;
    vec4 t = texture2D(gm_BaseTexture, vec2(v_at.y * 0.35, deep * 0.9) / u_look.w * 0.5 + vec2(0.03, -0.05) * u_look.x);
    float sway = (t.x - 0.5) * u_mirror.w;
    float in_it = clamp(deep / (u_look.w * 0.12), 0.0, 1.0);
    vec2 seen = clamp(at + vec2(sway, (t.y - 0.5) * u_mirror.w * 0.6) * u_view.xy * in_it, 0.001, 0.999);
    vec3 scene = mix(vec3(0.75, 0.85, 0.9), texture2D(u_scene, seen).rgb, u_view.w);
    float k = 1.0 - exp(-deep / u_look.y);
    vec3 tint = mix(u_shallow, u_deep, k);
    vec3 colour = mix(scene * mix(vec3(1.0), u_shallow * 1.15, 0.75), tint, 0.16 + 0.80 * k);
    // the world over the water, upside down
    vec2 over = vec2(at.x + sway * 1.6 * u_view.x, at.y - 2.0 * deep * u_view.y);
    float mirrored = u_mirror.x * exp(-deep / u_mirror.y) * step(0.0, over.y) * step(over.y, 1.0) * u_view.w;
    colour = mix(colour, texture2D(u_scene, clamp(over, 0.001, 0.999)).rgb * 0.92 + u_shallow * 0.08, mirrored);
    // light: patterns near the surface, and rays
    float lines = texture2D(u_caustics, vec2(v_at.y + deep * 0.35, deep * 1.7) / (u_look.w * 2.2)).r;
    float rays = texture2D(u_caustics, vec2(v_at.y + deep * 0.45, 0.13 * u_look.w) / (u_look.w * 3.6)).r;
    float falls = exp(-deep / (u_look.y * 0.8));
    colour += (u_shallow * 0.5 + 0.4) * ((lines - 0.32) * 0.55 * falls * in_it + max(rays - 0.30, 0.0) * 0.55 * falls * in_it) * u_look.z;
    // the bright edge and foam
    float edge = 1.0 - smoothstep(0.0, u_mirror.z, deep);
    float under = (1.0 - smoothstep(u_mirror.z, u_mirror.z * 4.0, deep)) * 0.22;
    float foam = clamp(v_colour.g * 1.6, 0.0, 1.0);
    float bubbles = smoothstep(1.0 - foam, 1.35 - foam * 0.6, t.z + foam * 0.25) * exp(-deep / (u_look.w * (0.10 + 0.35 * foam)));
    colour = mix(colour, vec3(0.95, 1.0, 1.0), clamp(edge * 0.85 + under + bubbles * 0.9 * min(1.0, foam * 4.0), 0.0, 0.96));
    gl_FragColor = vec4(colour, 1.0) * v_colour.a;
}
