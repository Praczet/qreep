#version 440

// What you see of the machine below the line: two card fingers pointing at the place where
// the hammer hits, the hooks that hold the ribbon, and the plate between them. Nothing
// reaches over the letters.
//
// Drawn in units where one letter is 28.6 wide (the photo it was measured from), with the
// middle of the next letter on the baseline at 0, 0.
//   /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o PlatenGuide.frag.qsb PlatenGuide.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float unit;   // pixels per drawing unit
    vec2 size;
    vec2 origin;  // the 0, 0 above, in this item
    float age;    // 0 new, 1 long out of production
    float light;  // 0 lamp off, 1 on
    float glint;  // 1 as a letter hits, 0 at rest
    vec4 steel;
};

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float bar(vec2 p, vec2 a, vec2 b, float from, float to) {
    vec2 ab = b - a;
    float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
    return length(p - a - ab * t) - mix(from, to, t);
}

float box(vec2 p, vec2 middle, vec2 halfSize, float corner) {
    vec2 q = abs(p - middle) - halfSize + corner;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
}

float fingers(vec2 p) {
    p.x = abs(p.x);
    return bar(p, vec2(38.0, 15.0), vec2(190.0, 155.0), 4.2, 6.5);
}

float hooks(vec2 p) {
    p.x = abs(p.x);
    float leg = bar(p, vec2(50.0, 82.0), vec2(57.0, 190.0), 5.0, 13.0);
    vec2 c = p - vec2(61.0, 82.0);
    float curl = c.y < 0.0 ? abs(length(c) - 11.0) - 3.4 : length(vec2(abs(c.x) - 11.0, c.y)) - 3.4;
    float tip = bar(p, vec2(72.0, 82.0), vec2(71.0, 89.0), 3.4, 2.4);
    return min(leg, min(curl, tip));
}

float plate(vec2 p) {
    return max(box(p, vec2(0.0, 290.0), vec2(35.0, 200.0), 3.0), 10.0 - length(p - vec2(0.0, 121.0)));
}

float all(vec2 p) {
    return min(fingers(p), min(hooks(p), plate(p)));
}

// Premultiplied metal of one part. `tone` is how light its steel is.
vec4 part(float d, float right, float below, vec2 p, float tone) {
    float metal = smoothstep(0.6, -0.6, d * unit);
    vec2 slope = vec2(right - d, below - d);
    float facing = dot(normalize(slope + 1e-4), vec2(-0.45, -0.9));
    float edge = smoothstep(-3.6, -0.6, d);
    float worn = smoothstep(0.5, 0.8, noise(p * 0.06 + 3.0) * 0.6 + noise(p * 0.17) * 0.4 + 0.14 * edge) * age;
    float pits = smoothstep(0.8, 0.92, noise(p * 0.55 + 11.0)) * age;

    vec3 color = steel.rgb * tone * (0.88 + 0.2 * noise(vec2(p.x * 0.5, p.y * 0.05)));
    color = mix(color, vec3(0.34, 0.27, 0.2) * (0.5 + tone), 0.45 * worn);
    color *= 1.0 - 0.4 * pits;
    color += edge * facing * (0.26 + 0.3 * glint);
    return vec4(clamp(color, 0.0, 1.0), 1.0) * metal;
}

vec4 over(vec4 top, vec4 under) {
    return top + under * (1.0 - top.a);
}

void main() {
    vec2 p = (qt_TexCoord0 * size - origin) / unit;
    vec2 r = p + vec2(1.0, 0.0);
    vec2 b = p + vec2(0.0, 1.0);

    float shadow = 0.42 * smoothstep(9.0, -5.0, all(p - vec2(3.0, 7.0)));
    vec4 result = part(fingers(p), fingers(r), fingers(b), p, 0.36);
    result = over(part(plate(p), plate(r), plate(b), p, 0.62), result);
    result = over(part(hooks(p), hooks(r), hooks(b), p, 0.72), result);

    // The lamp is up at the letter; down here it gets dark.
    float depth = smoothstep(35.0, 130.0, p.y);
    result.rgb *= mix(vec3(0.95), mix(vec3(1.1, 1.0, 0.84), vec3(0.5, 0.5, 0.53), depth), light);
    fragColor = over(result, vec4(0.0, 0.0, 0.0, shadow)) * qt_Opacity;
}
