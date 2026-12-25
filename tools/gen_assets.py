#!/usr/bin/env python3
"""
Generate Material UI 3 (M3 You) Garmin Watch Face assets for vivoactive6 (390x390), fr265 (416x416) & venu3 (454x454):
1. Expressive Rounded Clock digits (GoogleSansFlex-Bubble.ttf) as 100% pixel-aligned BMFonts:
   - time_digits.fnt  : Solid plump rounded M3 digits for Active mode
   - time_outline.fnt : Exact Euclidean-SDF hollow thin-stroke digits for AOD mode
   - time_mask.fnt    : Exact SDF-dilated cutout mask for crisp black layering gap
2. Seconds digits (Roboto-Bold.ttf, crisp monospaced digits for the bottom-right seconds pill):
   - sec_digits.fnt   : 17px cap-height (390x390), 18px (416x416), 20px (454x454)
3. Launcher icons (54x54 for vivoactive6, 60x60 for fr265, 70x70 for venu3)
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUBBLE_TTF = os.path.join(BASE_DIR, "tools", "fonts", "GoogleSansFlex-Bubble.ttf")
ROBOTO_TTF = os.path.join(BASE_DIR, "tools", "fonts", "Roboto-Bold.ttf")


def smoothstep_arr(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def edt_1d(f: np.ndarray) -> np.ndarray:
    """Exact 1D squared Euclidean distance transform (Felzenszwalb & Huttenlocher)."""
    n = f.shape[0]
    v = np.zeros(n, dtype=np.int32)
    z = np.zeros(n + 1, dtype=np.float64)
    k = 0
    v[0] = 0
    z[0] = -np.inf
    z[1] = np.inf
    for q in range(1, n):
        fq = float(f[q])
        while True:
            vk = int(v[k])
            s = ((fq + q * q) - (float(f[vk]) + vk * vk)) / (2.0 * (q - vk))
            if s <= z[k]:
                k -= 1
            else:
                break
        k += 1
        v[k] = q
        z[k] = s
        z[k + 1] = np.inf

    out = np.empty(n, dtype=np.float64)
    k = 0
    for q in range(n):
        while z[k + 1] < q:
            k += 1
        d = q - int(v[k])
        out[q] = d * d + float(f[int(v[k])])
    return out


def exact_edt_2d(binary_mask: np.ndarray) -> np.ndarray:
    """Exact 2D Euclidean distance to the nearest False pixel (0 where mask is False)."""
    h, w = binary_mask.shape
    inf_val = float(h * h + w * w + 1)
    f = np.where(binary_mask, inf_val, 0.0)
    # Transform along columns
    g = np.empty_like(f)
    for x in range(w):
        g[:, x] = edt_1d(f[:, x])
    # Transform along rows
    d2 = np.empty_like(f)
    for y in range(h):
        d2[y, :] = edt_1d(g[y, :])
    return np.sqrt(d2)


def generate_clock_dual_fonts(
    out_dir: str,
    target_h: int,
    aod_stroke_px: float,
    dilate_ratio: float = 0.0295,
    mask_expand_px: float = 3.2,
    scale_x: float = 0.91,
):
    """
    Generate pixel-aligned solid (time_digits.fnt), hollow AOD thin-stroke (time_outline.fnt),
    and exact SDF-dilated cutout mask (time_mask.fnt) BMFonts from Google Sans Flex Rounded Black.
    All three fonts share symmetric glyph centers so mask/glyph registration has 0.0px offset.
    """
    os.makedirs(out_dir, exist_ok=True)
    if not os.path.exists(BUBBLE_TTF):
        raise RuntimeError(f"GoogleSansFlex-Bubble.ttf not found at {BUBBLE_TTF}")

    ss = 3
    dilate_px = target_h * dilate_ratio
    probe = ImageFont.truetype(BUBBLE_TTF, 400)
    tmp = Image.new("L", (1, 1), 0)
    td = ImageDraw.Draw(tmp)
    pb = td.textbbox((0, 0), "0", font=probe)
    ratio = (pb[3] - pb[1]) / 400.0
    # Compensate base cap height because SDF dilation expands top and bottom by dilate_px each
    base_h = max(10.0, target_h - 2.0 * dilate_px)
    font_size = int(round(base_h / ratio))
    font_ss = ImageFont.truetype(BUBBLE_TTF, font_size * ss)

    chars = "0123456789"
    dilate_ss = dilate_px * ss
    mask_expand_ss = mask_expand_px * ss
    mask_margin_1x = int(math.ceil(mask_expand_px)) + 1
    mask_margin_ss = mask_margin_1x * ss
    pad_ss = int(math.ceil(dilate_ss + mask_margin_ss)) + 12 * ss

    fill_glyphs = {}
    outline_glyphs = {}
    mask_glyphs = {}
    max_h = 0
    max_w = 0

    stroke_ss = aod_stroke_px * ss
    aa_half = 0.65 * ss  # Crisp subpixel anti-aliasing transition in supersampled space

    for c in chars:
        bbox = td.textbbox((0, 0), c, font=font_ss)
        gw = bbox[2] - bbox[0]
        gh = bbox[3] - bbox[1]
        cw = gw + pad_ss * 2
        ch = gh + pad_ss * 2

        # Render base glyph cleanly at supersampled resolution
        base_img = Image.new("L", (cw, ch), 0)
        ImageDraw.Draw(base_img).text(
            (pad_ss - bbox[0], pad_ss - bbox[1]),
            c,
            fill=255,
            font=font_ss,
        )
        if abs(scale_x - 1.0) > 1e-4:
            new_cw = max(1, int(round(cw * scale_x)))
            base_img = base_img.resize((new_cw, ch), Image.Resampling.LANCZOS)
            cw = new_cw
        arr = np.asarray(base_img, dtype=np.float32)

        # Compute exact Signed Distance Field (positive inside, negative outside)
        inside = arr >= 128.0
        dist_in = exact_edt_2d(inside)
        dist_out = exact_edt_2d(~inside)
        # Shift by 0.5px so boundary sits halfway between inside/outside pixels, then apply exact rounded dilation
        sdf_base = np.where(inside, dist_in - 0.5, -(dist_out - 0.5))
        sdf = sdf_base + dilate_ss

        # Compute tight crop around dilated contour with 1*ss AA margin (1px at 1x)
        nz_mask = sdf >= -aa_half
        ys, xs = np.where(nz_mask)
        margin = 1 * ss
        y0 = max(mask_margin_ss, int(ys.min()) - margin)
        y1 = min(ch - mask_margin_ss, int(ys.max()) + margin + 1)
        x0 = max(mask_margin_ss, int(xs.min()) - margin)
        x1 = min(cw - mask_margin_ss, int(xs.max()) + margin + 1)
        sub_sdf = sdf[y0:y1, x0:x1]

        # Symmetric expanded crop for the cutout mask so center matches solid/outline to 0.00px
        sub_mask_sdf = sdf[
            y0 - mask_margin_ss : y1 + mask_margin_ss,
            x0 - mask_margin_ss : x1 + mask_margin_ss,
        ] + mask_expand_ss

        # 1. Solid active glyph (exact dilated outer contour & tightened counters)
        solid_alpha = smoothstep_arr(-aa_half, aa_half, sub_sdf)
        solid_u8 = np.clip(np.round(solid_alpha * 255.0), 0, 255).astype(np.uint8)

        # 2. Hollow AOD thin-stroke glyph (exact uniform stroke inward from dilated outer & counter edges)
        outer_edge = smoothstep_arr(-aa_half, aa_half, sub_sdf)
        inner_edge = smoothstep_arr(stroke_ss - aa_half, stroke_ss + aa_half, sub_sdf)
        hollow_alpha = outer_edge * (1.0 - inner_edge)
        hollow_u8 = np.clip(np.round(hollow_alpha * 255.0), 0, 255).astype(np.uint8)

        # 3. Cutout mask glyph (exact SDF-dilated silhouette for crisp black layering gap in Active & AOD)
        mask_alpha = smoothstep_arr(-aa_half, aa_half, sub_mask_sdf)
        mask_u8 = np.clip(np.round(mask_alpha * 255.0), 0, 255).astype(np.uint8)

        fw = max(1, int(round((x1 - x0) / float(ss))))
        fh = max(1, int(round((y1 - y0) / float(ss))))
        mw = fw + mask_margin_1x * 2
        mh = fh + mask_margin_1x * 2

        fg = Image.fromarray(solid_u8, mode="L").resize((fw, fh), Image.Resampling.LANCZOS)
        og = Image.fromarray(hollow_u8, mode="L").resize((fw, fh), Image.Resampling.LANCZOS)
        mg = Image.fromarray(mask_u8, mode="L").resize((mw, mh), Image.Resampling.LANCZOS)

        fill_glyphs[c] = fg
        outline_glyphs[c] = og
        mask_glyphs[c] = mg
        if fh > max_h:
            max_h = fh
        if fw > max_w:
            max_w = fw

    def save_atlas(glyph_map, font_name, line_h, space_w):
        pad_a = 4
        atlas_w = sum(g.size[0] + pad_a for g in glyph_map.values()) + pad_a
        atlas_h = line_h + pad_a * 2
        atlas = Image.new("L", (atlas_w, atlas_h), 0)

        lines = [
            f'info face="{font_name}" size={target_h} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=2,2',
            f"common lineHeight={line_h} base={line_h} scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0",
            f'page id=0 file="{font_name}_0.png"',
            f"chars count={len(chars) + 1}",
            f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={space_w} page=0 chnl=15",
        ]
        cur_x = pad_a
        for c in chars:
            g = glyph_map[c]
            gw, gh = g.size
            atlas.paste(g, (cur_x, pad_a))
            yoff = max(0, (line_h - gh) // 2)
            lines.append(
                f"char id={ord(c)} x={cur_x} y={pad_a} width={gw} height={gh} "
                f"xoffset=0 yoffset={yoff} xadvance={gw} page=0 chnl=15"
            )
            cur_x += gw + pad_a

        atlas.save(os.path.join(out_dir, f"{font_name}_0.png"), "PNG")
        with open(os.path.join(out_dir, f"{font_name}.fnt"), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lines) + "\n")
        print(f"Generated {os.path.join(out_dir, font_name + '.fnt')} ({atlas_w}x{atlas_h}, h={line_h})")

    save_atlas(fill_glyphs, "time_digits", max_h, max_w // 2)
    save_atlas(outline_glyphs, "time_outline", max_h, max_w // 2)
    save_atlas(mask_glyphs, "time_mask", max_h + mask_margin_1x * 2, max_w // 2)


def render_crisp_glyph(ch: str, font_size: int, font_path: str) -> tuple[Image.Image, int]:
    ss = 4
    font = ImageFont.truetype(font_path, font_size * ss)
    tmp = Image.new("L", (1, 1), 0)
    td = ImageDraw.Draw(tmp)
    bbox = td.textbbox((0, 0), ch, font=font)
    gw = bbox[2] - bbox[0]
    gh = bbox[3] - bbox[1]
    adv_ss = int(round(td.textlength(ch, font=font)))

    pad = 8 * ss
    img = Image.new("L", (gw + pad * 2, gh + pad * 2), 0)
    draw = ImageDraw.Draw(img)
    draw.text((pad - bbox[0], pad - bbox[1]), ch, fill=255, font=font)

    nz = img.getbbox()
    if nz is None:
        return Image.new("L", (1, 1), 0), max(1, adv_ss // ss)
    cropped = img.crop(nz)
    final_w = max(1, int(round(cropped.size[0] / float(ss))))
    final_h = max(1, int(round(cropped.size[1] / float(ss))))
    return cropped.resize((final_w, final_h), Image.Resampling.LANCZOS), max(final_w, int(round(adv_ss / float(ss))))


def generate_sec_font(out_dir: str, font_name: str, target_h: int):
    os.makedirs(out_dir, exist_ok=True)
    probe_font = ImageFont.truetype(ROBOTO_TTF, 400)
    tmp = Image.new("L", (1, 1), 0)
    td = ImageDraw.Draw(tmp)
    pb = td.textbbox((0, 0), "0", font=probe_font)
    cap_ratio = (pb[3] - pb[1]) / 400.0
    font_size = int(round(target_h / cap_ratio))

    chars = "0123456789"
    glyphs = {}
    advances = []
    max_h = 0
    for c in chars:
        g, adv = render_crisp_glyph(c, font_size, ROBOTO_TTF)
        glyphs[c] = g
        advances.append(adv)
        if g.size[1] > max_h:
            max_h = g.size[1]

    mono_adv = max(advances)
    pad_a = 4
    atlas_w = sum(g.size[0] + pad_a for g in glyphs.values()) + pad_a
    atlas_h = max_h + pad_a * 2

    atlas = Image.new("L", (atlas_w, atlas_h), 0)
    lines = [
        f'info face="{font_name}" size={target_h} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=2,2',
        f"common lineHeight={max_h} base={max_h} scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0",
        f'page id=0 file="{font_name}_0.png"',
        f"chars count={len(chars) + 1}",
        f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={mono_adv} page=0 chnl=15",
    ]
    cur_x = pad_a
    for c in chars:
        g = glyphs[c]
        gw, gh = g.size
        atlas.paste(g, (cur_x, pad_a))
        xoff = max(0, (mono_adv - gw) // 2)
        yoff = max(0, (max_h - gh) // 2)
        lines.append(
            f"char id={ord(c)} x={cur_x} y={pad_a} width={gw} height={gh} "
            f"xoffset={xoff} yoffset={yoff} xadvance={mono_adv} page=0 chnl=15"
        )
        cur_x += gw + pad_a

    atlas.save(os.path.join(out_dir, f"{font_name}_0.png"), "PNG")
    with open(os.path.join(out_dir, f"{font_name}.fnt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print(f"Generated {os.path.join(out_dir, font_name + '.fnt')} ({atlas_w}x{atlas_h}, digit_h={target_h})")


def generate_launcher_icon(out_path: str, size: int = 54):
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    s = 240
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    d.ellipse((8, 8, s - 8, s - 8), fill=(8, 8, 12, 255), outline=(64, 64, 78, 255), width=6)
    d.arc((24, 24, s - 24, s - 24), start=275, end=330, fill=(203, 198, 228, 255), width=10)

    f = ImageFont.truetype(BUBBLE_TTF, 68)
    d.text((38, 36), "10", fill=(199, 193, 226, 255), font=f)
    d.text((38, 102), "09", fill=(217, 209, 250, 255), font=f)

    d.ellipse((142, 54, 192, 104), fill=(198, 192, 241, 255))
    d.rounded_rectangle((144, 112, 190, 154), radius=12, fill=(217, 210, 251, 255))
    d.ellipse((158, 124, 176, 142), fill=(67, 46, 84, 255))

    d.rounded_rectangle((56, 184, 184, 212), radius=14, fill=(34, 35, 55, 255))
    d.rounded_rectangle((70, 196, 156, 204), radius=4, fill=(212, 210, 241, 255))

    icon = img.resize((size, size), Image.Resampling.LANCZOS)
    icon.save(out_path, "PNG")
    print(f"Generated {out_path} ({size}x{size})")


if __name__ == "__main__":
    # 390x390 (vivoactive 6) - Plan A1 real-watch-safe expanded slimmer M3 digits (scale_x=0.91, dilate=0.0295)
    res_390 = os.path.join(BASE_DIR, "resources", "fonts")
    generate_clock_dual_fonts(res_390, target_h=112, aod_stroke_px=2.55, dilate_ratio=0.0295, mask_expand_px=4.4, scale_x=0.91)
    generate_sec_font(res_390, "sec_digits", target_h=17)

    # 416x416 (forerunner 265) - exact 416/390 proportional scale
    res_416 = os.path.join(BASE_DIR, "resources-round-416x416", "fonts")
    generate_clock_dual_fonts(res_416, target_h=120, aod_stroke_px=2.73, dilate_ratio=0.0295, mask_expand_px=4.7, scale_x=0.91)
    generate_sec_font(res_416, "sec_digits", target_h=18)

    # 454x454 (venu 3) - exact 454/390 proportional scale
    res_454 = os.path.join(BASE_DIR, "resources-round-454x454", "fonts")
    generate_clock_dual_fonts(res_454, target_h=130, aod_stroke_px=2.96, dilate_ratio=0.0295, mask_expand_px=5.1, scale_x=0.91)
    generate_sec_font(res_454, "sec_digits", target_h=20)

    # Launcher icons (vivoactive6=54px, fr265=60px, venu3=70px)
    generate_launcher_icon(
        os.path.join(BASE_DIR, "resources", "drawables", "launcher_icon.png"),
        size=54,
    )
    generate_launcher_icon(
        os.path.join(BASE_DIR, "resources-fr265", "drawables", "launcher_icon.png"),
        size=60,
    )
    generate_launcher_icon(
        os.path.join(BASE_DIR, "resources-icon-70", "drawables", "launcher_icon.png"),
        size=70,
    )
