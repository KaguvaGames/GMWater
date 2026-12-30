// A simple shader for models that stand in or under the water.
precision highp float;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_at;
uniform vec3 u_eye;
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;
uniform vec3 u_shallow;
uniform vec3 u_deep;
uniform vec3 u_fog;         // what the water looks like from inside
uniform vec4 u_water;       // its height, light patterns, 1 / their size, is the camera in it
uniform vec4 u_haze;        // the air's haze, is this what is seen through the surface, highest crest, 0
uniform sampler2D u_caustics;
void main()
{
    vec4 base = texture2D(gm_BaseTexture, v_at) * v_colour;
    if (base.a < 0.4) discard;
    vec3 n = normalize(v_normal);
    vec3 to = v_world - u_eye;
    float away = length(to);
    float deep = u_water.x - v_world.z;
    float wet = clamp(deep * 4.0, 0.0, 1.0);
    float sun = max(dot(n, u_sun), 0.0);
    vec3 light = u_sun_colour * sun + mix(u_horizon, u_zenith, n.z * 0.5 + 0.5) * (0.35 + 0.15 * n.z);
    // the pattern falls along the sun's rays
    vec2 spot = (v_world.xy + u_sun.xy / max(u_sun.z, 0.3) * deep * 0.7) * u_water.z;
    float lines = texture2D(u_caustics, spot).r;
    light += u_sun_colour * ((lines - 0.30) * 1.9 * u_water.y * wet * (0.25 + 0.75 * sun) * exp(-deep * 0.05));
    vec3 colour = base.rgb * max(light, 0.0);
    // below the surface: what the water takes from the light, down to here and on to the eye
    float path = max(deep, 0.0) * 0.55;
    if (u_haze.y > 0.5) path = max(deep, 0.0) * (0.55 + min(3.0, away / max(0.001, u_eye.z - v_world.z)) * 0.62);
    if (u_water.w > 0.5) path = path * 0.5 + away * 0.45;
    vec3 left = exp(-u_shallow * path);
    vec3 body = u_deep * (u_sun_colour * max(u_sun.z, 0.0) + (u_horizon + u_zenith) * 0.35);
    if (u_water.w > 0.5) body = u_fog * (0.75 + 0.35 * (to.z / away + 1.0));
    colour = colour * left + body * (1.0 - left);
    float fade = 1.0 - exp(-away * u_haze.x);
    colour = mix(colour, u_horizon, fade);
    gl_FragColor = vec4(colour, 1.0);
}
