#!/usr/bin/env python3
"""
Generate custom condensed bold anti-aliased BMFonts (RobotoCondensed-Bold) for M3 You watch face:
- resources/fonts/ui_bold.fnt & ui_bold_sm.fnt (390x390 vivoactive 6: 22px / 19px)
- resources-round-416x416/fonts/ui_bold.fnt & ui_bold_sm.fnt (416x416 Forerunner 265: 24px / 20px)
- resources-round-454x454/fonts/ui_bold.fnt & ui_bold_sm.fnt (454x454 Venu 3: 25px / 22px)

Ensures 100% identical true bold condensed typography across devices for:
- Top-left curved date arc
- Top-right configurable progress arc (23 data fields)
- Right-side 3 expressive data chips
- Bottom curved steps/progress capsule
"""

import argparse
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

from font_resolver import (
    FontNotFoundError,
    configure_cli_overrides,
    resolve_font,
)

BASE_DIR = os.path.dirname(TOOLS_DIR)

# Complete character set covering all Date, Battery, 23 DataFields, units & symbols
CHARSET = (
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "abcdefghijklmnopqrstuvwxyz"
    "0123456789"
    ",.:%/-+'°!?()_#$&*;<=>@[]^~|"
)


def resolve_font_path(
    font_override: str | None = None,
    extra_dirs: list[str] | None = None,
) -> tuple[str, float]:
    """
    Locate RobotoCondensed-Bold.ttf (preferred, scale_x=1.0) across platforms,
    or fallback to Roboto-Bold.ttf with horizontal condensed scaling (0.84x).
    Supports --font / --font-dir CLI arguments and M3_FONT_PATH / M3_FONT_DIR env vars.
    """
    explicit = font_override or os.environ.get("M3_FONT_PATH", "").strip() or None
    if explicit:
        path = resolve_font(
            ["RobotoCondensed-Bold.ttf", "Roboto-Bold.ttf"],
            role="UI Condensed Bold",
            source_hint="Google Fonts Roboto Condensed Bold or tools/fonts/Roboto-Bold.ttf",
            font_override=font_override,
            extra_dirs=extra_dirs,
        )
        return path, 1.0

    try:
        path = resolve_font(
            ["RobotoCondensed-Bold.ttf"],
            role="Roboto Condensed Bold",
            source_hint="Google Fonts (RobotoCondensed-Bold.ttf) or Garmin Connect IQ Fonts",
            extra_dirs=extra_dirs,
            allow_global_override=False,
        )
        return path, 1.0
    except FontNotFoundError:
        pass

    path = resolve_font(
        ["Roboto-Bold.ttf"],
        role="Roboto Condensed Bold (fallback: Roboto Bold)",
        source_hint="Google Fonts (RobotoCondensed-Bold.ttf / Roboto-Bold.ttf) or tools/fonts/Roboto-Bold.ttf",
        fc_patterns=("Roboto Condensed:bold", "Roboto:bold"),
        extra_dirs=extra_dirs,
        allow_global_override=False,
    )
    return path, 0.84


def generate_ui_bmfont(
    out_dir: str,
    font_name: str,
    font_size: int,
    ttf_path: str,
    scale_x: float = 1.0,
) -> None:
    os.makedirs(out_dir, exist_ok=True)
    ss = 4
    font_ss = ImageFont.truetype(ttf_path, font_size * ss)

    tmp = Image.new("L", (1, 1), 0)
    td = ImageDraw.Draw(tmp)

    # Measure reference cap-height ("H" and "0") using anchor='ls' (left-baseline)
    # Using baseline anchor guarantees every glyph shares the exact same baseline.
    cap_box = td.textbbox((0, 0), "H0", font=font_ss, anchor="ls")
    cap_ascent_ss = -cap_box[1]  # pixels above baseline
    cap_ascent = cap_ascent_ss / float(ss)

    # Measure max descender among lowercase & comma (e.g. "gjpqy,")
    desc_box = td.textbbox((0, 0), "gjpqy,", font=font_ss, anchor="ls")
    desc_ss = max(0, desc_box[3])
    desc_px = int(math.ceil(desc_ss / float(ss)))

    # Symmetric vertical padding around cap-height so uppercase & digits are 0.0px vertically centered
    # under Graphics.TEXT_JUSTIFY_VCENTER, while descenders still fit cleanly inside lineHeight.
    vert_pad = max(3, desc_px)
    cap_h_px = int(round(cap_ascent))
    line_h = cap_h_px + vert_pad * 2
    baseline_y = vert_pad + cap_h_px

    # Render each glyph in supersampled space relative to a fixed baseline
    glyph_records = []
    canvas_w_ss = font_size * ss * 3
    canvas_h_ss = (line_h + 6) * ss
    origin_x_ss = font_size * ss
    origin_y_ss = (baseline_y + 3) * ss

    for ch in CHARSET:
        adv_ss = td.textlength(ch, font=font_ss) * scale_x
        xadvance = max(1, int(round(adv_ss / float(ss))))

        img = Image.new("L", (canvas_w_ss, canvas_h_ss), 0)
        d = ImageDraw.Draw(img)
        d.text((origin_x_ss, origin_y_ss), ch, fill=255, font=font_ss, anchor="ls")

        if abs(scale_x - 1.0) > 1e-4:
            scaled_w = max(1, int(round(canvas_w_ss * scale_x)))
            img = img.resize((scaled_w, canvas_h_ss), Image.Resampling.LANCZOS)
            eff_origin_x_ss = origin_x_ss * scale_x
        else:
            eff_origin_x_ss = float(origin_x_ss)

        nz = img.getbbox()
        if nz is None:
            glyph_records.append((ch, None, 0, 0, xadvance))
            continue

        # Expand crop by 1px at 1x on each side (aligned to ss grid) for clean AA edges
        x0_1x = int(math.floor((nz[0] - eff_origin_x_ss) / float(ss)))
        x1_1x = int(math.ceil((nz[2] - eff_origin_x_ss) / float(ss)))
        y0_1x = int(math.floor((nz[1] - (origin_y_ss - baseline_y * ss)) / float(ss)))
        y1_1x = int(math.ceil((nz[3] - (origin_y_ss - baseline_y * ss)) / float(ss)))

        # Clamp vertical bounds to [0, line_h]
        y0_1x = max(0, y0_1x)
        y1_1x = min(line_h, max(y0_1x + 1, y1_1x))

        gw = max(1, x1_1x - x0_1x)
        gh = max(1, y1_1x - y0_1x)

        crop_l = int(round(eff_origin_x_ss + x0_1x * ss))
        crop_r = int(round(eff_origin_x_ss + x1_1x * ss))
        crop_t = int(round((origin_y_ss - baseline_y * ss) + y0_1x * ss))
        crop_b = int(round((origin_y_ss - baseline_y * ss) + y1_1x * ss))

        # Safe padded crop
        sub = img.crop((crop_l, crop_t, crop_r, crop_b))
        glyph_1x = sub.resize((gw, gh), Image.Resampling.LANCZOS)

        # Ensure xadvance is never smaller than visible glyph right edge
        if x0_1x + gw > xadvance:
            xadvance = x0_1x + gw

        glyph_records.append((ch, glyph_1x, x0_1x, y0_1x, xadvance))

    # Space character advance
    space_adv = max(3, int(round((td.textlength(" ", font=font_ss) * scale_x) / float(ss))))

    # Pack glyphs into a compact 2D atlas (max width 256px)
    pad_a = 2
    max_atlas_w = 256
    placements = []
    cur_x = pad_a
    cur_y = pad_a
    row_h = 0
    used_w = 0

    for ch, g_img, xoff, yoff, xadv in glyph_records:
        if g_img is None:
            placements.append((ch, None, 0, 0, 0, 0, xoff, yoff, xadv))
            continue
        gw, gh = g_img.size
        if cur_x + gw + pad_a > max_atlas_w and cur_x > pad_a:
            cur_x = pad_a
            cur_y += row_h + pad_a
            row_h = 0
        placements.append((ch, g_img, cur_x, cur_y, gw, gh, xoff, yoff, xadv))
        cur_x += gw + pad_a
        if cur_x > used_w:
            used_w = cur_x
        if gh > row_h:
            row_h = gh

    atlas_w = max(16, used_w)
    atlas_h = max(16, cur_y + row_h + pad_a)
    atlas = Image.new("L", (atlas_w, atlas_h), 0)

    lines = [
        f'info face="{font_name}" size={font_size} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=2,2',
        f"common lineHeight={line_h} base={baseline_y} scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0",
        f'page id=0 file="{font_name}_0.png"',
        f"chars count={len(placements) + 1}",
        f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={space_adv} page=0 chnl=15",
    ]

    for ch, g_img, ax, ay, gw, gh, xoff, yoff, xadv in placements:
        if g_img is not None:
            atlas.paste(g_img, (ax, ay))
        lines.append(
            f"char id={ord(ch)} x={ax} y={ay} width={gw} height={gh} "
            f"xoffset={xoff} yoffset={yoff} xadvance={xadv} page=0 chnl=15"
        )

    png_path = os.path.join(out_dir, f"{font_name}_0.png")
    fnt_path = os.path.join(out_dir, f"{font_name}.fnt")
    atlas.save(png_path, "PNG")
    with open(fnt_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")

    print(
        f"Generated {fnt_path} | size={font_size}px cap={cap_h_px}px lineH={line_h}px "
        f"atlas={atlas_w}x{atlas_h} chars={len(placements) + 1}"
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Generate custom condensed bold BMFonts for M3 You")
    parser.add_argument("--font", type=str, default=None, help="Explicit path to TTF/OTF font file (overrides auto-detection)")
    parser.add_argument("--font-dir", action="append", default=None, help="Additional font search directory (may be specified multiple times)")
    parser.add_argument("--scale-x", type=float, default=None, help="Override horizontal scale factor (default: 1.0 for Condensed, 0.84 for fallback)")
    parser.add_argument("--res", nargs="+", choices=["390", "416", "454"], default=["390", "416", "454"], help="Target screen resolutions to generate (default: 390 416 454)")
    args = parser.parse_args(argv)

    configure_cli_overrides(font_path=args.font, font_dirs=args.font_dir)
    ttf_path, scale_x = resolve_font_path(font_override=args.font, extra_dirs=args.font_dir)
    if args.scale_x is not None:
        scale_x = args.scale_x
    print(f"Using TTF: {ttf_path} (scale_x={scale_x:.2f})")

    if "390" in args.res:
        # 390x390 (vivoactive 6)
        res_390 = os.path.join(BASE_DIR, "resources", "fonts")
        generate_ui_bmfont(res_390, "ui_bold", font_size=22, ttf_path=ttf_path, scale_x=scale_x)
        generate_ui_bmfont(res_390, "ui_bold_sm", font_size=19, ttf_path=ttf_path, scale_x=scale_x)

    if "416" in args.res:
        # 416x416 (Forerunner 265)
        res_416 = os.path.join(BASE_DIR, "resources-round-416x416", "fonts")
        generate_ui_bmfont(res_416, "ui_bold", font_size=24, ttf_path=ttf_path, scale_x=scale_x)
        generate_ui_bmfont(res_416, "ui_bold_sm", font_size=20, ttf_path=ttf_path, scale_x=scale_x)

    if "454" in args.res:
        # 454x454 (Venu 3)
        res_454 = os.path.join(BASE_DIR, "resources-round-454x454", "fonts")
        generate_ui_bmfont(res_454, "ui_bold", font_size=25, ttf_path=ttf_path, scale_x=scale_x)
        generate_ui_bmfont(res_454, "ui_bold_sm", font_size=22, ttf_path=ttf_path, scale_x=scale_x)

    return 0


if __name__ == "__main__":
    sys.exit(main())
