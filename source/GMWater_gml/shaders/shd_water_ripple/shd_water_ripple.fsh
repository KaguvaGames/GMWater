// One step of the splashes. A picture of 8 bits for each colour is enough, so it works on every device: red and green are the height now,
// blue and alpha the height one step before, each in 16 bits.
precision highp float;
varying vec2 v_at;
uniform vec4 u_way;     // one texel, how far the square moved in texels
uniform vec2 u_calm;    // speed squared, what is left after a step
uniform sampler2D u_push;

float height(vec2 at)
{
    vec4 c = texture2D(gm_BaseTexture, at);
    return (floor(c.r * 255.0 + 0.5) * 256.0 + floor(c.g * 255.0 + 0.5)) / 65535.0 - 0.5;
}

vec2 pack(float h)
{
    float v = floor(clamp(h + 0.5, 0.0, 1.0) * 65535.0 + 0.5);
    float high = floor(v / 256.0);
    return vec2(high, v - high * 256.0) / 255.0;
}

void main()
{
    vec2 at = v_at + u_way.zw * u_way.xy;
    vec2 from_rim = min(at, 1.0 - at) / u_way.xy;
    if (min(from_rim.x, from_rim.y) < 1.0)
    {
        gl_FragColor = vec4(pack(0.0), pack(0.0));
        return;
    }
    vec4 c = texture2D(gm_BaseTexture, at);
    float now = (floor(c.r * 255.0 + 0.5) * 256.0 + floor(c.g * 255.0 + 0.5)) / 65535.0 - 0.5;
    float old = (floor(c.b * 255.0 + 0.5) * 256.0 + floor(c.a * 255.0 + 0.5)) / 65535.0 - 0.5;
    float around = height(at + vec2(u_way.x, 0.0)) + height(at - vec2(u_way.x, 0.0)) + height(at + vec2(0.0, u_way.y)) + height(at - vec2(0.0, u_way.y));
    float next = now + (now - old) * u_calm.y + (around - 4.0 * now) * u_calm.x;
    // rings leave the square softly
    float soft = clamp(min(from_rim.x, from_rim.y) / 12.0, 0.0, 1.0);
    next *= 0.998 * mix(0.93, 1.0, soft);
    vec4 push = texture2D(u_push, v_at);
    next += (push.g - push.r) * 0.25;
    if (abs(next) < 0.00003) next = 0.0;
    gl_FragColor = vec4(pack(next), pack(now));
}
