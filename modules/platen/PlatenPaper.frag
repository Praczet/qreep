#version 440

// One sheet of old paper and the lamp that shines on it. Everything on the paper is
// computed in paper coordinates, so grain and stains travel with the sheet.
//
// After a change, compile it again from this folder:
//   /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o PlatenPaper.frag.qsb PlatenPaper.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pad;       // room around the sheet for its shadow
    vec2 size;       // this item, in pixels
    vec2 lamp;       // the lamp, in this item
    vec2 aim;        // unit vector, where the lamp points
    float paperTop;  // top edge of the sheet, in this item
    float seed;
    float age;
    float grain;
    float light;     // 0 lamp off, 1 on
    float ambient;
    float spread;    // half the cone, in radians
    float drop;      // how far the lamp hangs below the typing line
    float reach;     // where the cone ends, in pixels from the lamp
    vec3 band;       // lit lines: top, bottom, strength
    vec4 paperColor;
    vec4 stainColor;
    vec4 lampColor;
    vec4 printColor;
    vec4 spotColor;
    vec2 printSize;  // the calendar header; no height, no header
    vec2 misprint;
};

layout(binding = 1) uniform sampler2D blackInk;
layout(binding = 2) uniform sampler2D spotInk;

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

float fbm(vec2 p) {
    float sum = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 4; i++) {
        sum += amp * noise(p);
        p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3;
        amp *= 0.5;
    }
    return sum;
}

// Distance to the edge of the sheet, positive inside. It has no bottom: that is below the desk.
float sheet(vec2 q, float width) {
    float torn = (fbm(q * 0.018 + seed) - 0.47) * 6.0 + (noise(q * 0.35 + seed) - 0.5) * 2.0 * age;
    return min(min(q.x, width - q.x), q.y) + torn;
}

float relief(vec2 q) {
    return fbm(q * 0.0065 + seed) * 26.0 + fbm(q * 0.05 + seed) * 2.6;
}

// Brown spots, a few per sheet.
float foxing(vec2 q) {
    vec2 cell = floor(q / 130.0);
    float spots = 0.0;
    for (int y = -1; y <= 1; y++)
        for (int x = -1; x <= 1; x++) {
            vec2 c = cell + vec2(x, y);
            float chance = hash(c + seed * 3.1);
            if (chance < 0.72)
                continue;
            vec2 at = (c + 0.2 + 0.6 * vec2(hash(c + seed + 5.0), hash(c + seed + 9.0))) * 130.0;
            float radius = 2.0 + 9.0 * pow(hash(c + seed + 13.0), 3.0);
            float d = length(q - at) + (noise(q * 0.3) - 0.5) * 5.0;
            spots += smoothstep(radius, radius * 0.2, d) * (0.3 + 0.7 * hash(c + 21.0));
        }
    return min(spots, 1.0);
}

// Ink through a screen: solid where the plate is solid, dots where it is not, thin where
// the squeegee was tired, and missing where dust sat on the mesh.
float printed(float tone, vec2 q, float angle) {
    vec2 turned = mat2(cos(angle), -sin(angle), sin(angle), cos(angle)) * q / 6.0;
    float dot = length(fract(turned) - 0.5);
    float radius = sqrt(tone) * 0.74;
    float ink = tone > 0.97 ? 1.0 : smoothstep(radius + 0.1, radius - 0.1, dot) * smoothstep(0.02, 0.1, tone);
    float dust = smoothstep(0.8, 0.88, noise(q * 0.42 + seed * 5.0)) * smoothstep(0.45, 0.7, noise(q * 0.03 + seed));
    float mesh = 0.93 + 0.07 * noise(q * 1.1);
    float coat = 0.8 + 0.2 * smoothstep(0.25, 0.6, fbm(q * 0.02 + seed * 2.0));
    return ink * mesh * coat * (1.0 - 0.8 * dust);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 q = p - vec2(pad, paperTop);
    float width = size.x - 2.0 * pad;
    float d = sheet(q, width);
    float inside = smoothstep(-0.7, 0.7, d);

    vec2 away = max(max(-(q - vec2(0.0, 14.0)), q - vec2(width, 1e6)), 0.0);
    float shadow = 0.6 * exp(-dot(away, away) / (pad * pad * 0.16));
    if (inside <= 0.0) {
        // Fade out before the item ends, or the shadow has a visible border.
        shadow *= smoothstep(0.0, pad * 0.4, min(p.x, size.x - p.x));
        fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity;
        return;
    }

    vec3 color = paperColor.rgb;
    float cloud = fbm(q * 0.0045 + seed * 1.7);
    float tooth = noise(q * 0.9 + seed) * 0.5 + hash(floor(q) + seed) * 0.5 - 0.5;
    float fibre = smoothstep(0.76, 0.95, noise(vec2(q.x * 0.045 + noise(q * 0.03) * 5.0, q.y * 0.8) + seed));

    color *= 1.0 + (cloud - 0.47) * 0.3 * age;
    color = mix(color, stainColor.rgb, 0.3 * age * exp(-max(d, 0.0) / 34.0) + 0.14 * age * exp(-max(d, 0.0) / 150.0));
    color = mix(color, stainColor.rgb, 0.38 * age * foxing(q));
    color *= 1.0 + tooth * 0.16 * grain - fibre * 0.07 * grain;

    // Read outside the branch: at its edge the GPU would pick the smallest mip level.
    vec2 rough = (vec2(noise(q * 0.6), noise(q * 0.6 + 40.0)) - 0.5) * 0.9;
    vec2 field = max(printSize, vec2(1.0));
    float spotTone = texture(spotInk, (q + rough - misprint) / field).a;
    float blackTone = texture(blackInk, (q + rough) / field).a;

    if (printSize.y > 0.0 && q.y < printSize.y) {
        // Multiplied, because ink on ink gets darker.
        float spot = printed(spotTone, q, 0.26);
        float black = printed(blackTone, q, 0.78);
        // On dark paper only an opaque ink shows.
        float dark = smoothstep(0.6, 0.35, dot(paperColor.rgb, vec3(0.3, 0.59, 0.11)));
        color = mix(color, mix(color * spotColor.rgb * 1.12, spotColor.rgb, dark), spot);
        color = mix(color, mix(printColor.rgb, color * printColor.rgb, 0.35), black * 0.94);
    }

    // Shallow dents, lit from the lamp when it is on and from the top left when it is not.
    vec2 toLamp = lamp - p;
    // The lamp hangs above the page: right under it dents cast no shadow, or it gets rings.
    vec2 from = mix(vec2(-0.6, -0.8), toLamp / sqrt(dot(toLamp, toLamp) + 90000.0), light);
    float h = relief(q);
    vec2 slope = vec2(relief(q + vec2(2.0, 0.0)) - h, relief(q + vec2(0.0, 2.0)) - h) * 0.5;
    color *= 1.0 - dot(slope, from) * 0.42 * age;

    float len = length(toLamp);
    float angle = acos(clamp(dot(-toLamp / max(len, 0.001), aim), -1.0, 1.0));
    // It fades in over the first stretch: a beam that starts as a needle point looks drawn.
    float cone = smoothstep(spread * 1.35, spread * 0.4, angle) * smoothstep(0.0, 80.0, len) * smoothstep(reach, reach * 0.3, len);
    // Light bounces off the paper around the lamp, so the line being typed is never dark.
    float pool = 0.55 * exp(-pow(toLamp.x / 250.0, 2.0) - pow((toLamp.y - drop - 8.0) / 85.0, 2.0));
    // Long soft edges and dimmer sides, or it looks like selected text.
    float side = smoothstep(0.0, width * 0.3, min(q.x, width - q.x));
    float lines = band.z * smoothstep(band.x - 75.0, band.x + 12.0, p.y) * smoothstep(band.y + 60.0, band.y - 8.0, p.y) * mix(0.62, 1.0, side);
    float lit = 1.0 - (1.0 - cone) * (1.0 - pool) * (1.0 - lines);
    // Shadow is bluish, but bright paper is not in shadow: the tint goes as ambient rises.
    vec3 shade = 0.94 * ambient * mix(vec3(0.915, 0.98, 1.15), vec3(1.0), smoothstep(0.56, 1.0, ambient));
    vec3 lamplight = mix(shade, lampColor.rgb * 1.12, lit);

    color *= mix(vec3(0.94), lamplight, light);
    fragColor = vec4(clamp(color, 0.0, 1.0) * inside, max(inside, shadow)) * qt_Opacity;
}
