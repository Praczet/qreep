#version 440

// KIP closing: the card turns to oil. Its picture blurs into stains, it rounds off and
// gathers into heavy blobs that pull necks between them, and they sink off the screen.
// The shape is one distance field: a shrinking body and four drops, melted together.
//
// After a change, compile it again from this folder:
//   /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o KipBlob.frag.qsb KipBlob.frag
// Then restart Qreep: Qt keeps the old shader for as long as the file name is the same.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float melt;     // 0 solid, 1 gone
    vec2 size;      // the panel, in pixels
    vec4 card;      // x, y, width, height of the card in the panel
    vec4 oilColor;
    vec4 rimColor;
    vec4 sheenColor;
    float corner;   // the card's own corner radius
};

layout(binding = 1) uniform sampler2D source;

// Half size and middle of the body. Its bottom stays put while the top drains into it.
vec2 bodyHalf() {
    return mix(card.zw * 0.5, vec2(170.0, 105.0), smoothstep(0.0, 0.72, melt));
}

float sink(float start, float power) {
    return pow(clamp((melt - start) / (1.0 - start), 0.0, 1.0), power);
}

vec2 bodyMiddle(vec2 halfSize) {
    float bottom = card.y + card.w;

    return vec2(card.x + card.z * 0.5, bottom - halfSize.y + (size.y - bottom + 420.0) * sink(0.4, 2.6));
}

float join(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;

    return min(a, b) - h * h * k * 0.25;
}

// side: where along the card's width, from -0.5 to 0.5.
float drop(vec2 p, float side, float radius, float start) {
    float bottom = card.y + card.w;
    float x = card.x + card.z * (0.5 + side * mix(1.0, 0.72, melt));
    float y = bottom - radius - 24.0 + (size.y - bottom + 420.0) * sink(start, 1.9);
    float grown = radius * smoothstep(0.0, 0.3, melt);

    return length((p - vec2(x, y)) * vec2(1.0, 0.88)) - grown;
}

// Negative inside the oil, in pixels.
float oil(vec2 p) {
    vec2 halfSize = bodyHalf();
    float round_ = min(mix(corner, 105.0, smoothstep(0.0, 0.4, melt)), min(halfSize.x, halfSize.y));
    vec2 q = abs(p - bodyMiddle(halfSize)) - halfSize + round_;
    float body = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_;
    // How readily the blobs stick together: most in the middle, then the necks give way.
    float k = mix(1.0, 150.0, smoothstep(0.0, 0.25, melt)) * mix(1.0, 0.6, smoothstep(0.5, 0.8, melt));

    // Slow swell, so no edge stays straight.
    body += 16.0 * smoothstep(0.0, 0.25, melt) * sin(p.x * 0.011 + melt * 5.0) * cos(p.y * 0.009 - melt * 3.0);

    float d = join(body, drop(p, -0.31, 66.0, 0.10), k);

    d = join(d, drop(p, 0.06, 88.0, 0.0), k);
    d = join(d, drop(p, 0.36, 56.0, 0.2), k);
    return join(d, drop(p, 0.21, 44.0, 0.08), k);
}

// The launcher's picture, swirled and more and more out of focus.
vec4 stains(vec2 p) {
    vec2 halfSize = bodyHalf();
    vec2 at = (p - bodyMiddle(halfSize)) / halfSize * card.zw * 0.5;
    float reach = 90.0 * smoothstep(0.0, 0.4, melt);
    // The smaller copies of the picture (layer.mipmap) fill the gaps between the taps.
    // The level is set by hand: guessed per pixel it jumps, and leaves dark bars.
    float blur = min(log2(1.0 + reach * 0.6), 5.0);
    vec2 inside = card.zw * 0.5 - corner * 0.5 - exp2(blur) * 0.6;

    at += vec2(sin(at.y * 0.012 + melt * 4.0), sin(at.x * 0.010 - melt * 3.0)) * 60.0 * smoothstep(0.0, 0.5, melt);

    vec4 sum = vec4(0.0);

    for (int i = 0; i < 20; i++) {
        float turn = float(i) * 2.39996;
        vec2 tap = at + vec2(cos(turn), sin(turn)) * reach * sqrt(float(i) / 20.0);

        // Stay inside the card, clear of its rim and round corners.
        tap = clamp(tap, -inside, inside);
        sum += textureLod(source, (card.xy + card.zw * 0.5 + tap) / size, blur);
    }
    return sum / 20.0;
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 solid = texture(source, qt_TexCoord0);
    float d = oil(p);
    float turned = smoothstep(0.0, 0.1, melt);
    vec4 liquid = vec4(0.0);

    if (d < 1.0) {
        vec4 stain = stains(p);
        float thick = clamp(-d / 46.0, 0.0, 1.0);
        vec2 slope = vec2(oil(p + vec2(1.0, 0.0)) - d, oil(p + vec2(0.0, 1.0)) - d) * (1.0 - thick) * (1.0 - thick);
        float light = max(dot(slope, normalize(vec2(-0.5, -0.85))), 0.0);
        float shade = max(dot(slope, normalize(vec2(0.4, 0.9))), 0.0);
        vec3 color = mix(stain.rgb / max(stain.a, 0.01), oilColor.rgb, 0.25 * smoothstep(0.1, 0.6, melt));

        // Blurring greys the picture; give the colours back.
        color = max(mix(vec3(dot(color, vec3(0.3, 0.6, 0.1))), color, 1.0 + 0.9 * smoothstep(0.1, 0.5, melt)), 0.0);

        // Light on the upper edges, a coloured film along the lower ones.
        color += rimColor.rgb * (0.30 * light + 0.45 * pow(light, 5.0)) * turned;
        color = mix(color, sheenColor.rgb, 0.35 * shade * turned);
        liquid = vec4(color, 1.0) * mix(solid.a, 0.96, turned) * clamp(0.5 - d, 0.0, 1.0);
    }
    fragColor = mix(solid, liquid, turned) * qt_Opacity;
}
