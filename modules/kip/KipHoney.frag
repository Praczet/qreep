#version 440

// KIP's card made of honey: it sticks to the screen edges. Card and edges are distance
// fields melted together, like POV-Ray's blobs, so near an edge the card flares out into
// it and pulled away it hangs on a neck that thins from the sides. The item this is drawn
// on supplies the filling; this cuts the shape out of it and draws the rim.
//
// After a change, compile it again from this folder:
//   /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o KipHoney.frag.qsb KipHoney.frag
// Then restart Qreep: Qt keeps the old shader for as long as the file name is the same.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float corner;   // the card's corner radius
    vec2 size;      // this item, in pixels
    vec2 origin;    // where it starts on the screen
    vec2 screen;    // the screen, in pixels
    vec4 card;      // x, y, width, height of the card on the screen
    vec4 rimColor;
    vec4 neckColor; // the rim where card and edge pull at each other
    float reach;    // how far the honey pulls, in pixels
    float stick;    // 0 not sticky, 1 honey
};

layout(binding = 1) uniform sampler2D source;

vec2 join(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;

    return vec2(min(a, b) - h * h * k * 0.25, h);
}

// Pulls harder in the middle of a side the wider the gap, so a neck forms.
float pull(float gap, float along) {
    float stretch = smoothstep(26.0, 110.0, gap);

    return max(1.0, stick * reach * mix(1.0, 2.3 * (1.0 - 0.95 * min(along * along * 1.6, 1.0)), stretch));
}

// x: distance to the honey, negative inside. y: how much an edge pulls here, 0 to 1.
vec2 honey(vec2 p) {
    vec2 halfSize = card.zw * 0.5;
    vec2 from = p - card.xy - halfSize;
    vec2 q = abs(from) - halfSize + corner;
    float body = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
    vec2 along = abs(from) / halfSize;
    vec2 last = screen - card.xy - card.zw;

    vec2 up = join(body, p.y + 1.0, pull(card.y, along.x));
    vec2 down = join(up.x, screen.y - p.y + 1.0, pull(last.y, along.x));
    vec2 left = join(down.x, p.x + 1.0, pull(card.x, along.y));
    vec2 right = join(left.x, screen.x - p.x + 1.0, pull(last.x, along.y));

    return vec2(right.x, max(max(up.y, down.y), max(left.y, right.y)));
}

void main() {
    vec2 p = origin + qt_TexCoord0 * size;
    vec2 field = honey(p);
    float dx = honey(p + vec2(1.0, 0.0)).x - field.x;
    float dy = honey(p + vec2(0.0, 1.0)).x - field.x;
    // In real pixels: melted fields are not evenly steep.
    float d = field.x / max(length(vec2(dx, dy)), 0.35);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    // The bare screen edge has no rim, only the honey on it.
    float rim = smoothstep(2.2, 0.4, abs(d + 0.8)) * smoothstep(0.0, 1.5, min(min(p.x, p.y), min(screen.x - p.x, screen.y - p.y)));
    vec4 line = mix(rimColor, neckColor, field.y * field.y);

    line = vec4(line.rgb, 1.0) * line.a * rim;
    vec4 filling = texture(source, qt_TexCoord0);

    fragColor = (filling * (1.0 - line.a) + line) * inside * qt_Opacity;
}
