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

Built. A new theme recolours the icons the next time Orbit opens.

The target is `qreep-icons` in `unclaimed-bloom/targets/`, listed next to `qreep`
in every `daily*` profile that has it, with the same recipe name.

1. **Recipe:** four tokens, `icon_disc`, `icon_tile`, `icon_ink`, `icon_glyph`.
2. **Template:** `colors.json`, those four colours.
3. **Hook:** copies that file to `~/.cache/qreep/orbit-icons/` and runs
   `scripts/qreep-recolor-icons`, which writes recoloured copies beside it.
4. **Orbit:** `qreep.json` still points at `assets/orbit/`. `OrbitNode.qml` loads
   the cached copy of any icon from there, and falls back to the plain one if the
   copy is missing. Its image cache is off, or it would keep the old colours.

A plain find-and-replace of four strings is safe because nothing else in these
files is a colour. The masters stay untouched, so a recolour can never drift.

After adding or redrawing an icon, the cached copies are out of date until the
next theme change. To refresh them now:

```bash
scripts/qreep-clean-icons_v0.0.1
scripts/qreep-recolor-icons
```

To apply only this target by hand, for the profile in use:

```bash
spore sow daily-nord-tweak-dark-blooming qreep-icons
spore grow daily-nord-tweak-dark-blooming qreep-icons
spore plant daily-nord-tweak-dark-blooming qreep-icons
```

Why not add them to the `ADArt-Papirus-Unclaimed-Bloom` generator with
`__ADART_ICON_*__` tokens? It would work, but it regenerates 305,485 files, and
four-colour icons should not have to wait for that.

### Which colours to use

The obvious mapping is wrong. Using `primaryContainer` for the disc, with the
live palette of 2026-11-09, gave glyph on disc 3.0 and tile on disc 1.3: a muddy
olive coin. The recipes use this instead:

| Token | Source | Graphite recipe |
| --- | --- | --- |
| `icon_disc` | `background` | `background` |
| `icon_tile` | `outline` | `comment` |
| `icon_ink` | `surface_variant` | `border` |
| `icon_glyph` | `on_primary_container` | `foreground` |

Graphite has its own column because `outline` and `surface_variant` are the same
colour in that recipe, and the two back tiles would merge.

Floors: glyph on disc 7, ink on glyph 4.5, tile on disc 2.5. The script warns when
a theme falls below one, but `spore plant` may not show that output, so run
`scripts/qreep-recolor-icons` by hand when checking a new recipe.

| Profile | glyph/disc | ink/glyph | tile/disc |
| --- | --- | --- | --- |
| `daily-nord-tweak-dark-blooming` | 11.1 | 8.1 | 3.0 |
| `daily-ash-dark-blooming` | 13.5 | 10.4 | 3.6 |
| `daily` | 12.5 | 8.5 | 4.3 |
| `daily-graphite-tweak` | 9.2 | 5.5 | 2.8 |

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
