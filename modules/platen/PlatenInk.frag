#version 440
#extension GL_GOOGLE_include_directive : require

// A tired machine: every letter lands a little off, always the same way in the same place.
// And a tired ribbon: takes ink out of the letters where the paper is rough.
//   /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o PlatenInk.frag.qsb PlatenInk.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float wear;
    vec2 size;
    float feed; // how far the paper has moved, in pixels
    float seed;
    vec2 cell;   // one letter
    vec2 origin; // baseline of the first letter
    float shift; // pixels
    float tilt;  // radians
    float swell; // how much too big a letter lands
    // Letters still settling: column, line, heat (1 just hit, 0 settled).
    vec4 strike0;
    vec4 strike1;
    vec4 strike2;
    vec4 strike3;
    // The lamp, as in PlatenPaper.frag.
    vec2 lamp;
    vec2 aim;
    float light;
    float ambient;
    float spread;
    float reach;
    float drop;
    vec3 band;
    vec4 lampColor;
};

layout(binding = 1) uniform sampler2D source;

#include "PlatenLight.glsl"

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

// Ink of the letter in cell `key`, for a pixel `off` from the middle of that cell.
vec4 letter(vec2 key, vec2 off, vec2 q, float heat) {
    vec2 id = key + seed;
    float turn = (hash(id + 17.0) * 2.0 - 1.0) * tilt;
    vec2 moved = off / (1.0 + swell * heat);
    moved += vec2(-moved.y, moved.x) * turn + (vec2(hash(id), hash(id + 5.0)) * 2.0 - 1.0) * shift;
    // A swollen letter reaches over its cell. It must not drag its neighbours along.
    if (heat > 0.0 && any(greaterThan(abs(moved), cell * 0.5)))
        return vec4(0.0);

    vec2 at = qt_TexCoord0 + (moved - off) / size;
    vec4 ink = texture(source, at);
    if (heat > 0.0) {
        vec2 fat = 0.6 * heat / size;
        ink = max(ink, max(max(texture(source, at + vec2(fat.x, 0.0)), texture(source, at - vec2(fat.x, 0.0))),
                           max(texture(source, at + vec2(0.0, fat.y)), texture(source, at - vec2(0.0, fat.y)))));
    }

    float press = 0.82 + 0.18 * hash(id + 31.0);
    float speck = smoothstep(0.62, 0.9, noise(q * 0.75 + seed));
    float patches = noise(q * 0.07 + seed);
    float worn = press * (1.0 - wear * (0.75 * speck + 0.4 * patches));
    return ink * mix(worn, 1.0, heat);
}

vec4 struck(vec4 strike, vec2 grid, vec2 q) {
    if (strike.z <= 0.0)
        return vec4(0.0);
    return letter(strike.xy, (grid - strike.xy - 0.5) * cell, q, strike.z);
}

void main() {
    vec2 q = qt_TexCoord0 * size + vec2(0.0, feed);
    // Baseline sits at three quarters of the cell.
    vec2 grid = (q - origin) / cell + vec2(0.0, 0.75);
    vec4 ink = letter(floor(grid), (fract(grid) - 0.5) * cell, q, 0.0);

    ink = max(ink, max(max(struck(strike0, grid, q), struck(strike1, grid, q)),
                       max(struck(strike2, grid, q), struck(strike3, grid, q))));

    // Pale ink in the shade would glow. It never gets darker than you can read.
    vec2 p = qt_TexCoord0 * size;
    float lit = lampLit(lamp - p, aim, spread, reach, drop, band, min(p.x, size.x - p.x) / size.x, p.y);
    vec3 lamplight = mix(vec3(max(ambient * 0.94, 0.42)), mix(lampColor.rgb, vec3(1.0), 0.6), lit);
    ink.rgb *= mix(vec3(1.0), lamplight, light);
    fragColor = ink * qt_Opacity;
}
