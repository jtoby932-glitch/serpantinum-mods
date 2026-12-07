#version 440
// lock-styles "Signal": a CRT. power: 0 = off (a dot), 0.5 = a bright line, 1 = full picture.
// glitch: colour split and torn lines; flick: a key's brief flicker.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float glitch;
    float flick;
    float power;
    float lines;
    vec4 tint;
};
layout(binding = 1) uniform sampler2D src;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void main() {
    vec2 uv = qt_TexCoord0;
    // switching on/off: first squash to a line (y), then to a dot (x)
    float sy = clamp(power * 2.0, 0.0, 1.0);
    float sx = clamp(power * 2.0 - 1.0, 0.0, 1.0);
    sy = max(sy, 0.004); sx = max(sx * 1.0, 0.0);
    float lineW = mix(0.02, 1.0, sx);
    vec2 c = uv - 0.5;
    if (power < 0.5) {
        // a line shrinking to a dot
        float w = power * 2.0;
        float d = abs(c.y) * 400.0 + max(0.0, abs(c.x) - w * 0.5) * 30.0;
        float glow = exp(-d) * step(0.001, power);
        fragColor = vec4(mix(tint.rgb, vec3(1.0), 0.7) * glow, glow) * qt_Opacity;
        return;
    }
    float s = clamp((power - 0.5) * 2.0, 0.0, 1.0);
    float sh = mix(0.003, 1.0, s * s);
    if (abs(c.y) > sh * 0.5) { fragColor = vec4(0.0); return; }
    vec2 p = vec2(c.x, c.y / sh) + 0.5;
    // a gentle bulge
    vec2 b = p - 0.5;
    p = 0.5 + b * (1.0 + 0.035 * dot(b, b) * 4.0);
    if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) { fragColor = vec4(0.0, 0.0, 0.0, 1.0) * qt_Opacity; return; }
    // torn lines
    float band = floor(p.y * 48.0);
    float tear = glitch * (hash(band + floor(time * 18.0)) - 0.5) * 0.12 * step(0.75, hash(band * 3.1 + floor(time * 9.0)));
    float split = 0.0015 + glitch * 0.012 + flick * 0.004;
    float r = texture(src, vec2(p.x + tear + split, p.y)).r;
    float g = texture(src, vec2(p.x + tear, p.y)).g;
    float bl = texture(src, vec2(p.x + tear - split, p.y)).b;
    vec3 col = vec3(r, g, bl);
    // scanlines, a slow rolling bar, noise, vignette
    float scan = 0.82 + 0.18 * sin(p.y * lines * 3.14159);
    float roll = 1.0 + 0.05 * smoothstep(0.0, 0.06, 0.06 - abs(fract(p.y - time * 0.08) - 0.5));
    float noise = (hash(p.y * 913.0 + p.x * 117.0 + time * 61.0) - 0.5) * (0.05 + glitch * 0.2);
    float vig = smoothstep(0.85, 0.25, length(b));
    col = col * scan * roll + noise;
    col *= mix(0.55, 1.0, vig) * (1.0 - flick * 0.25);
    // the bright line flash just after switching on
    col += mix(tint.rgb, vec3(1.0), 0.5) * (1.0 - s) * 0.8;
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
