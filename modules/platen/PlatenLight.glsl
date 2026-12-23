// The lamp, for everything that lies on the sheet: included by PlatenPaper.frag and
// PlatenInk.frag, so the letters are lit by the same light as the paper under them.

// 0 in the shade, 1 in full light. toLamp: from the pixel to the lamp. across: how far the pixel
// is from the nearer side of the sheet, as a share of its width. y: the pixel's, for the lines.
float lampLit(vec2 toLamp, vec2 aim, float spread, float reach, float drop, vec3 band, float across, float y) {
    float len = length(toLamp);
    float angle = acos(clamp(dot(-toLamp / max(len, 0.001), aim), -1.0, 1.0));
    // It fades in over the first stretch: a beam that starts as a needle point looks drawn.
    float cone = smoothstep(spread * 1.35, spread * 0.4, angle) * smoothstep(0.0, 80.0, len) * smoothstep(reach, reach * 0.3, len);
    // Light bounces off the paper around the lamp, so the line being typed is never dark.
    float pool = 0.55 * exp(-pow(toLamp.x / 250.0, 2.0) - pow((toLamp.y - drop - 8.0) / 85.0, 2.0));
    // Long soft edges and dimmer sides, or it looks like selected text.
    float side = smoothstep(0.0, 0.3, across);
    float lines = band.z * smoothstep(band.x - 75.0, band.x + 12.0, y) * smoothstep(band.y + 60.0, band.y - 8.0, y) * mix(0.62, 1.0, side);
    return 1.0 - (1.0 - cone) * (1.0 - pool) * (1.0 - lines);
}
