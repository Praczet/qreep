# Orbit Icons

Qreep's own icon set: a disc, two back tiles, and a glyph. Orbit's
`~/.config/qreep/orbit/qreep.json` uses them with `"iconFill": true`.

| Where | What |
| --- | --- |
| `~/Documents/Art/Qreep/` | Inkscape originals. Edit these |
| `assets/orbit/` | Cleaned copies. The ones Orbit loads |

The originals spell it `qreep_ageis_icon.svg`. The copy is `qreep_aegis_icon.svg`,
because this project has already had that argument.

## The Rules

Every file in `assets/orbit/` follows these, which is the whole reason theming
them is easy:

- exactly four colours plus transparent;
- colours written as `fill="#..."` / `stroke="#..."` on the shape itself;
- no CSS, classes, `style=`, opacity, text, hidden shapes, ids, or Inkscape data;
- `viewBox="0 0 138.37203 138.37203"`, drawn at 128x128.

| Colour | Role | Used for |
| --- | --- | --- |
| `#274644` | disc | the round background, plus dark cut-outs in a few glyphs |
| `#8d9579` | tile | the lighter back tiles, some glyph detail |
| `#5e6456` | ink | the darker back tile, and detail drawn on the glyph |
| `#f8f8d0` | glyph | the foreground shape |

Measured contrast today: glyph on disc 9.4, ink on glyph 5.6, tile on disc 3.3.

## What Cleaning Did

Inkscape turned text to outlines first (`Q`, and the `25` in the focus timer), so
the Pixelon font is no longer needed to draw them. Then:

- leftover Papirus `<style>` blocks went. They held the old baked Bloom palette
  and painted nothing;
- `display:none` shapes went;
- each semi-transparent shape became the nearest of the four colours, judged
  against what was actually behind it, or was dropped when that made it vanish.

The visible cost is the faint waveform behind the mic and the headphones. It only
existed as transparency. To bring it back, draw it in a solid `tile` or `ink` in
the original.

A new icon needs the same treatment, so after editing the originals run:

```bash
scripts/qreep-clean-icons_v0.0.1
```

It reads `~/Documents/Art/Qreep`, rewrites `assets/orbit/`, and needs `inkscape`,
`rsvg-convert` and `python-pillow`. It prints what it changed per file. If a file
has a fifth colour it is not finished, however nice it looks: the script will
force it into the four, and a non-zero `removed` is worth a look.

## Plugging Into Unclaimed Bloom

Not built yet. This is the plan.

Add a small Bloom target, `qreep-icons`, shaped like the existing `icons` target:
a recipe, one JSON template holding four colours, and a `plant` hook.

1. **Recipe:** four tokens, `icon_disc`, `icon_tile`, `icon_ink`, `icon_glyph`.
2. **Template:** writes those four colours to a runtime JSON.
3. **Hook:** a small script replaces the four hex values in each file from
   `assets/orbit/`, and writes the result to `~/.cache/qreep/orbit-icons/`.
4. **Orbit:** the `icon` paths in `qreep.json` move to that cache folder.

A plain find-and-replace of four strings is safe because nothing else in these
files is a colour. The masters stay untouched, so a recolour can never drift.

Why not add them to the `ADArt-Papirus-Unclaimed-Bloom` generator with
`__ADART_ICON_*__` tokens? It would work, but it regenerates 305,485 files, and
four-colour icons should not have to wait for that.

### Which colours to use

The obvious mapping is wrong. Using `primaryContainer` for the disc, with the
live palette of 2026-11-09, gave glyph on disc 3.0 and tile on disc 1.3: a muddy
olive coin. This one tested well:

| Token | Source | Result |
| --- | --- | --- |
| `icon_disc` | `background` | |
| `icon_tile` | `outline` | tile on disc 3.0 |
| `icon_ink` | `surface_variant` | ink on glyph 8.1 |
| `icon_glyph` | `on_primary_container` | glyph on disc 11.1 |

Check any new recipe against these floors: glyph on disc 7, ink on glyph 4.5, tile
on disc 2.5.

### Before building it

- Orbit's `Image` may keep a cached copy under an unchanged path, so check that a
  recolour shows up, and give the file names a generation number if it does not.
- Keep a fallback to `assets/orbit/`, so a missing cache folder cannot leave Orbit
  with empty circles.

## Previewing A Set

Render every SVG, then tile them on a dark background:

```bash
mkdir -p /tmp/icon-sheet
for f in assets/orbit/*.svg; do
  rsvg-convert -w 128 -h 128 "$f" -o "/tmp/icon-sheet/$(basename "$f" .svg).png"
done
magick montage /tmp/icon-sheet/*.png -tile 7x -geometry 128x128+6+6 \
  -background '#333842' /tmp/icon-sheet.png
```

`rsvg-convert` is not the renderer Qt uses. For the final check, look at them in
Orbit.
