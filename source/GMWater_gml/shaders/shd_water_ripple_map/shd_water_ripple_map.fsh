// What the water's shader reads: slopes, and the foam that stays for a while.
precision highp float;
varying vec2 v_at;
uniform vec4 u_way;     // one texel, how far the square moved in texels
uniform vec3 u_foam;    // what is left of the foam, slope for each height, how much foam goes at least
uniform sampler2D u_push;
uniform sampler2D u_before;

float height(vec2 at)
{
    vec4 c = texture2D(gm_BaseTexture, at);
    return (floor(c.r * 255.0 + 0.5) * 256.0 + floor(c.g * 255.0 + 0.5)) / 65535.0 - 0.5;
}

void main()
{
    vec2 slope = vec2(height(v_at + vec2(u_way.x, 0.0)) - height(v_at - vec2(u_way.x, 0.0)), height(v_at + vec2(0.0, u_way.y)) - height(v_at - vec2(0.0, u_way.y))) * u_foam.y;
    vec2 at = v_at + u_way.zw * u_way.xy;
    float foam = 0.0;
    if (at.x > 0.0 && at.y > 0.0 && at.x < 1.0 && at.y < 1.0)
    {
        // it spreads a little while it fades
        foam = texture2D(u_before, at).a * 0.6 + (texture2D(u_before, at + vec2(u_way.x, 0.0)).a + texture2D(u_before, at - vec2(u_way.x, 0.0)).a
             + texture2D(u_before, at + vec2(0.0, u_way.y)).a + texture2D(u_before, at - vec2(0.0, u_way.y)).a) * 0.1;
    }
    float grain = fract(sin(dot(v_at, vec2(12.9898, 78.233))) * 43758.5453);
    foam = max(0.0, foam * u_foam.x - u_foam.z * grain) + texture2D(u_push, v_at).b;
    gl_FragColor = vec4(clamp(slope * 0.5 + 0.5, 0.0, 1.0), 0.5, clamp(foam, 0.0, 1.0));
}
