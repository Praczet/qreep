#version 440

// A cover as printing ink: dark parts become ink, which the paper then turns into dots.
//   /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o PlatenCover.frag.qsb PlatenCover.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float negative; // 1 on dark paper, where the ink is light
};

layout(binding = 1) uniform sampler2D source;

void main() {
    const vec3 eye = vec3(0.3, 0.59, 0.11);
    // Around its own average, or a dark cover would be one black block.
    float average = dot(textureLod(source, vec2(0.5), 12.0).rgb, eye);
    float light = mix(0.55, 0.26, negative) + (dot(texture(source, qt_TexCoord0).rgb, eye) - average) * 1.7;
    // Lighter midtones: the dots grow together on paper and make everything darker.
    light = pow(clamp(light, 0.0, 1.0), mix(0.5, 0.8, negative));
    float ink = min(mix(1.0 - light, light, negative), 0.96);
    fragColor = vec4(0.0, 0.0, 0.0, ink) * qt_Opacity;
}
