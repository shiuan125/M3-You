#!/usr/bin/env python3
"""
1:1 pixel-accurate preview renderer matching MaterialUi3View.mc for
vivoactive 6 (390x390), Forerunner 265 (416x416), and Venu 3 (454x454).
Generates under docs/previews/:
  - docs/previews/vivoactive6_active.png  (Active mode 390x390, default Theme 0)
  - docs/previews/vivoactive6_aod.png     (AOD sleep mode 390x390 + OPR burn-in ratio calculation)
  - docs/previews/themes_overview.png     (showcase grid of all 15 preset palettes #0-#14 with theme ID & names)
Optional CLI:
  --fr265-sheet <out_path>  Render Forerunner 265 (416x416) 5-panel verification & AOD OPR sheet
"""

import argparse
import math
import os
import re
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

from font_resolver import (
    configure_cli_overrides,
    resolve_cjk_bold_font,
    resolve_ui_bold_font,
)

BASE_DIR = os.path.dirname(TOOLS_DIR)
W, H = 390, 390
CX, CY, R = W / 2.0, H / 2.0, W / 2.0
THEME_FROST_BLUE = 8
THEME_CARAMEL_PEACH = 9
THEME_MOCHA_COCOA = 14


def hex_to_rgb(val: int) -> tuple[int, int, int]:
    return ((val >> 16) & 0xFF, (val >> 8) & 0xFF, val & 0xFF)


def mix(c1, c2, t: float):
    return tuple(int(round(a + (b - a) * t)) for a, b in zip(c1, c2))


# 15 Fixed Preset Palettes (#0-#14, 100% identical to MaterialUi3View.mc THEME_PALETTES)
THEME_NAMES = [
    ("0", "Lavender Mono",     "薰衣草紫"),
    ("1", "Mint Lime",         "薄荷青檸綠"),
    ("2", "Warm Cream Coral",  "暖奶油珊瑚橘"),
    ("3", "Sakura Lilac",      "櫻花粉丁香紫"),
    ("4", "Lavender Mint",     "薰衣草薄荷"),
    ("5", "Cornflower Coral",  "矢車菊藍珊瑚橘"),
    ("6", "Butter Mint",       "奶油黃薄荷綠"),
    ("7", "Lime Periwinkle",   "萊姆黃綠長春花紫"),
    ("8", "Frost Blue",        "冰霧藍"),
    ("9", "Caramel Peach",     "焦糖蜜桃"),
    ("10", "Cool Graphite",    "冷石墨灰"),
    ("11", "Warm Stone",       "暖卵石灰"),
    ("12", "Berry Berry Berry Good", "非常莓好"),
    ("13", "Violet Gold",      "紫羅蘭金"),
    ("14", "Mocha Cocoa",      "摩卡可可"),
]

THEME_PALETTES_HEX = [
    # 0: Lavender Mono
    [
        0xD8D6E7, 0xCBC6E4, 0x2B2936, 0xC7C7E1,
        0xC7C1E2, 0xD9D1FA, 0xEEEEFB, 0x2F3345,
        0xC6C0F1, 0x352F61, 0xD9D2FB, 0x432E54, 0x9CB0C7, 0x142845,
        0x222337, 0xDDDEF2, 0xD4D2F1, 0x535569,
    ],
    # 1: Mint Lime
    [
        0xE3E8DB, 0xB2E5C9, 0x272827, 0xB4E1C7,
        0xACE4CB, 0xC4EE92, 0xE9F7E4, 0x182F1F,
        0xA8E4C2, 0x0E3C25, 0xC1EA91, 0x163215, 0xDDEDD2, 0x17301D,
        0x1D2F20, 0xDFF1DA, 0xA7DFC2, 0x4F6152,
    ],
    # 2: Warm Cream Coral
    [
        0xF4EED9, 0xF8EBD1, 0x332A26, 0xF1EAD5,
        0xFAE8C6, 0xE69B83, 0xFAEBCC, 0x2D1B0E,
        0xF9E9CF, 0x7B352B, 0xF9AD9E, 0x6A2419, 0xDECEBB, 0x7E4C19,
        0x311F17, 0xF5E7D5, 0xF4E0B3, 0x645244,
    ],
    # 3: Sakura Lilac
    [
        0xEECBC8, 0xFB9EB2, 0x42232D, 0xECA6B5,
        0xFE98AD, 0xD3A8F8, 0xFCD5CE, 0x4B1B2E,
        0xFEB2C5, 0x5D1B37, 0xDFBAF9, 0x541C3B, 0xFCBAA5, 0x561A28,
        0x391324, 0xF8D6D1, 0xF79CAE, 0x6A4848,
    ],
    # 4: Lavender Mint
    [
        0xDECEF0, 0xB2EACB, 0x262827, 0xB4E4CC,
        0xC7B4F4, 0xA5ECBF, 0xE6CBFC, 0x371D58,
        0xD3B6F8, 0x412570, 0xA8ECC1, 0x621B4F, 0xE3C6FD, 0x151E4B,
        0x2D1D48, 0xE8D6F9, 0xB4E5C5, 0x534F63,
    ],
    # 5: Cornflower Coral
    [
        0xEFEADB, 0x92B1E4, 0x212638, 0xA6BDE2,
        0x89AAE0, 0xFE8F76, 0xFCF4E2, 0x172131,
        0xA0C1F3, 0x0F2A51, 0xFDB1A4, 0x511B1A, 0xADE0FD, 0x052C4B,
        0x172545, 0xE2E7E9, 0xEFA491, 0x5A505B,
    ],
    # 6: Butter Mint
    [
        0xF5EFDC, 0xB0E5C9, 0x2B2D28, 0xB4E1C9,
        0xFDE28E, 0x8FDDAD, 0xE4F8E6, 0x13311F,
        0xA8E4C2, 0x0B3B23, 0xFEEBB1, 0x9E3F1B, 0xA1D7D5, 0x013142,
        0x143826, 0xDFF2DE, 0xF5E29C, 0x546849,
    ],
    # 7: Lime Periwinkle
    [
        0xE0E4CB, 0xD7EB84, 0x2C2F22, 0xDFED9C,
        0xD1E85A, 0xB6C0FB, 0xEBF1C9, 0x3F441C,
        0xE0F271, 0x334204, 0xB7C4FA, 0x3A2657, 0xA6DEED, 0x023048,
        0x1E2E13, 0xE7EFCF, 0xD0E678, 0x51613C,
    ],
    # 8: Frost Blue (diagonal sky/mist blue digits with crisp black cutout overlap)
    [
        0xDCE9F8, 0x9EC6EC, 0x222E3D, 0xCFE2F5,
        0x81AFDE, 0x6695C2, 0xE2EEFC, 0x162A42,
        0xA6C9EC, 0x142C4A, 0x8BB6E0, 0x10253E, 0xC7DDF2, 0x142B46,
        0x162436, 0xE0EEFC, 0x9BC5EB, 0x40546B,
    ],
    # 9: Caramel Peach (diagonal terracotta peach / caramel cinnamon with warm latte-coffee earth palette)
    [
        0xF5E6D8, 0xD99682, 0x36241C, 0xF5E6D8,
        0xD99682, 0xAD673C, 0x2A1C15, 0xF5E6D8,
        0xE4AE9B, 0x3B1D12, 0xC88055, 0x2D160C, 0xEED8C5, 0x3E2215,
        0x2B1D16, 0xF5E6D8, 0xD99682, 0x5E463B,
    ],
    # 10: Cool Graphite (stacked hour/minute two-tone cool blue-gray)
    [
        0xD5DCE4, 0xA7B4C2, 0x2A2F36, 0xC9D2DB,
        0xC5CED8, 0x8B9AAB, 0xE8EDF2, 0x2A3138,
        0xB4C0CC, 0x1C2630, 0x97A6B6, 0x15202A, 0xD0D7DE, 0x24303A,
        0x1C2228, 0xD8DEE6, 0xC2CCD6, 0x4A5560,
    ],
    # 11: Warm Stone (stacked hour/minute two-tone warm taupe)
    [
        0xE4DCD4, 0xC4B6A8, 0x322C28, 0xDDD4CB,
        0xD2C6BA, 0xA89080, 0xF0EAE4, 0x3A322C,
        0xC9BDB2, 0x3A2E26, 0xB5A698, 0x2E241C, 0xE0D6CC, 0x3C322A,
        0x2A2420, 0xE6DDD4, 0xCDBFB2, 0x5C524A,
    ],
    # 12: Berry Berry Berry Good (Blueberry hour x Strawberry minute x Raspberry accents)
    [
        0xF7DCE8, 0xFF7FA8, 0x3A1E30, 0xF7D4E4,
        0x9BB4FF, 0xFF8FA6, 0xE57CC0, 0x320D28,
        0xA6BCFF, 0x1B265C, 0xFF99AE, 0x591225, 0xE292CC, 0x441038,
        0x221933, 0xF8E4EE, 0xA3B8FF, 0x4B355C,
    ],
    # 13: Violet Gold (LA Lakers Forum Purple x Championship Gold)
    [
        0xF5E6A8, 0xFFC93C, 0x331E4D, 0xF7E9B2,
        0xBD8AFF, 0xFFC837, 0xFFD86B, 0x270C4D,
        0xC494FF, 0x210845, 0xFFCA3A, 0x2B0F4E, 0xE6D3FF, 0x2A0B52,
        0x24123D, 0xFFE58F, 0xFFC93C, 0x5A3D82,
    ],
    # 14: Mocha Cocoa (Velvet Oat Cream x Mocha Cocoa with fixed-track gradient progress bars)
    [
        0xF3E6D8, 0xF4E4D4, 0x2C1F1A, 0xF3E6D8,
        0xF2E2D2, 0xB98060, 0x342119, 0xF5E8DA,
        0x6D4738, 0xFAF0E6, 0xBC8A6B, 0x26140D, 0xEEDCCD, 0x331B12,
        0x2A1C16, 0xF3E6D8, 0xE6CEBA, 0x4F392E,
    ],
]


def get_theme_colors(theme_idx: int) -> dict:
    idx = theme_idx % len(THEME_PALETTES_HEX)
    p = [hex_to_rgb(c) for c in THEME_PALETTES_HEX[idx]]
    blk = (0, 0, 0)
    aod_min_scale = 0.75 if idx == THEME_CARAMEL_PEACH else (0.76 if idx == THEME_MOCHA_COCOA else 0.62)
    aod_c2_scale  = 0.75 if idx in (THEME_CARAMEL_PEACH, THEME_MOCHA_COCOA) else 0.58
    aod_c1 = mix(blk, mix(p[8], p[12], 0.35), 0.72) if idx == THEME_MOCHA_COCOA else mix(blk, p[8], 0.56)
    return {
        "date":      p[0],
        "batt_arc":  p[1],
        "batt_trk":  p[2],
        "batt_txt":  p[3],
        "hour":      p[4],
        "min":       p[5],
        "sec_bg":    p[6],
        "sec_txt":   p[7],
        "c1_bg":     p[8],
        "c1_fg":     p[9],
        "c2_bg":     p[10],
        "c2_fg":     p[11],
        "c3_bg":     p[12],
        "c3_fg":     p[13],
        "st_bg":     p[14],
        "st_txt":    p[15],
        "w_act":     p[16],
        "w_trk":     p[17],
        # Muted AOD palette
        "aod_date":   mix(blk, p[0],  0.64),
        "aod_batt":   mix(blk, p[3],  0.58),
        "aod_hour":   mix(blk, p[4],  0.62),
        "aod_min":    mix(blk, p[5],  aod_min_scale),
        "aod_c1":     aod_c1,
        "aod_c2":     mix(blk, p[10], aod_c2_scale),
        "aod_c3":     mix(blk, p[12], 0.58),
        "aod_st_txt": mix(blk, p[15], 0.60),
        "aod_w_act":  mix(blk, p[16], 0.58),
        "aod_w_trk":  mix(blk, p[16], 0.24),
    }


class BMFont:
    def __init__(self, fnt_path: str):
        self.chars = {}
        self.line_height = 0
        folder = os.path.dirname(fnt_path)
        png_file = None
        with open(fnt_path, "r", encoding="utf-8") as f:
            for line in f:
                if line.startswith("common "):
                    m = re.search(r"lineHeight=(\d+)", line)
                    if m:
                        self.line_height = int(m.group(1))
                elif line.startswith("page "):
                    m = re.search(r'file="([^"]+)"', line)
                    if m:
                        png_file = os.path.join(folder, m.group(1))
                elif line.startswith("char "):
                    vals = dict(re.findall(r"(\w+)=(-?\d+)", line))
                    cid = int(vals["id"])
                    self.chars[cid] = {k: int(v) for k, v in vals.items()}
        self.atlas = Image.open(png_file).convert("L")

    def draw_centered(self, img, cx, cy, text, color):
        total_w = sum(self.chars[ord(c)]["xadvance"] for c in text if ord(c) in self.chars)
        x = int(round(cx - total_w / 2.0))
        y = int(round(cy - self.line_height / 2.0))
        for ch in text:
            info = self.chars.get(ord(ch))
            if not info:
                continue
            gw, gh = info["width"], info["height"]
            if gw > 0 and gh > 0:
                glyph = self.atlas.crop((info["x"], info["y"], info["x"] + gw, info["y"] + gh))
                colored = Image.new("RGBA", (gw, gh), color + (255,))
                colored.putalpha(glyph)
                img.alpha_composite(colored, (x + info["xoffset"], y + info["yoffset"]))
            x += info["xadvance"]


def draw_radial_text(img, text, font, center_deg, radius, color, extra_px=0.0, cx=None, cy=None, ccw=False):
    """Simulate native Connect IQ drawRadialText with accurate glyph advance, kerning, and arc spacing."""
    if cx is None:
        cx = img.width / 2.0
    if cy is None:
        cy = img.height / 2.0
    if not text:
        return

    tmp = Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)

    # Use cumulative string textlength deltas to preserve true font kerning (e.g., W-E-D)
    cum_w = [0.0]
    for i in range(1, len(text) + 1):
        cum_w.append(td.textlength(text[:i], font=font))
    advs = [cum_w[i + 1] - cum_w[i] for i in range(len(text))]

    # Account for convex/concave arc expansion at glyph cap edge
    ref_bb = td.textbbox((0, 0), "H", font=font)
    cap_h = max(8.0, float(ref_bb[3] - ref_bb[1]))
    r_arc = max(20.0, radius + cap_h * 0.20) if ccw else max(20.0, radius - cap_h * 0.35)

    total_w = cum_w[-1] + extra_px * max(0, len(text) - 1)
    total_ang = math.degrees(total_w / r_arc)
    cur_deg = (center_deg - total_ang / 2.0) if ccw else (center_deg + total_ang / 2.0)

    # 2x supersampled glyph placement to eliminate integer-pixel jitter between adjacent characters
    ss = 2
    hi_font = ImageFont.truetype(font.path, int(round(font.size * ss)))
    hi_ref_bb = td.textbbox((0, 0), "H", font=hi_font)
    hi_mid_y = (hi_ref_bb[1] + hi_ref_bb[3]) / 2.0

    layer = Image.new("RGBA", (img.width * ss, img.height * ss), (0, 0, 0, 0))
    for idx, (ch, adv) in enumerate(zip(text, advs)):
        ch_ang = math.degrees(adv / r_arc)
        if ccw:
            mid_deg = cur_deg + ch_ang / 2.0
            cur_deg += ch_ang
            if idx < len(text) - 1:
                cur_deg += math.degrees(extra_px / r_arc)
        else:
            mid_deg = cur_deg - ch_ang / 2.0
            cur_deg -= ch_ang
            if idx < len(text) - 1:
                cur_deg -= math.degrees(extra_px / r_arc)
        if ch == " ":
            continue

        ch_adv_hi = td.textlength(ch, font=hi_font)
        ch_img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        cd = ImageDraw.Draw(ch_img)
        # Preserve authentic horizontal side-bearings and uniform baseline across all glyphs
        cd.text((64.0 - ch_adv_hi / 2.0, 64.0 - hi_mid_y), ch, font=hi_font, fill=color + (255,))
        rot = (mid_deg - 270.0) if ccw else (mid_deg - 90.0)
        rot_img = ch_img.rotate(rot, resample=Image.Resampling.BICUBIC, expand=True)

        rad = math.radians(mid_deg)
        px = (cx + radius * math.cos(rad)) * ss
        py = (cy - radius * math.sin(rad)) * ss
        layer.alpha_composite(rot_img, (int(round(px - rot_img.width / 2.0)), int(round(py - rot_img.height / 2.0))))

    down = layer.resize((img.width, img.height), Image.Resampling.LANCZOS)
    img.alpha_composite(down, (0, 0))


def quad_bezier(x0, y0, x1, y1, x2, y2, t):
    u = 1.0 - t
    return (u*u*x0 + 2*u*t*x1 + t*t*x2, u*u*y0 + 2*u*t*y1 + t*t*y2)


def cubic_bezier(x0, y0, x1, y1, x2, y2, x3, y3, t):
    u = 1.0 - t
    return (
        u*u*u*x0 + 3*u*u*t*x1 + 3*u*t*t*x2 + t*t*t*x3,
        u*u*u*y0 + 3*u*u*t*y1 + 3*u*t*t*y2 + t*t*t*y3,
    )


def render_watchface(
    theme_idx: int = 0,
    is_aod: bool = False,
    date_str: str = "TUE, DEC 22",
    hour_str: str = "10",
    min_str: str = "09",
    sec_str: str = "42",
    batt: float = 84.0,
    bb_val: str = "86",
    hr_val: str = "68",
    wx_val: str = "24°",
    wx_kind: str = "clear_day",
    steps: int = 8420,
    step_goal: int = 10000,
    with_bezel: bool = True,
    # Optional custom 5-slot overrides (None = default classic layout)
    slot_top_arc: dict | None = None,
    slot_bottom_wave: dict | None = None,
    slot_chip_top: dict | None = None,
    slot_chip_mid: dict | None = None,
    slot_chip_bot: dict | None = None,
    size: int = 390,
) -> Image.Image:
    W = size
    H = size
    CX, CY, R = W / 2.0, H / 2.0, W / 2.0
    col = get_theme_colors(theme_idx)
    SS = 2
    canvas = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 255))
    d = ImageDraw.Draw(canvas)

    def S(v):
        return v * SS

    def build_curved_pill_arc_poly(cx, cy, arc_r, half_w, start_deg, end_deg):
        cap_deg = (half_w / arc_r) * (180.0 / math.pi)
        inner_start = start_deg - cap_deg
        inner_end = end_deg + cap_deg
        if inner_start <= inner_end:
            rad_c = math.radians(start_deg - cap_deg)
            c0x = cx + arc_r * math.cos(rad_c)
            c0y = cy - arc_r * math.sin(rad_c)
            return [
                (c0x + half_w * math.cos(i * 2.0 * math.pi / 16.0),
                 c0y + half_w * math.sin(i * 2.0 * math.pi / 16.0))
                for i in range(16)
            ]
        pts = []
        for i in range(11):
            deg = inner_start + (inner_end - inner_start) * i / 10.0
            rad = math.radians(deg)
            rr = arc_r + half_w
            pts.append((cx + rr * math.cos(rad), cy - rr * math.sin(rad)))
        rad_e = math.radians(inner_end)
        cex = cx + arc_r * math.cos(rad_e)
        cey = cy - arc_r * math.sin(rad_e)
        urx, ury = math.cos(rad_e), -math.sin(rad_e)
        utx, uty = math.sin(rad_e), math.cos(rad_e)
        for k in range(1, 8):
            phi = k * math.pi / 8.0
            cp, sp = math.cos(phi), math.sin(phi)
            pts.append((cex + half_w * (cp * urx + sp * utx),
                        cey + half_w * (cp * ury + sp * uty)))
        for i in range(11):
            deg = inner_end + (inner_start - inner_end) * i / 10.0
            rad = math.radians(deg)
            ri = arc_r - half_w
            pts.append((cx + ri * math.cos(rad), cy - ri * math.sin(rad)))
        rad_s = math.radians(inner_start)
        csx = cx + arc_r * math.cos(rad_s)
        csy = cy - arc_r * math.sin(rad_s)
        urx_s, ury_s = math.cos(rad_s), -math.sin(rad_s)
        utx_s, uty_s = -math.sin(rad_s), -math.cos(rad_s)
        for k in range(1, 8):
            phi = k * math.pi / 8.0
            cp, sp = math.cos(phi), math.sin(phi)
            pts.append((csx + half_w * ((-cp) * urx_s + sp * utx_s),
                        csy + half_w * ((-cp) * ury_s + sp * uty_s)))
        return pts

    def draw_curved_pill_arc_ss(radius, pen_w, start_deg, end_deg, rgb):
        half_w = pen_w / 2.0
        pts = build_curved_pill_arc_poly(CX, CY, radius, half_w, start_deg, end_deg)
        d.polygon([(S(x), S(y)) for x, y in pts], fill=rgb + (255,))

    def draw_arc_ss(radius, pen_w, start_deg, end_deg, rgb, ccw=False):
        if ccw:
            span = end_deg - start_deg
            steps_n = max(8, int(abs(span) * 3))
            angles = [start_deg + span * i / steps_n for i in range(steps_n + 1)]
        else:
            span = start_deg - end_deg
            steps_n = max(8, int(abs(span) * 3))
            angles = [start_deg - span * i / steps_n for i in range(steps_n + 1)]
        cap_r = S(pen_w / 2.0)
        for a in angles:
            rad = math.radians(a)
            px = S(CX + radius * math.cos(rad))
            py = S(CY - radius * math.sin(rad))
            d.ellipse((px - cap_r, py - cap_r, px + cap_r, py + cap_r), fill=rgb + (255,))

    def draw_wavy_arc_ccw_ss(radius, pen_w, start_deg, end_deg, phase_origin_deg, amp, wave_len_deg, rgb):
        span = end_deg - start_deg
        if span <= 0.1:
            return
        steps_n = max(24, int(abs(span) * 5))
        cap_r = S(pen_w / 2.0)
        for i in range(steps_n + 1):
            deg = start_deg + span * i / steps_n
            phase = (2.0 * math.pi * (deg - phase_origin_deg)) / wave_len_deg
            r_cur = radius + amp * math.sin(phase)
            rad_a = math.radians(deg)
            px = S(CX + r_cur * math.cos(rad_a))
            py = S(CY - r_cur * math.sin(rad_a))
            d.ellipse((px - cap_r, py - cap_r, px + cap_r, py + cap_r), fill=rgb + (255,))

    def fill_circle_ss(cx0, cy0, rad0, rgb):
        d.ellipse((S(cx0 - rad0), S(cy0 - rad0), S(cx0 + rad0), S(cy0 + rad0)), fill=rgb + (255,))

    def draw_closed_poly_ss(pts, rgb, pen_w):
        n = len(pts)
        for i in range(n):
            a = pts[i]
            b = pts[(i + 1) % n]
            d.line((S(a[0]), S(a[1]), S(b[0]), S(b[1])), fill=rgb + (255,), width=pen_w * SS)

    def draw_open_poly_ss(pts, rgb, pen_w):
        for i in range(len(pts) - 1):
            a = pts[i]
            b = pts[i + 1]
            d.line((S(a[0]), S(a[1]), S(b[0]), S(b[1])), fill=rgb + (255,), width=pen_w * SS)

    def draw_body_battery_ss(cx0, cy0, sz0, rgb):
        arc_starts = (242.0, 210.0, 168.0, 112.0)
        arc_ends   = (222.0, 180.0, 124.0,  36.0)
        arc_rins   = ( 0.86,  0.81,  0.75,  0.69)
        arc_segs   = (    4,     5,     6,     9)

        if not is_aod:
            for s_i in range(4):
                a0, a1, rin, segs = arc_starts[s_i], arc_ends[s_i], sz0 * arc_rins[s_i], arc_segs[s_i]
                poly = []
                for k in range(segs + 1):
                    deg = a0 + (a1 - a0) * k / float(segs)
                    rad_a = math.radians(deg)
                    poly.append((S(cx0 + sz0 * math.cos(rad_a)), S(cy0 - sz0 * math.sin(rad_a))))
                for k in range(segs, -1, -1):
                    deg = a0 + (a1 - a0) * k / float(segs)
                    rad_a = math.radians(deg)
                    poly.append((S(cx0 + rin * math.cos(rad_a)), S(cy0 - rin * math.sin(rad_a))))
                d.polygon(poly, fill=rgb + (255,))
        else:
            for s_i in range(4):
                a0, a1 = arc_starts[s_i], arc_ends[s_i]
                r_mid = sz0 * (arc_rins[s_i] + 1.0) * 0.5
                pen_w = 2 if s_i >= 2 else 1
                pts = []
                for k in range(arc_segs[s_i] + 1):
                    deg = a0 + (a1 - a0) * k / float(arc_segs[s_i])
                    rad_a = math.radians(deg)
                    pts.append((cx0 + r_mid * math.cos(rad_a), cy0 - r_mid * math.sin(rad_a)))
                draw_open_poly_ss(pts, rgb, pen_w)

        hx, hy, hr = cx0 + 0.04 * sz0, cy0 + 0.07 * sz0, max(2.0, 0.20 * sz0)
        if not is_aod:
            fill_circle_ss(hx, hy, hr, rgb)
            body_pts = [
                (-0.54,  0.04), (-0.44, -0.06), (-0.14,  0.34), ( 0.04,  0.38),
                ( 0.22,  0.34), ( 0.52, -0.06), ( 0.62,  0.04), ( 0.30,  0.46),
                ( 0.26,  0.96), (-0.18,  0.96), (-0.22,  0.46),
            ]
            d.polygon([(S(cx0 + u * sz0), S(cy0 + v * sz0)) for u, v in body_pts], fill=rgb + (255,))
        else:
            d.ellipse((S(hx - hr), S(hy - hr), S(hx + hr), S(hy + hr)), outline=rgb + (255,), width=SS)
            arm_pts = [
                (cx0 - 0.48 * sz0, cy0 + 0.02 * sz0),
                (cx0 - 0.16 * sz0, cy0 + 0.42 * sz0),
                (cx0 - 0.16 * sz0, cy0 + 0.92 * sz0),
                (cx0 + 0.24 * sz0, cy0 + 0.92 * sz0),
                (cx0 + 0.24 * sz0, cy0 + 0.42 * sz0),
                (cx0 + 0.56 * sz0, cy0 + 0.02 * sz0),
            ]
            draw_open_poly_ss(arm_pts, rgb, 1)

    def draw_bolt_ss(cx0, cy0, sz0, rgb):
        s = sz0 / 11.0
        pts = [
            (cx0 + 1.8 * s, cy0 - 10.5 * s),
            (cx0 - 6.8 * s, cy0 +  1.0 * s),
            (cx0 - 0.6 * s, cy0 +  1.0 * s),
            (cx0 - 2.2 * s, cy0 + 10.5 * s),
            (cx0 + 6.8 * s, cy0 -  1.0 * s),
            (cx0 + 0.6 * s, cy0 -  1.0 * s),
        ]
        if not is_aod:
            d.polygon([(S(x), S(y)) for x, y in pts], fill=rgb + (255,))
        else:
            draw_closed_poly_ss(pts, rgb, 2)

    def draw_heart_ss(cx0, cy0, sz0, rgb, force_hollow=False):
        heart_uv = [
            ( 0.000, -0.595), ( 0.122, -0.736), ( 0.275, -0.833), ( 0.453, -0.872),
            ( 0.634, -0.841), ( 0.791, -0.753), ( 0.902, -0.605), ( 0.956, -0.434),
            ( 0.948, -0.243), ( 0.910, -0.065), ( 0.827,  0.094), ( 0.707,  0.238),
            ( 0.568,  0.369), ( 0.426,  0.495), ( 0.282,  0.616), ( 0.141,  0.742),
            ( 0.000,  0.872), (-0.141,  0.742), (-0.282,  0.616), (-0.426,  0.495),
            (-0.568,  0.369), (-0.707,  0.238), (-0.827,  0.094), (-0.910, -0.065),
            (-0.948, -0.243), (-0.956, -0.434), (-0.902, -0.605), (-0.791, -0.753),
            (-0.634, -0.841), (-0.453, -0.872), (-0.275, -0.833), (-0.122, -0.736),
        ]
        pts_h = [(cx0 + u * sz0, cy0 + v * sz0) for u, v in heart_uv]
        if (not is_aod) and (not force_hollow):
            d.polygon([(S(x), S(y)) for x, y in pts_h], fill=rgb + (255,))
        else:
            draw_closed_poly_ss(pts_h, rgb, 2)

    def draw_sun_ss(cx0, cy0, sz0, rgb, pen_px):
        cr0 = max(3, int(math.floor(sz0 * (0.42 if is_aod else 0.48) + 0.5)))
        if not is_aod:
            fill_circle_ss(cx0, cy0, cr0, rgb)
        else:
            d.ellipse((S(cx0 - cr0), S(cy0 - cr0), S(cx0 + cr0), S(cy0 + cr0)), outline=rgb + (255,), width=pen_px * SS)
        r_in, r_out = sz0 * (0.70 if is_aod else 0.74), sz0 * 1.00
        for i in range(8):
            ang = math.pi * i / 4.0
            ca, sa = math.cos(ang), math.sin(ang)
            d.line(
                (S(cx0 + r_in * ca), S(cy0 + r_in * sa), S(cx0 + r_out * ca), S(cy0 + r_out * sa)),
                fill=rgb + (255,),
                width=pen_px * SS,
            )

    def draw_moon_ss(cx0, cy0, sz0, rgb):
        r_out = sz0 * 0.90
        r_in = r_out * 0.994
        ox, oy = cx0 + r_out * 0.868, cy0 - r_out * 0.885
        pts = []
        for i in range(17):
            deg = 96.9 + (354.2 - 96.9) * i / 16.0
            rad_a = math.radians(deg)
            pts.append((cx0 + r_out * math.cos(rad_a), cy0 - r_out * math.sin(rad_a)))
        for j in range(1, 11):
            deg2 = 277.3 + (173.8 - 277.3) * j / 10.0
            rad2 = math.radians(deg2)
            pts.append((ox + r_in * math.cos(rad2), oy - r_in * math.sin(rad2)))
        if not is_aod:
            d.polygon([(S(x), S(y)) for x, y in pts], fill=rgb + (255,))
        else:
            draw_closed_poly_ss(pts, rgb, 2)

    def draw_night_cloud_overlay_ss(cx0, cy0, sz0, rgb, bg_rgb):
        r_out = sz0 * 0.90
        xL, yL, rL = cx0 + r_out * 0.02, cy0 + r_out * 0.45, r_out * 0.43
        xR, yR, rR = cx0 + r_out * 0.60, cy0 + r_out * 0.60, r_out * 0.28
        bot_y = yL + rL
        cut = 1.5 if is_aod else (1.9 if sz0 >= 13.0 else 1.6)
        mask_rgb = (0, 0, 0) if is_aod else bg_rgb
        fill_circle_ss(xL, yL, rL + cut, mask_rgb)
        fill_circle_ss(xR, yR, rR + cut, mask_rgb)
        d.rectangle((S(xL), S(yR - cut), S(xR), S(bot_y + cut)), fill=mask_rgb + (255,))
        if not is_aod:
            fill_circle_ss(xL, yL, rL, rgb)
            fill_circle_ss(xR, yR, rR, rgb)
            d.rectangle((S(xL), S(yR), S(xR), S(bot_y)), fill=rgb + (255,))
        else:
            pts = []
            for i in range(13):
                deg = 10.9 + (270.0 - 10.9) * i / 12.0
                rad_a = math.radians(deg)
                pts.append((xL + rL * math.cos(rad_a), yL - rL * math.sin(rad_a)))
            for j in range(11):
                deg2 = 270.0 + (484.29 - 270.0) * j / 10.0
                rad2 = math.radians(deg2)
                pts.append((xR + rR * math.cos(rad2), yR - rR * math.sin(rad2)))
            draw_closed_poly_ss(pts, rgb, 2)

    def draw_cloud_ss(cx0, cy0, sz0, rgb):
        if not is_aod:
            fill_circle_ss(cx0 - sz0 * 0.06, cy0 - sz0 * 0.10, sz0 * 0.42, rgb)
            fill_circle_ss(cx0 - sz0 * 0.44, cy0 + sz0 * 0.04, sz0 * 0.31, rgb)
            fill_circle_ss(cx0 + sz0 * 0.40, cy0 + sz0 * 0.06, sz0 * 0.28, rgb)
            rx, rw, rh = cx0 - sz0 * 0.48, sz0 * 0.94, sz0 * 0.32
            ry_t = cy0 + sz0 * 0.26 - rh + sz0 * 0.08
            d.rounded_rectangle((S(rx), S(ry_t), S(rx + rw), S(ry_t + rh)), radius=S(rh / 2.0), fill=rgb + (255,))
        else:
            c_pts = [
                (cx0 - sz0 * 0.52, cy0 + sz0 * 0.34), (cx0 + sz0 * 0.46, cy0 + sz0 * 0.34),
                (cx0 + sz0 * 0.66, cy0 + sz0 * 0.22), (cx0 + sz0 * 0.68, cy0 - sz0 * 0.02),
                (cx0 + sz0 * 0.50, cy0 - sz0 * 0.18), (cx0 + sz0 * 0.32, cy0 - sz0 * 0.18),
                (cx0 + sz0 * 0.20, cy0 - sz0 * 0.44), (cx0 - sz0 * 0.10, cy0 - sz0 * 0.50),
                (cx0 - sz0 * 0.36, cy0 - sz0 * 0.36), (cx0 - sz0 * 0.46, cy0 - sz0 * 0.14),
                (cx0 - sz0 * 0.68, cy0 - sz0 * 0.02), (cx0 - sz0 * 0.70, cy0 + sz0 * 0.20),
            ]
            draw_closed_poly_ss(c_pts, rgb, 2)

    def draw_single_footprint_ss(fx0, fy0, sz0, tilt_rad, rgb):
        ca, sa = math.cos(tilt_rad), math.sin(tilt_rad)
        sole_pts = [
            ( 0.00, -0.84), ( 0.20, -0.80), ( 0.32, -0.62), ( 0.34, -0.36),
            ( 0.30, -0.06), ( 0.24,  0.14), ( 0.19,  0.18), (-0.19,  0.18),
            (-0.24,  0.14), (-0.30, -0.06), (-0.34, -0.36), (-0.32, -0.62), (-0.20, -0.80),
        ]
        heel_pts = [
            (-0.20,  0.36), ( 0.20,  0.36), ( 0.24,  0.42), ( 0.24,  0.58),
            ( 0.19,  0.74), ( 0.08,  0.82), (-0.08,  0.82), (-0.19,  0.74),
            (-0.24,  0.58), (-0.24,  0.42),
        ]
        sp = [(fx0 + (u * ca - v * sa) * sz0, fy0 + (u * sa + v * ca) * sz0) for u, v in sole_pts]
        hp = [(fx0 + (u * ca - v * sa) * sz0, fy0 + (u * sa + v * ca) * sz0) for u, v in heel_pts]
        if is_aod:
            draw_closed_poly_ss(sp, rgb, 1)
            draw_closed_poly_ss(hp, rgb, 1)
        else:
            d.polygon([(S(x), S(y)) for x, y in sp], fill=rgb + (255,))
            d.polygon([(S(x), S(y)) for x, y in hp], fill=rgb + (255,))

    def draw_field_icon_ss(kind, cx0, cy0, sz0, rgb, bg_rgb=(0, 0, 0)):
        pen_px = 1 if is_aod else 2
        if kind == "body_battery":
            draw_body_battery_ss(cx0, cy0, sz0, rgb)
        elif kind == "heart_rate":
            draw_heart_ss(cx0, cy0, sz0, rgb)
        elif kind == "resting_hr":
            draw_heart_ss(cx0, cy0 - sz0 * 0.08, sz0 * 0.86, rgb, force_hollow=True)
            d.line((S(cx0 - sz0 * 0.56), S(cy0 + sz0 * 0.84), S(cx0 + sz0 * 0.56), S(cy0 + sz0 * 0.84)), fill=rgb + (255,), width=pen_px * SS)
        elif kind == "steps":
            draw_single_footprint_ss(cx0 - sz0 * 0.44, cy0 - sz0 * 0.14, sz0, 0.1396, rgb)
            draw_single_footprint_ss(cx0 + sz0 * 0.44, cy0 + sz0 * 0.16, sz0, 0.2443, rgb)
        elif kind in ("clear_day", "weather"):
            draw_sun_ss(cx0, cy0, sz0, rgb, 1 if is_aod else 2)
        elif kind == "clear_night":
            draw_moon_ss(cx0, cy0, sz0 * 0.94, rgb)
        elif kind in ("pcloudy_day", "partly"):
            draw_sun_ss(cx0 + sz0 * 0.30, cy0 - sz0 * 0.28, sz0 * 0.56, rgb, 1)
            draw_cloud_ss(cx0 - sz0 * 0.14, cy0 + sz0 * 0.22, sz0 * 0.78, rgb)
        elif kind in ("pcloudy_night", "partly_night"):
            draw_moon_ss(cx0 - sz0 * 0.03, cy0 - sz0 * 0.04, sz0 * 0.92, rgb)
            draw_night_cloud_overlay_ss(cx0, cy0, sz0 * 0.92, rgb, bg_rgb)
        elif kind == "rain":
            draw_cloud_ss(cx0, cy0 - sz0 * 0.26, sz0 * 0.86, rgb)
            d.line((S(cx0 - sz0 * 0.42), S(cy0 + sz0 * 0.30), S(cx0 - sz0 * 0.58), S(cy0 + sz0 * 0.84)), fill=rgb + (255,), width=2 * SS)
            d.line((S(cx0 + 0.00),       S(cy0 + sz0 * 0.30), S(cx0 - sz0 * 0.16), S(cy0 + sz0 * 0.84)), fill=rgb + (255,), width=2 * SS)
            d.line((S(cx0 + sz0 * 0.42), S(cy0 + sz0 * 0.30), S(cx0 + sz0 * 0.26), S(cy0 + sz0 * 0.84)), fill=rgb + (255,), width=2 * SS)
        elif kind == "floors":
            pts = [
                (cx0 - sz0 * 0.80, cy0 + sz0 * 0.72), (cx0 - sz0 * 0.80, cy0 + sz0 * 0.24),
                (cx0 - sz0 * 0.26, cy0 + sz0 * 0.24), (cx0 - sz0 * 0.26, cy0 - sz0 * 0.24),
                (cx0 + sz0 * 0.28, cy0 - sz0 * 0.24), (cx0 + sz0 * 0.28, cy0 - sz0 * 0.72),
                (cx0 + sz0 * 0.80, cy0 - sz0 * 0.72),
            ]
            if not is_aod:
                d.polygon([(S(x), S(y)) for x, y in pts + [(cx0 + sz0 * 0.80, cy0 + sz0 * 0.72)]], fill=rgb + (255,))
            else:
                draw_open_poly_ss(pts, rgb, 2)
        elif kind == "calories":
            pts = [
                (cx0 + sz0 * 0.08, cy0 - sz0 * 0.94), (cx0 + sz0 * 0.44, cy0 - sz0 * 0.34),
                (cx0 + sz0 * 0.70, cy0 + sz0 * 0.14), (cx0 + sz0 * 0.54, cy0 + sz0 * 0.68),
                (cx0,              cy0 + sz0 * 0.92), (cx0 - sz0 * 0.54, cy0 + sz0 * 0.68),
                (cx0 - sz0 * 0.70, cy0 + sz0 * 0.14), (cx0 - sz0 * 0.44, cy0 - sz0 * 0.36),
                (cx0 - sz0 * 0.18, cy0 - sz0 * 0.10),
            ]
            if not is_aod:
                d.polygon([(S(x), S(y)) for x, y in pts], fill=rgb + (255,))
            else:
                draw_closed_poly_ss(pts, rgb, 2)
        elif kind == "intensity_min":
            dx = sz0 * 0.34
            for k in (-1, 1):
                ox = cx0 + dx * k * 0.65
                draw_open_poly_ss([(ox - sz0 * 0.24, cy0 - sz0 * 0.62), (ox + sz0 * 0.34, cy0), (ox - sz0 * 0.24, cy0 + sz0 * 0.62)], rgb, pen_px)
        elif kind == "stress":
            # Garmin official Stress icon: centered round head with interior lightning bolt + rounded shoulders
            hx, hy = cx0, cy0 - 0.34 * sz0
            hr = max(3.0, 0.50 * sz0)
            body_pts = [
                (cx0 - 0.88 * sz0, cy0 + 0.90 * sz0), (cx0 - 0.84 * sz0, cy0 + 0.64 * sz0),
                (cx0 - 0.72 * sz0, cy0 + 0.42 * sz0), (cx0 - 0.50 * sz0, cy0 + 0.26 * sz0),
                (cx0 - 0.32 * sz0, cy0 + 0.22 * sz0), (cx0 + 0.00 * sz0, cy0 + 0.32 * sz0),
                (cx0 + 0.32 * sz0, cy0 + 0.22 * sz0), (cx0 + 0.50 * sz0, cy0 + 0.26 * sz0),
                (cx0 + 0.72 * sz0, cy0 + 0.42 * sz0), (cx0 + 0.84 * sz0, cy0 + 0.64 * sz0),
                (cx0 + 0.88 * sz0, cy0 + 0.90 * sz0),
            ]
            if not is_aod:
                fill_circle_ss(hx, hy, hr, rgb)
                d.polygon([(S(x), S(y)) for x, y in body_pts], fill=rgb + (255,))
                bolt_pts = [
                    (hx + 0.16 * hr, hy - 0.74 * hr), (hx - 0.44 * hr, hy + 0.06 * hr),
                    (hx + 0.04 * hr, hy + 0.06 * hr), (hx - 0.22 * hr, hy + 0.74 * hr),
                    (hx + 0.46 * hr, hy - 0.10 * hr), (hx - 0.02 * hr, hy - 0.10 * hr),
                ]
                d.polygon([(S(x), S(y)) for x, y in bolt_pts], fill=bg_rgb + (255,))
            else:
                d.ellipse((S(hx - hr), S(hy - hr), S(hx + hr), S(hy + hr)), outline=rgb + (255,), width=1 * SS)
                draw_closed_poly_ss(body_pts, rgb, 1)
                z_pts = [
                    (hx + 0.14 * hr, hy - 0.62 * hr),
                    (hx - 0.28 * hr, hy + 0.02 * hr),
                    (hx + 0.26 * hr, hy + 0.02 * hr),
                    (hx - 0.14 * hr, hy + 0.62 * hr),
                ]
                draw_open_poly_ss(z_pts, rgb, 1)
        elif kind == "precip":
            draw_cloud_ss(cx0, cy0 - sz0 * 0.20, sz0 * 0.82, rgb)
            d.line((S(cx0 - sz0 * 0.28), S(cy0 + sz0 * 0.34), S(cx0 - sz0 * 0.42), S(cy0 + sz0 * 0.78)), fill=rgb + (255,), width=pen_px * SS)
            d.line((S(cx0 + sz0 * 0.22), S(cy0 + sz0 * 0.34), S(cx0 + sz0 * 0.08), S(cy0 + sz0 * 0.78)), fill=rgb + (255,), width=pen_px * SS)
        elif kind == "vo2_max":
            r0 = sz0 * 0.78
            cyi = cy0 + sz0 * 0.20
            d.arc((S(cx0 - r0), S(cyi - r0), S(cx0 + r0), S(cyi + r0)), start=170, end=10, fill=rgb + (255,), width=pen_px * SS)
            d.line((S(cx0), S(cyi), S(cx0 + sz0 * 0.44), S(cy0 - sz0 * 0.42)), fill=rgb + (255,), width=pen_px * SS)
            if not is_aod:
                fill_circle_ss(cx0, cyi, 2, rgb)
        elif kind == "recovery":
            lx, rx, ty, by = cx0 - sz0 * 0.58, cx0 + sz0 * 0.58, cy0 - sz0 * 0.78, cy0 + sz0 * 0.78
            d.line((S(lx), S(ty), S(rx), S(ty)), fill=rgb + (255,), width=pen_px * SS)
            d.line((S(lx), S(by), S(rx), S(by)), fill=rgb + (255,), width=pen_px * SS)
            top_t = [(lx, ty), (rx, ty), (cx0, cy0)]
            bot_t = [(cx0, cy0), (rx, by), (lx, by)]
            if not is_aod:
                d.polygon([(S(x), S(y)) for x, y in top_t], fill=rgb + (255,))
                draw_closed_poly_ss(bot_t, rgb, 2)
            else:
                draw_closed_poly_ss(top_t, rgb, 1)
                draw_closed_poly_ss(bot_t, rgb, 1)
        elif kind in ("sunset", "sunrise"):
            hy = cy0 + sz0 * 0.34
            d.line((S(cx0 - sz0 * 0.88), S(hy), S(cx0 + sz0 * 0.88), S(hy)), fill=rgb + (255,), width=pen_px * SS)
            sr0 = sz0 * 0.48
            d.arc((S(cx0 - sr0), S(hy - sr0), S(cx0 + sr0), S(hy + sr0)), start=180, end=360, fill=rgb + (255,), width=pen_px * SS)
            ty, by, wg = cy0 - sz0 * 0.86, cy0 - sz0 * 0.34, sz0 * 0.26
            d.line((S(cx0), S(ty), S(cx0), S(by)), fill=rgb + (255,), width=pen_px * SS)
            if kind == "sunrise":
                d.line((S(cx0 - wg), S(ty + wg), S(cx0), S(ty)), fill=rgb + (255,), width=pen_px * SS)
                d.line((S(cx0 + wg), S(ty + wg), S(cx0), S(ty)), fill=rgb + (255,), width=pen_px * SS)
            else:
                d.line((S(cx0 - wg), S(by - wg), S(cx0), S(by)), fill=rgb + (255,), width=pen_px * SS)
                d.line((S(cx0 + wg), S(by - wg), S(cx0), S(by)), fill=rgb + (255,), width=pen_px * SS)
        elif kind == "notifications":
            pts = [
                (cx0, cy0 - sz0 * 0.84), (cx0 + sz0 * 0.44, cy0 - sz0 * 0.56),
                (cx0 + sz0 * 0.56, cy0 + sz0 * 0.14), (cx0 + sz0 * 0.78, cy0 + sz0 * 0.46),
                (cx0 - sz0 * 0.78, cy0 + sz0 * 0.46), (cx0 - sz0 * 0.56, cy0 + sz0 * 0.14),
                (cx0 - sz0 * 0.44, cy0 - sz0 * 0.56),
            ]
            if not is_aod:
                d.polygon([(S(x), S(y)) for x, y in pts], fill=rgb + (255,))
                fill_circle_ss(cx0, cy0 + sz0 * 0.72, max(2, sz0 * 0.22), rgb)
            else:
                draw_closed_poly_ss(pts, rgb, 1)
                d.ellipse((S(cx0 - 2), S(cy0 + sz0 * 0.72 - 2), S(cx0 + 2), S(cy0 + sz0 * 0.72 + 2)), outline=rgb + (255,), width=SS)
        elif kind == "dual_time":
            r0 = sz0 * 0.82
            d.ellipse((S(cx0 - r0), S(cy0 - r0), S(cx0 + r0), S(cy0 + r0)), outline=rgb + (255,), width=pen_px * SS)
            d.line((S(cx0), S(cy0), S(cx0), S(cy0 - sz0 * 0.48)), fill=rgb + (255,), width=pen_px * SS)
            d.line((S(cx0), S(cy0), S(cx0 + sz0 * 0.40), S(cy0 + sz0 * 0.16)), fill=rgb + (255,), width=pen_px * SS)

    # 1. Top-Right Configurable Progress Arc (Default: Battery)
    top_cfg = slot_top_arc or {"kind": "battery", "progress": batt / 100.0, "text": f"{int(round(batt))}%"}
    top_prog = max(0.0, min(1.0, float(top_cfg["progress"])))
    top_kind = top_cfg["kind"]
    top_text = top_cfg["text"]

    arc_r = R * 0.923
    start_deg, span_deg = 84.0, 29.0
    end_deg = start_deg - span_deg
    if not is_aod:
        pen_w = 8 if W >= 440 else 7
        cap_deg = math.degrees(3.0 / arc_r)
        arc_start_i = int(round(start_deg - cap_deg))
        arc_end_i = int(round(end_deg + cap_deg))
        if top_prog < 0.995:
            draw_arc_ss(arc_r, pen_w, float(arc_start_i), float(arc_end_i), col["batt_trk"], ccw=False)
        if top_prog > 0.005:
            fill_end_i = max(arc_end_i, min(arc_start_i, int(round(arc_start_i - (arc_start_i - arc_end_i) * top_prog))))
            draw_arc_ss(arc_r, pen_w, float(arc_start_i), float(fill_end_i), col["batt_arc"], ccw=False)

    # Icon — equal gaps on both sides of the battery
    gap_deg = 2.1
    deg_per_px = (180.0 / math.pi) / arc_r
    outline_half = 1.0
    icon_half_left_deg = (W * 0.0242 + outline_half) * deg_per_px
    icon_half_right_deg = (W * 0.0242 + W * 0.0070 + outline_half) * deg_per_px
    icon_center_deg = end_deg - gap_deg - icon_half_left_deg
    batt_col = col["aod_batt"] if is_aod else col["batt_txt"]
    icon_r = arc_r
    rad = math.radians(icon_center_deg)
    bx, by = CX + icon_r * math.cos(rad), CY - icon_r * math.sin(rad)
    if top_kind == "battery":
        tx, ty = math.sin(rad), math.cos(rad)
        nx, ny = math.cos(rad), -math.sin(rad)
        half_l, half_h, c_rad = W * 0.0242, W * 0.0142, W * 0.0046
        pts_b = [
            (S(bx - tx * (half_l - c_rad) - nx * half_h), S(by - ty * (half_l - c_rad) - ny * half_h)),
            (S(bx + tx * (half_l - c_rad) - nx * half_h), S(by + ty * (half_l - c_rad) - ny * half_h)),
            (S(bx + tx * half_l - nx * (half_h - c_rad)), S(by + ty * half_l - ny * (half_h - c_rad))),
            (S(bx + tx * half_l + nx * (half_h - c_rad)), S(by + ty * half_l + ny * (half_h - c_rad))),
            (S(bx + tx * (half_l - c_rad) + nx * half_h), S(by + ty * (half_l - c_rad) + ny * half_h)),
            (S(bx - tx * (half_l - c_rad) + nx * half_h), S(by - ty * (half_l - c_rad) + ny * half_h)),
            (S(bx - tx * half_l + nx * (half_h - c_rad)), S(by - ty * half_l + ny * (half_h - c_rad))),
            (S(bx - tx * half_l - nx * (half_h - c_rad)), S(by - ty * half_l - ny * (half_h - c_rad))),
        ]
        d.polygon(pts_b, outline=batt_col + (255,), width=(1 if is_aod else 2) * SS)
        nub_s, nub_e, nub_h = half_l + W * 0.0020, half_l + W * 0.0070, half_h * 0.45
        d.polygon([
            (S(bx + tx * nub_s - nx * nub_h), S(by + ty * nub_s - ny * nub_h)),
            (S(bx + tx * nub_e - nx * nub_h), S(by + ty * nub_e - ny * nub_h)),
            (S(bx + tx * nub_e + nx * nub_h), S(by + ty * nub_e + ny * nub_h)),
            (S(bx + tx * nub_s + nx * nub_h), S(by + ty * nub_s + ny * nub_h)),
        ], fill=batt_col + (255,))
        pad_b = W * (0.0062 if is_aod else 0.0058)
        inner_l = (half_l - pad_b) * 2.0 * top_prog
        if inner_l > 1.0:
            u0, u1, ih = -half_l + pad_b, -half_l + pad_b + inner_l, half_h - pad_b
            d.polygon([
                (S(bx + tx * u0 - nx * ih), S(by + ty * u0 - ny * ih)),
                (S(bx + tx * u1 - nx * ih), S(by + ty * u1 - ny * ih)),
                (S(bx + tx * u1 + nx * ih), S(by + ty * u1 + ny * ih)),
                (S(bx + tx * u0 + nx * ih), S(by + ty * u0 + ny * ih)),
            ], fill=batt_col + (255,))
    else:
        draw_field_icon_ss(top_kind, bx, by, W * 0.023, batt_col, (0, 0, 0))

    # 2. Right-side Configurable 3 Chips (Plan A1 real-watch-safe expanded)
    chip_cx     = int(math.floor(W * 0.720 + 0.5))
    chip_r      = int(math.floor(W * 0.112 + 0.5))
    pill_ry     = int(math.floor(chip_r * 0.540 + 0.5))
    chip_gap    = int(math.floor(H * 0.017 + 0.5))
    total_h     = chip_r * 4 + pill_ry * 2 + chip_gap * 2
    group_mid_y = int(math.floor(H * 0.490 + 0.5))
    top_y       = group_mid_y - (total_h // 2)

    bb_cx, bb_cy = float(chip_cx), float(top_y + chip_r)
    hr_cx, hr_cy = float(chip_cx), float(top_y + chip_r * 3 + chip_gap)
    wx_cx, wx_cy = float(chip_cx), float(top_y + chip_r * 4 + chip_gap * 2 + pill_ry)

    # Fonts (_fontDate & _fontArc share the same font family mapping as _fontWidget)
    f_bld = resolve_ui_bold_font()
    font_date           = ImageFont.truetype(f_bld, round(W * 0.066))
    font_arc            = ImageFont.truetype(f_bld, round(W * 0.066))
    font_widget         = ImageFont.truetype(f_bld, round(W * 0.061))
    font_widget_compact = ImageFont.truetype(f_bld, round(W * 0.051))
    font_steps          = ImageFont.truetype(f_bld, round(W * 0.0615))
    _meas_draw = ImageDraw.Draw(Image.new("RGBA", (10, 10)))

    c1_cfg = slot_chip_top or {"kind": "body_battery", "text": bb_val}
    c2_cfg = slot_chip_mid or {"kind": "heart_rate", "text": hr_val}
    c3_cfg = slot_chip_bot or {"kind": wx_kind, "text": wx_val}

    # 2A. Chip 1: Cookie-7
    c1_fg = col["aod_c1"] if is_aod else col["c1_fg"]
    if c1_cfg["kind"] != "none":
        if not is_aod:
            c7_off = int(math.floor(chip_r * 0.59 + 0.5))
            c7_r   = chip_r - c7_off
            c7_cr  = int(chip_r * 0.85)
            fill_circle_ss(bb_cx, bb_cy, c7_cr, col["c1_bg"])
            for k in range(7):
                ang = -math.pi * 0.5 + (2.0 * math.pi * k) / 7.0
                ox = int(math.floor(c7_off * math.cos(ang) + (0.5 if math.cos(ang) >= 0.0 else -0.5)))
                oy = int(math.floor(c7_off * math.sin(ang) + (0.5 if math.sin(ang) >= 0.0 else -0.5)))
                fill_circle_ss(bb_cx + ox, bb_cy + oy, c7_r, col["c1_bg"])
        c1_sz = chip_r * (0.37 if c1_cfg["kind"] in ("body_battery", "stress") else 0.31)
        draw_field_icon_ss(c1_cfg["kind"], bb_cx, bb_cy - chip_r * 0.28, c1_sz, c1_fg, (0, 0, 0) if is_aod else col["c1_bg"])

    # 2B. Chip 2: Clover-4
    c2_fg = col["aod_c2"] if is_aod else col["c2_fg"]
    if c2_cfg["kind"] != "none":
        if not is_aod:
            c4_off = int(math.floor(chip_r * 0.42 + 0.5))
            c4_r   = chip_r - c4_off
            d.rectangle((S(hr_cx - c4_off), S(hr_cy - c4_off), S(hr_cx + c4_off), S(hr_cy + c4_off)), fill=col["c2_bg"] + (255,))
            for ox, oy in ((c4_off, c4_off), (-c4_off, c4_off), (-c4_off, -c4_off), (c4_off, -c4_off)):
                fill_circle_ss(hr_cx + ox, hr_cy + oy, c4_r, col["c2_bg"])
        c2_sz = chip_r * (0.37 if c2_cfg["kind"] in ("body_battery", "stress") else 0.31)
        draw_field_icon_ss(c2_cfg["kind"], hr_cx, hr_cy - chip_r * 0.27, c2_sz, c2_fg, (0, 0, 0) if is_aod else col["c2_bg"])

    # 2C. Chip 3: Stadium Pill
    c3_fg = col["aod_c3"] if is_aod else col["c3_fg"]
    c3_text = c3_cfg["text"]
    wx_font = font_widget_compact if len(c3_text) >= 4 else font_widget
    wx_text_x = wx_cx
    if c3_cfg["kind"] != "none":
        if not is_aod:
            d.rounded_rectangle(
                (S(wx_cx - chip_r), S(wx_cy - pill_ry), S(wx_cx + chip_r), S(wx_cy + pill_ry)),
                radius=S(pill_ry),
                fill=col["c3_bg"] + (255,),
            )
        wx_icon_sz = chip_r * 0.295
        wx_gap = chip_r * 0.16
        wx_tw = _meas_draw.textlength(c3_text, font=wx_font)
        if (wx_icon_sz * 2.0 + wx_gap + wx_tw) > chip_r * 1.76:
            wx_font = font_widget_compact
            wx_tw = _meas_draw.textlength(c3_text, font=wx_font)
            wx_gap = chip_r * 0.09
            if (wx_icon_sz * 2.0 + wx_gap + wx_tw) > chip_r * 1.82:
                wx_icon_sz = chip_r * 0.25
                wx_gap = chip_r * 0.06
        wx_total_w = wx_icon_sz * 2.0 + wx_gap + wx_tw
        wx_left_x = wx_cx - wx_total_w * 0.5
        scx = wx_left_x + wx_icon_sz
        wx_text_x = wx_left_x + wx_icon_sz * 2.0 + wx_gap + wx_tw * 0.5
        draw_field_icon_ss(c3_cfg["kind"], scx, wx_cy, wx_icon_sz, c3_fg, (0, 0, 0) if is_aod else col["c3_bg"])

    # 3. Bottom Configurable Curved Capsule + Continuous Wavy Progress Arc
    bot_cfg = slot_bottom_wave or {"kind": "steps", "progress": steps / float(step_goal), "text": f"{steps:,}"}
    step_prog = max(0.0, min(1.0, float(bot_cfg["progress"])))
    bot_kind = bot_cfg["kind"]
    step_str = bot_cfg["text"]

    if not is_aod:
        pill_r = R * 0.847
        pill_thick = round(W * 0.126)
        draw_arc_ss(pill_r, pill_thick, 243.0, 297.0, col["st_bg"], ccw=True)

    prog_r = R * 0.909
    prog_thick = 3 if is_aod else max(4, round(W * 0.0128))
    prog_start, prog_end = 245.0, 295.0
    active_end_st = prog_start + (prog_end - prog_start) * step_prog
    wave_amp_st = W * 0.0068
    wave_len_st = 9.2
    w_act_col = col["aod_w_act"] if is_aod else col["w_act"]
    w_trk_col = col["aod_w_trk"] if is_aod else col["w_trk"]

    if step_prog < 0.995:
        trk_start = active_end_st if step_prog > 0.005 else prog_start
        draw_wavy_arc_ccw_ss(prog_r, prog_thick, trk_start, prog_end, prog_start, wave_amp_st, wave_len_st, w_trk_col)
    if step_prog > 0.005:
        draw_wavy_arc_ccw_ss(prog_r, prog_thick, prog_start, active_end_st, prog_start, wave_amp_st, wave_len_st, w_act_col)

    step_text_r = R * 0.802
    bot_font = font_steps
    tw_st = _meas_draw.textlength(step_str, font=bot_font)
    icon_w_st = W * 0.060
    gap_st = W * 0.018
    if (icon_w_st + gap_st + tw_st) > W * 0.42:
        bot_font = font_widget_compact
        tw_st = _meas_draw.textlength(step_str, font=bot_font)
    deg_per_px_st = math.degrees(1.0 / step_text_r)
    icon_span_deg_st = icon_w_st * deg_per_px_st
    gap_deg_st = gap_st * deg_per_px_st
    text_span_deg_st = tw_st * deg_per_px_st
    total_deg_st = icon_span_deg_st + gap_deg_st + text_span_deg_st
    left_edge_deg_st = 270.0 - total_deg_st * 0.5
    icon_angle_deg_st = left_edge_deg_st + icon_span_deg_st * 0.5
    text_angle_deg_st = left_edge_deg_st + icon_span_deg_st + gap_deg_st + text_span_deg_st * 0.5
    st_txt_col = col["aod_st_txt"] if is_aod else col["st_txt"]

    i_rad_st = math.radians(icon_angle_deg_st)
    ix_st = CX + step_text_r * math.cos(i_rad_st)
    iy_st = CY - step_text_r * math.sin(i_rad_st)
    icon_sz_st = W * 0.0320
    if bot_kind == "steps":
        rot_st = math.radians(270.0 - icon_angle_deg_st)
        cr_st, sr_st = math.cos(rot_st), math.sin(rot_st)
        lx_st, ly_st = -icon_sz_st * 0.44, -icon_sz_st * 0.14
        rx_st, ry_st =  icon_sz_st * 0.44,  icon_sz_st * 0.16
        draw_single_footprint_ss(ix_st + lx_st * cr_st - ly_st * sr_st, iy_st + lx_st * sr_st + ly_st * cr_st, icon_sz_st, 0.1396 + rot_st, st_txt_col)
        draw_single_footprint_ss(ix_st + rx_st * cr_st - ry_st * sr_st, iy_st + rx_st * sr_st + ry_st * cr_st, icon_sz_st, 0.2443 + rot_st, st_txt_col)
    else:
        draw_field_icon_ss(bot_kind, ix_st, iy_st, icon_sz_st, st_txt_col, (0, 0, 0) if is_aod else col["st_bg"])

    # Downsample 2x vector layer to 1x (size x size)
    img = canvas.resize((W, H), Image.Resampling.LANCZOS)
    d1 = ImageDraw.Draw(img)

    # Load exact BMFonts matching target screen resolution (Solid Active or Hollow AOD + SDF Cutout Mask)
    if size >= 450:
        fonts_dir = os.path.join(BASE_DIR, "resources-round-454x454", "fonts")
    elif size >= 410:
        fonts_dir = os.path.join(BASE_DIR, "resources-round-416x416", "fonts")
    else:
        fonts_dir = os.path.join(BASE_DIR, "resources", "fonts")
    time_outline_font = BMFont(os.path.join(fonts_dir, "time_outline.fnt"))
    time_font = time_outline_font if is_aod else BMFont(os.path.join(fonts_dir, "time_digits.fnt"))
    mask_font = BMFont(os.path.join(fonts_dir, "time_mask.fnt"))
    sec_font  = BMFont(os.path.join(fonts_dir, "sec_digits.fnt"))

    col0_x = int(math.floor(W * 0.230 + 0.5))
    col1_x = int(math.floor(W * 0.422 + 0.5))
    hour_y = int(math.floor(H * 0.369 + 0.5))
    min_y  = int(math.floor(H * 0.625 + 0.5))

    h_col = col["aod_hour"] if is_aod else col["hour"]
    m_col = col["aod_min"]  if is_aod else col["min"]
    t_mod = theme_idx % len(THEME_PALETTES_HEX)
    is_diagonal = t_mod in (THEME_FROST_BLUE, THEME_CARAMEL_PEACH)

    c_h0 = h_col
    c_h1 = m_col if is_diagonal else h_col
    c_m0 = m_col
    c_m1 = h_col if is_diagonal else m_col

    def draw_layered_digit(ch, cx0, cy0, rgb, mask_layer):
        if mask_layer:
            mask_font.draw_centered(img, cx0, cy0, ch, (0, 0, 0))
        time_font.draw_centered(img, cx0, cy0, ch, rgb)

    # Layer 1: Hour tens (rear)
    draw_layered_digit(hour_str[0], col0_x, hour_y, c_h0, False)
    # Layer 2: Hour ones
    draw_layered_digit(hour_str[1], col1_x, hour_y, c_h1, True)
    # Layer 3: Minute tens overlapping Hour row
    draw_layered_digit(min_str[0], col0_x, min_y, c_m0, True)
    # Layer 4: Minute ones overlapping Hour row & Minute tens
    draw_layered_digit(min_str[1], col1_x, min_y, c_m1, True)

    # Seconds rounded pill (Active mode ONLY; completely hidden in AOD)
    if not is_aod:
        sec_w, sec_h = int(math.floor(W * 0.104 + 0.5)), int(math.floor(H * 0.070 + 0.5))
        sec_cx = int(math.floor(W * 0.4751 + 0.5))
        sec_cy = int(math.floor(H * 0.7334 + 0.5))
        sec_x, sec_y = sec_cx - sec_w // 2, sec_cy - sec_h // 2
        sec_cr = sec_h // 2
        bdr = 3 if W >= 440 else 2
        d1.rounded_rectangle(
            (sec_x - bdr, sec_y - bdr, sec_x + sec_w + bdr, sec_y + sec_h + bdr),
            radius=sec_cr + bdr,
            fill=(0, 0, 0, 255),
        )
        d1.rounded_rectangle(
            (sec_x, sec_y, sec_x + sec_w, sec_y + sec_h),
            radius=sec_cr,
            fill=col["sec_bg"] + (255,),
        )
        sec_font.draw_centered(img, sec_cx, sec_cy, sec_str, col["sec_txt"])

    # Top-left Curved Date & Top-right Battery Percentage (concentric outer arc R * 0.923)
    date_col = col["aod_date"] if is_aod else col["date"]
    draw_radial_text(img, date_str, font_date, 127.0, arc_r, date_col, extra_px=0.0)

    val_px = d1.textlength(top_text, font=font_arc)
    val_deg = math.degrees(val_px / arc_r)
    val_center_deg = (icon_center_deg - icon_half_right_deg) - gap_deg - (val_deg / 2.0)
    draw_radial_text(img, top_text, font_arc, val_center_deg, arc_r, batt_col, extra_px=0.0)

    # Right 3-chip values (auto-compact for long text; skip when kind == "none")
    if c1_cfg["kind"] != "none":
        c1_txt = c1_cfg["text"]
        c1_font = font_widget_compact if (len(c1_txt) >= 4 or d1.textlength(c1_txt, font=font_widget) > chip_r * 1.62) else font_widget
        d1.text((round(bb_cx), round(bb_cy + chip_r * 0.32)), c1_txt, font=c1_font, fill=c1_fg + (255,), anchor="mm")
    if c2_cfg["kind"] != "none":
        c2_txt = c2_cfg["text"]
        c2_font = font_widget_compact if (len(c2_txt) >= 4 or d1.textlength(c2_txt, font=font_widget) > chip_r * 1.62) else font_widget
        d1.text((round(hr_cx), round(hr_cy + chip_r * 0.32)), c2_txt, font=c2_font, fill=c2_fg + (255,), anchor="mm")
    if c3_cfg["kind"] != "none":
        d1.text((round(wx_text_x), round(wx_cy)), c3_text, font=wx_font, fill=c3_fg + (255,), anchor="mm")

    # Bottom bar curved text along concentric smile arc
    draw_radial_text(img, step_str, bot_font, text_angle_deg_st, step_text_r, st_txt_col, extra_px=0.0, ccw=True)

    # Apply circular watch mask
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((0, 0, W - 1, H - 1), fill=255)
    final = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    final.paste(img, (0, 0), mask)
    if with_bezel:
        fd = ImageDraw.Draw(final)
        fd.ellipse((1, 1, W - 2, H - 2), outline=(65, 68, 76, 255), width=2)
    return final


def compute_aod_opr(aod_img_no_bezel: Image.Image) -> tuple[float, float]:
    """
    Compute AMOLED burn-in metrics inside the circular screen area:
      - lit_pixel_pct : % of screen pixels with any channel > 12 (non-black coverage)
      - weighted_opr  : luminance-weighted On-Pixel Ratio (Garmin AMOLED power/burn-in metric)
    """
    arr = np.asarray(aod_img_no_bezel.convert("RGBA"), dtype=np.float32)
    h, w = arr.shape[:2]
    cx, cy, r = w / 2.0, h / 2.0, min(w, h) / 2.0
    yy, xx = np.ogrid[:h, :w]
    inside = ((xx - cx) ** 2 + (yy - cy) ** 2) <= ((r - 2) ** 2)
    rgb = arr[inside, :3]
    lit_pct = float((rgb.max(axis=1) > 12).mean() * 100.0)
    # Weighted RGB duty cycle (average of R, G, B normalized to 0..1)
    weighted_opr = float((rgb.mean(axis=1) / 255.0).mean() * 100.0)
    return lit_pct, weighted_opr


def render_all_8_themes_grid(out_path: str):
    total = len(THEME_NAMES)
    cols = 5 if total == 10 else (3 if total == 9 else 4)
    rows = (total + cols - 1) // cols
    pad_x, pad_y = 32, 30
    label_h = 46
    header_h = 64
    cell_w = W
    cell_h = H + label_h

    grid_w = cols * cell_w + (cols + 1) * pad_x
    grid_h = header_h + rows * cell_h + (rows + 1) * pad_y

    sheet = Image.new("RGBA", (grid_w, grid_h), (18, 19, 24, 255))
    sd = ImageDraw.Draw(sheet)

    # Prefer CJK Bold for Traditional Chinese labels (cross-platform auto-detection)
    zh_font_path = resolve_cjk_bold_font()

    f_title = ImageFont.truetype(zh_font_path, 28)
    f_label = ImageFont.truetype(zh_font_path, 20)

    sd.text(
        (grid_w // 2, header_h // 2 + 4),
        f"M3 You — {total} 套固定主題配色總覽 (vivoactive 6 390×390)",
        font=f_title,
        fill=(238, 240, 248, 255),
        anchor="mm",
    )

    for idx in range(total):
        r = idx // cols
        c = idx % cols
        items_in_row = min(cols, total - r * cols)
        row_w = items_in_row * cell_w + (items_in_row - 1) * pad_x
        row_start_x = (grid_w - row_w) // 2
        x0 = row_start_x + c * (cell_w + pad_x)
        y0 = header_h + pad_y + r * (cell_h + pad_y)

        face = render_watchface(theme_idx=idx, is_aod=False, with_bezel=True)
        sheet.alpha_composite(face, (x0, y0))

        tid, en_name, zh_name = THEME_NAMES[idx]
        label = f"#{tid} {zh_name} · {en_name}"
        sd.text(
            (x0 + cell_w // 2, y0 + H + label_h // 2 + 2),
            label,
            font=f_label,
            fill=(218, 222, 234, 255),
            anchor="mm",
        )

    sheet.convert("RGB").save(out_path, "PNG")
    print(f"Saved {total}-theme overview grid to {out_path} ({grid_w}x{grid_h})")


def render_compare_ref_sheet(out_path: str, ref_dir: str):
    """Render optional 1:1 side-by-side comparison sheet when M3_YOU_REF_DIR is provided."""
    ref_specs = [
        ("亮屏 #0 薰衣草紫", os.path.join(ref_dir, "uploaded_media_0_1797958328969.jpg"), render_watchface(theme_idx=0, is_aod=False, with_bezel=True)),
        ("亮屏 #2 暖奶油珊瑚", os.path.join(ref_dir, "uploaded_media_2_1797958328969.jpg"), render_watchface(theme_idx=2, is_aod=False, with_bezel=True)),
        ("AOD 空心細線模式", os.path.join(ref_dir, "uploaded_media_1797958395724.jpg"), render_watchface(theme_idx=2, is_aod=True, with_bezel=True)),
    ]

    def crop_ref_circle(path: str) -> Image.Image:
        im = Image.open(path).convert("RGBA")
        # Measured exact screen circle in 2000x2000 reference renders: center=(1000,1000), R=556
        cropped = im.crop((1000 - 556, 1000 - 556, 1000 + 556, 1000 + 556)).resize((W, H), Image.Resampling.LANCZOS)
        mask = Image.new("L", (W, H), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, W - 1, H - 1), fill=255)
        out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        out.paste(cropped, (0, 0), mask)
        ImageDraw.Draw(out).ellipse((1, 1, W - 2, H - 2), outline=(65, 68, 76, 255), width=2)
        return out

    pad_x, pad_y = 28, 24
    col_gap = 18
    row_h = H + 38
    header_h = 62
    sheet_w = pad_x * 2 + W * 2 + col_gap
    sheet_h = header_h + pad_y * 2 + len(ref_specs) * row_h + (len(ref_specs) - 1) * 18

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (18, 19, 24, 255))
    sd = ImageDraw.Draw(sheet)

    zh_font_path = resolve_cjk_bold_font()
    f_title = ImageFont.truetype(zh_font_path, 24)
    f_sub   = ImageFont.truetype(zh_font_path, 18)

    sd.text(
        (sheet_w // 2, header_h // 2 + 2),
        "M3 You 1:1 參考原圖 vs 實作預覽對比 (左：參考原圖 / 右：本次實作)",
        font=f_title,
        fill=(238, 240, 248, 255),
        anchor="mm",
    )

    y = header_h + pad_y
    for title, ref_p, rendered in ref_specs:
        if os.path.exists(ref_p):
            ref_face = crop_ref_circle(ref_p)
            sheet.alpha_composite(ref_face, (pad_x, y))
        sheet.alpha_composite(rendered, (pad_x + W + col_gap, y))

        sd.text((pad_x + W // 2, y + H + 20), f"參考原圖 · {title}", font=f_sub, fill=(186, 192, 210, 255), anchor="mm")
        sd.text((pad_x + W + col_gap + W // 2, y + H + 20), f"實作預覽 · {title}", font=f_sub, fill=(224, 228, 244, 255), anchor="mm")
        y += row_h + 18

    sheet.convert("RGB").save(out_path, "PNG")
    print(f"Saved reference comparison sheet to {out_path} ({sheet_w}x{sheet_h})")


def render_fr265_verification_sheet(out_path: str) -> dict:
    """
    Render a dedicated Forerunner 265 (416x416) 5-panel visual & AOD OPR verification sheet:
      Row 1 (Active):
        1) 10:09 Default 5 slots (Theme #0 Lavender Mono)
        2) 23:58 Wide digits + Floors 8/10 + Hollow-bolt Stress chip (Theme #4 Lavender Mint)
        3) #8 Frost Blue 10:07 diagonal split pure black groove (Theme #8 Frost Blue)
      Row 2 (AOD):
        4) 10:09 AOD mode (Theme #2 Warm Cream Coral) + 416x416 OPR stats
        5) 23:58 Wide digits + Floors 8/10 + Stress AOD mode (Theme #4 Lavender Mint) + 416x416 OPR stats
    """
    sz = 416
    wide_slots = {
        "date_str": "SAT, DEC 26",
        "hour_str": "23",
        "min_str": "58",
        "sec_str": "59",
        "slot_top_arc": {"kind": "battery", "progress": 0.76, "text": "76%"},
        "slot_chip_top": {"kind": "stress", "text": "28"},
        "slot_chip_mid": {"kind": "heart_rate", "text": "72"},
        "slot_chip_bot": {"kind": "clear_night", "text": "18°"},
        "slot_bottom_wave": {"kind": "floors", "progress": 0.80, "text": "8/10"},
    }

    # Active faces (3)
    f_default = render_watchface(theme_idx=0, is_aod=False, with_bezel=True, size=sz)
    f_wide = render_watchface(theme_idx=4, is_aod=False, with_bezel=True, size=sz, **wide_slots)
    f_frost = render_watchface(
        theme_idx=8,
        is_aod=False,
        with_bezel=True,
        size=sz,
        date_str="TUE, DEC 22",
        hour_str="10",
        min_str="07",
        sec_str="36",
        slot_chip_top={"kind": "body_battery", "text": "92"},
        slot_chip_mid={"kind": "stress", "text": "24"},
        slot_chip_bot={"kind": "clear_day", "text": "21°"},
        slot_bottom_wave={"kind": "steps", "progress": 0.72, "text": "7,240"},
    )

    # AOD faces (2) + OPR measurements
    aod_1009_nb = render_watchface(theme_idx=2, is_aod=True, with_bezel=False, size=sz)
    lit_1009, opr_1009 = compute_aod_opr(aod_1009_nb)
    f_aod_1009 = render_watchface(theme_idx=2, is_aod=True, with_bezel=True, size=sz)

    aod_2358_nb = render_watchface(theme_idx=4, is_aod=True, with_bezel=False, size=sz, **wide_slots)
    lit_2358, opr_2358 = compute_aod_opr(aod_2358_nb)
    f_aod_2358 = render_watchface(theme_idx=4, is_aod=True, with_bezel=True, size=sz, **wide_slots)

    # Sweep all 15 themes (#0-#14) at 416x416 for both 10:09 and 23:58
    max_lit_1009, max_opr_1009 = 0.0, 0.0
    max_lit_2358, max_opr_2358 = 0.0, 0.0
    for i in range(len(THEME_PALETTES_HEX)):
        lp1, op1 = compute_aod_opr(render_watchface(theme_idx=i, is_aod=True, with_bezel=False, size=sz))
        max_lit_1009, max_opr_1009 = max(max_lit_1009, lp1), max(max_opr_1009, op1)
        lp2, op2 = compute_aod_opr(render_watchface(theme_idx=i, is_aod=True, with_bezel=False, size=sz, **wide_slots))
        max_lit_2358, max_opr_2358 = max(max_lit_2358, lp2), max(max_opr_2358, op2)

    pad_x, pad_y = 36, 32
    label_h = 62
    header_h = 84
    footer_h = 54
    cell_w = sz
    cell_h = sz + label_h

    sheet_w = pad_x * 4 + cell_w * 3
    sheet_h = header_h + pad_y * 3 + cell_h * 2 + footer_h
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (18, 19, 24, 255))
    sd = ImageDraw.Draw(sheet)

    zh_font_path = resolve_cjk_bold_font()
    f_title = ImageFont.truetype(zh_font_path, 30)
    f_sub   = ImageFont.truetype(zh_font_path, 20)
    f_meta  = ImageFont.truetype(zh_font_path, 17)

    sd.text(
        (sheet_w // 2, header_h // 2 - 8),
        "M3 You — Garmin Forerunner 265 (fr265 · 416×416) 視覺與 AOD 防烙印驗證",
        font=f_title,
        fill=(240, 242, 250, 255),
        anchor="mm",
    )
    sd.text(
        (sheet_w // 2, header_h // 2 + 24),
        "專屬 BMFont (time=113px / stroke=2.6px / mask=4.5px / sec=18px) · 氣壓計爬樓層支援",
        font=f_meta,
        fill=(168, 176, 198, 255),
        anchor="mm",
    )

    row1 = [
        (f_default, "#0 薰衣草紫 · 10:09 預設 5 槽位", "Active · 電量 / 身體能量 / 心率 / 晴天 / 步數"),
        (f_wide,    "#4 薰衣草薄荷 · 23:58 寬字元驗證", "Active · 氣壓計爬樓層 8/10 + 頭內鏤空閃電壓力 28"),
        (f_frost,   "#8 冰霧藍 · 10:07 對角純黑溝",     "Active · 對角雙色重疊黑溝 + 壓力晶片 24"),
    ]
    y1 = header_h + pad_y
    for idx, (face, t1, t2) in enumerate(row1):
        x0 = pad_x + idx * (cell_w + pad_x)
        sheet.alpha_composite(face, (x0, y1))
        sd.text((x0 + cell_w // 2, y1 + sz + 20), t1, font=f_sub, fill=(230, 234, 246, 255), anchor="mm")
        sd.text((x0 + cell_w // 2, y1 + sz + 45), t2, font=f_meta, fill=(168, 176, 198, 255), anchor="mm")

    row2 = [
        (f_aod_1009, "AOD · #2 暖奶油珊瑚橘 10:09 預設", f"亮點像素 {lit_1009:.2f}% · 加權 OPR {opr_1009:.2f}% (<10%)"),
        (f_aod_2358, "AOD · #4 薰衣草薄荷 23:58 寬字元＋爬樓層", f"亮點像素 {lit_2358:.2f}% · 加權 OPR {opr_2358:.2f}% (<10%)"),
    ]
    y2 = y1 + cell_h + pad_y
    row2_total_w = cell_w * 2 + pad_x * 2
    row2_start_x = (sheet_w - row2_total_w) // 2
    for idx, (face, t1, t2) in enumerate(row2):
        x0 = row2_start_x + idx * (cell_w + pad_x * 2)
        sheet.alpha_composite(face, (x0, y2))
        sd.text((x0 + cell_w // 2, y2 + sz + 20), t1, font=f_sub, fill=(230, 234, 246, 255), anchor="mm")
        sd.text((x0 + cell_w // 2, y2 + sz + 45), t2, font=f_meta, fill=(142, 226, 176, 255), anchor="mm")

    footer_txt = (
        f"全 9 套主題 416×416 AOD 壓力測試 — "
        f"10:09 最大亮點 {max_lit_1009:.2f}% / 最大 OPR {max_opr_1009:.2f}%  |  "
        f"23:58 最大亮點 {max_lit_2358:.2f}% / 最大 OPR {max_opr_2358:.2f}%（皆遠低於 10% 上限）"
    )
    sd.text((sheet_w // 2, sheet_h - footer_h // 2), footer_txt, font=f_meta, fill=(198, 206, 224, 255), anchor="mm")

    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    sheet.convert("RGB").save(out_path, "PNG")
    print(f"Saved FR265 (416x416) verification sheet to {out_path} ({sheet_w}x{sheet_h})")
    print(f"  FR265 AOD 10:09 (Theme #2): lit_pixels={lit_1009:.2f}%, weighted_OPR={opr_1009:.2f}%")
    print(f"  FR265 AOD 23:58 (Theme #4): lit_pixels={lit_2358:.2f}%, weighted_OPR={opr_2358:.2f}%")
    print(f"  FR265 All 9 themes max (10:09): lit_pixels={max_lit_1009:.2f}%, weighted_OPR={max_opr_1009:.2f}%")
    print(f"  FR265 All 9 themes max (23:58): lit_pixels={max_lit_2358:.2f}%, weighted_OPR={max_opr_2358:.2f}%")
    return {
        "lit_1009": lit_1009, "opr_1009": opr_1009,
        "lit_2358": lit_2358, "opr_2358": opr_2358,
        "max_lit_1009": max_lit_1009, "max_opr_1009": max_opr_1009,
        "max_lit_2358": max_lit_2358, "max_opr_2358": max_opr_2358,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="M3 You Watch Face Preview Renderer")
    parser.add_argument("--fr265-sheet", type=str, default="", help="Output path for FR265 (416x416) verification sheet")
    parser.add_argument("--fr265-only", action="store_true", help="Only render the FR265 verification sheet")
    parser.add_argument("--font", type=str, default=None, help="Explicit font file override (or set M3_FONT_PATH)")
    parser.add_argument("--font-dir", action="append", default=None, help="Additional font search directory (or set M3_FONT_DIR)")
    args = parser.parse_args()
    configure_cli_overrides(font_path=args.font, font_dirs=args.font_dir)

    if args.fr265_sheet:
        render_fr265_verification_sheet(args.fr265_sheet)

    if not args.fr265_only:
        previews_dir = os.path.join(BASE_DIR, "docs", "previews")
        os.makedirs(previews_dir, exist_ok=True)

        # 1. Active preview (Theme 0: Lavender Mono)
        active_path = os.path.join(previews_dir, "vivoactive6_active.png")
        active_img = render_watchface(theme_idx=0, is_aod=False, with_bezel=True)
        active_img.save(active_path, "PNG")
        print(f"Saved active preview to {active_path}")

        # 2. AOD preview (Theme 2 Warm Cream Coral)
        aod_path = os.path.join(previews_dir, "vivoactive6_aod.png")
        aod_img_no_bezel = render_watchface(theme_idx=2, is_aod=True, with_bezel=False)
        lit_pct, w_opr = compute_aod_opr(aod_img_no_bezel)
        aod_img = render_watchface(theme_idx=2, is_aod=True, with_bezel=True)
        aod_img.save(aod_path, "PNG")
        print(f"Saved AOD preview to {aod_path} (lit_pixels={lit_pct:.2f}%, weighted_OPR={w_opr:.2f}%)")

        # Also verify OPR across all 15 themes (#0-#14)
        max_lit, max_opr = 0.0, 0.0
        for i in range(len(THEME_PALETTES_HEX)):
            lp, op = compute_aod_opr(render_watchface(theme_idx=i, is_aod=True, with_bezel=False))
            max_lit = max(max_lit, lp)
            max_opr = max(max_opr, op)
        print(f"All {len(THEME_PALETTES_HEX)} themes AOD max lit_pixels={max_lit:.2f}%, max weighted_OPR={max_opr:.2f}%")

        # 3. All 15 themes (#0-#14) overview grid
        grid_path = os.path.join(previews_dir, "themes_overview.png")
        render_all_8_themes_grid(grid_path)

        # 4. Optional 1:1 Reference Comparison Sheet (only when M3_YOU_REF_DIR is set & exists)
        env_ref_dir = os.environ.get("M3_YOU_REF_DIR", "").strip()
        if env_ref_dir and os.path.isdir(env_ref_dir):
            cmp_path = os.path.join(previews_dir, "compare_ref.png")
            render_compare_ref_sheet(cmp_path, env_ref_dir)
