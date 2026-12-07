#version 440
// lock-styles "Tide": the scene (wallpaper + clock) seen through moving water.
//   level: the water's top edge, 0 = full screen of water, 1 = no water (the desktop shows above it)
//   d0..d7: drops (x, y in 0..1, start time, strength); churn: a wrong password stirring it up
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;
    float churn;
    float aspect;
    float calm;
    vec4 tint;
    vec4 d0; vec4 d1; vec4 d2; vec4 d3; vec4 d4; vec4 d5; vec4 d6; vec4 d7;
};
layout(binding = 1) uniform sampler2D scene;
layout(binding = 2) uniform sampler2D desk;

vec2 drop(vec4 d, vec2 uv, inout float h) {
    float age = time - d.z;
    if (d.w <= 0.0 || age < 0.0 || age > 4.0) return vec2(0.0);
    vec2 p = (uv - d.xy) * vec2(aspect, 1.0);
    float r = length(p);
    float front = age * 0.32;
    float k = r - front;
    float env = 0.6 * exp(-k * k * 420.0) * exp(-age * 1.1) * d.w;
    float w = sin(k * 70.0) * env;
    h += w;
    return (r > 0.0001 ? p / r : vec2(0.0)) * w * 0.018;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float t = time * (1.0 - 0.6 * calm);
    // the swell: a few slow waves crossing
    float h = 0.0;
    vec2 off = vec2(0.0);
    float sw = 0.0035 + churn * 0.02;
    float a1 = sin(uv.x * 9.0 + t * 0.9) + sin(uv.y * 7.0 - t * 0.7);
    float a2 = sin((uv.x + uv.y) * 13.0 + t * 1.3) * 0.6;
    float a3 = churn * sin(uv.x * 37.0 + t * 11.0) * sin(uv.y * 29.0 - t * 9.0);
    off += vec2(cos(uv.y * 11.0 + t), sin(uv.x * 10.0 - t * 0.8)) * sw;
    h += (a1 + a2) * 0.08 + a3 * 0.8;
    off += drop(d0, uv, h); off += drop(d1, uv, h); off += drop(d2, uv, h); off += drop(d3, uv, h);
    off += drop(d4, uv, h); off += drop(d5, uv, h); off += drop(d6, uv, h); off += drop(d7, uv, h);

    // the surface line itself wobbles
    float surf = level + sin(uv.x * 14.0 + time * 2.2) * 0.008 * (1.0 - abs(level * 2.0 - 1.0)) + sin(uv.x * 5.0 - time * 1.4) * 0.012 * step(0.001, level) * step(level, 0.999);
    if (uv.y < surf) {
        fragColor = texture(desk, uv) * qt_Opacity;
        return;
    }
    vec3 c = texture(scene, clamp(uv + off, 0.001, 0.999)).rgb;
    // caustic light where the surface bends most, in the accent
    float caust = smoothstep(0.25, 1.2, h) * 0.16;
    c += tint.rgb * caust;
    // deeper is darker and bluer-accent
    float depth = clamp((uv.y - surf) * 1.2, 0.0, 1.0);
    c = mix(c, c * mix(vec3(1.0), tint.rgb, 0.35), depth * 0.5);
    // foam at the surface line
    float foam = exp(-(uv.y - surf) * 140.0) * step(0.001, level);
    c = mix(c, vec3(1.0), foam * 0.7);
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
