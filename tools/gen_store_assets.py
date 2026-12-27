#!/usr/bin/env python3
"""
Generate Garmin Connect IQ Store submission assets & 11-weather monochrome overview
100% synced with the latest MaterialUi3View.mc / FieldIcons.mc / DataFields.mc:
  - 14 fixed preset palettes (#0-#13; store screenshots showcase #0-#8 + AOD)
  - Calibrated top-left curved date, clockwise left->right filling battery arc + tilted battery icon
  - Tighter layered clock overlap (col 0.261/0.443, row 0.383/0.613, strict 1->2->3->4->sec Z-order)
  - Solid-core 8-ray Sun (Active) & hollow wireframe Sun (AOD) + all 11 day/night weather icons
  - Garmin-style Body Battery icon (raised-arm figure + 4 progressive outer energy arcs)
  - Garmin official Stress icon (centered round head with interior cutout lightning bolt + rounded shoulders)
  - 5 configurable data slots (Group A progress bars + Group B chips, incl. Venu 3 Floors) & 8 holiday eggs
  - Hollow wireframe AOD with hollow footprints for AMOLED burn-in protection

Outputs:
  - store_assets/cover_500x500.png                        (500x500 Store Cover, Theme #4 Lavender Mint)
  - store_assets/hero_1440x720.png                        (1440x720 Store Hero Banner: Themes #8, #4, #5)
  - store_assets/screenshot_01_theme0_lavender_mono.png   (454x454, Theme #0 Lavender Mono)
  - store_assets/screenshot_02_theme1_mint_lime.png       (454x454, Theme #1 Mint Lime)
  - store_assets/screenshot_03_theme2_warm_cream_coral.png(454x454, Theme #2 Warm Cream Coral)
  - store_assets/screenshot_04_theme3_sakura_lilac.png    (454x454, Theme #3 Sakura Lilac + Night Moon + Venu 3 Floors)
  - store_assets/screenshot_05_theme4_lavender_mint.png   (454x454, Theme #4 Lavender Mint)
  - store_assets/screenshot_06_theme5_cornflower_coral.png(454x454, Theme #5 Cornflower Coral + Custom Lifestyle/Stress)
  - store_assets/screenshot_07_theme6_butter_mint.png     (454x454, Theme #6 Butter Mint + Custom Health/Stress)
  - store_assets/screenshot_08_theme7_lime_periwinkle.png (454x454, Theme #7 Lime Periwinkle + Night Cloud + Calories)
  - store_assets/screenshot_09_theme8_frost_blue.png      (454x454, Theme #8 Frost Blue Diagonal Black-Groove + Stress)
  - store_assets/screenshot_10_aod_wireframe.png          (454x454, Dedicated Hollow Wireframe AOD Mode)
  - docs/previews/weather_icons_overview.png              (All 11 monochrome day/night weather icons: Active vs AOD)
"""

import glob
import math
import os
import re
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_preview as _rp

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR  = os.path.join(BASE_DIR, "store_assets")
W, H = 454, 454
CX, CY, R = W / 2.0, H / 2.0, W / 2.0

COLOR_DATE_WEEKEND  = (0xFF, 0x7B, 0x89)
THEME_FROST_BLUE    = 8

# First 9 of 14 Fixed Preset Palettes (#0-#8, used for Connect IQ Store screenshots; full 14 themes #0-#13 in MaterialUi3View.mc)
THEME_NAMES = [
    ("0", "Lavender Mono",    "薰衣草紫"),
    ("1", "Mint Lime",        "薄荷青檸綠"),
    ("2", "Warm Cream Coral", "暖奶油珊瑚橘"),
    ("3", "Sakura Lilac",     "櫻花粉丁香紫"),
    ("4", "Lavender Mint",    "薰衣草薄荷"),
    ("5", "Cornflower Coral", "矢車菊藍珊瑚橘"),
    ("6", "Butter Mint",      "奶油黃薄荷綠"),
    ("7", "Lime Periwinkle",  "萊姆黃綠長春花紫"),
    ("8", "Frost Blue",       "冰霧藍"),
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
        0xA8E4C2, 0x0B3B23, 0xFEEBB1, 0xCB663F, 0xA1D7D5, 0x013142,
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
]

WEATHER_ITEMS = [
    ("clear_day",     "晴天 (日)",       "Clear Day",           "24°"),
    ("clear_night",   "晴夜 (彎月)",     "Clear Night",         "19°"),
    ("pcloudy_day",   "多雲時晴 (日)",   "Partly Cloudy Day",   "22°"),
    ("pcloudy_night", "夜多雲 (彎月雲)", "Partly Cloudy Night", "18°"),
    ("cloudy",        "陰天 / 多雲",     "Cloudy",              "20°"),
    ("shower",        "陣雨",            "Shower",              "21°"),
    ("rain",          "雨天",            "Rain",                "19°"),
    ("tstorm",        "雷雨",            "Thunderstorm",        "23°"),
    ("snow",          "下雪",            "Snow",                "-2°"),
    ("fog",           "霧 / 霾",         "Fog / Mist",          "16°"),
    ("windy",         "強風",            "Windy",               "17°"),
]


def hex_to_rgb(val: int) -> tuple[int, int, int]:
    return ((val >> 16) & 0xFF, (val >> 8) & 0xFF, val & 0xFF)


def mix(c1, c2, t: float):
    return tuple(int(round(a + (b - a) * t)) for a, b in zip(c1, c2))


def get_theme_colors(theme_idx: int) -> dict:
    p = [hex_to_rgb(c) for c in THEME_PALETTES_HEX[theme_idx % len(THEME_PALETTES_HEX)]]
    blk = (0, 0, 0)
    return {
        "date":       p[0],
        "batt_arc":   p[1],
        "batt_trk":   p[2],
        "batt_txt":   p[3],
        "hour":       p[4],
        "min":        p[5],
        "sec_bg":     p[6],
        "sec_txt":    p[7],
        "c1_bg":      p[8],
        "c1_fg":      p[9],
        "c2_bg":      p[10],
        "c2_fg":      p[11],
        "c3_bg":      p[12],
        "c3_fg":      p[13],
        "st_bg":      p[14],
        "st_txt":     p[15],
        "w_act":      p[16],
        "w_trk":      p[17],
        # Dimmed AOD palette matching MaterialUi3View.mc
        "aod_date":   mix(blk, p[0],  0.64),
        "aod_batt":   mix(blk, p[3],  0.58),
        "aod_hour":   mix(blk, p[4],  0.62),
        "aod_min":    mix(blk, p[5],  0.62),
        "aod_c1":     mix(blk, p[8],  0.56),
        "aod_c2":     mix(blk, p[10], 0.58),
        "aod_c3":     mix(blk, p[12], 0.58),
        "aod_st_txt": mix(blk, p[15], 0.60),
        "aod_w_act":  mix(blk, p[16], 0.58),
        "aod_w_trk":  mix(blk, p[16], 0.24),
    }


def quad_bezier(x0, y0, x1, y1, x2, y2, t):
    u = 1.0 - t
    return (u * u * x0 + 2 * u * t * x1 + t * t * x2, u * u * y0 + 2 * u * t * y1 + t * t * y2)


def cubic_bezier(x0, y0, x1, y1, x2, y2, x3, y3, t):
    u = 1.0 - t
    return (
        u * u * u * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3,
        u * u * u * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3,
    )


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


def draw_radial_text(img, text, font, center_deg, radius, color, extra_px=0.0, red_prefix=0):
    tmp = Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    widths = [td.textlength(c, font=font) for c in text]
    total_w = sum(widths) + extra_px * max(0, len(text) - 1)
    total_ang = math.degrees(total_w / radius)
    cur_deg = center_deg + total_ang / 2.0

    for idx, (ch, cw) in enumerate(zip(text, widths)):
        ch_ang = math.degrees(cw / radius)
        mid_deg = cur_deg - ch_ang / 2.0
        cur_deg -= ch_ang
        if idx < len(text) - 1:
            cur_deg -= math.degrees(extra_px / radius)
        if ch == " ":
            continue

        ch_col = COLOR_DATE_WEEKEND if idx < red_prefix else color
        ch_img = Image.new("RGBA", (72, 72), (0, 0, 0, 0))
        cd = ImageDraw.Draw(ch_img)
        cd.text((36, 36), ch, font=font, fill=ch_col + (255,), anchor="mm")
        rot = mid_deg - 90.0
        rot_img = ch_img.rotate(rot, resample=Image.Resampling.BICUBIC, expand=True)

        rad = math.radians(mid_deg)
        px = CX + radius * math.cos(rad)
        py = CY - radius * math.sin(rad)
        img.alpha_composite(rot_img, (int(round(px - rot_img.width / 2)), int(round(py - rot_img.height / 2))))


# -----------------------------------------------------------------------------
# Shared Supersampled Vector Helpers (100% synced with FieldIcons.mc)
# -----------------------------------------------------------------------------
def draw_open_poly_ss(d: ImageDraw.ImageDraw, SS: int, pts, rgb, pen_w: float):
    w = max(1, int(round(pen_w * SS)))
    for i in range(len(pts) - 1):
        a = pts[i]
        b = pts[i + 1]
        d.line((a[0] * SS, a[1] * SS, b[0] * SS, b[1] * SS), fill=rgb + (255,), width=w)


def draw_closed_poly_ss(d: ImageDraw.ImageDraw, SS: int, pts, rgb, pen_w: float):
    w = max(1, int(round(pen_w * SS)))
    n = len(pts)
    for i in range(n):
        a = pts[i]
        b = pts[(i + 1) % n]
        d.line((a[0] * SS, a[1] * SS, b[0] * SS, b[1] * SS), fill=rgb + (255,), width=w)
        r = w / 2.0
        d.ellipse((a[0] * SS - r, a[1] * SS - r, a[0] * SS + r, a[1] * SS + r), fill=rgb + (255,))


def draw_body_battery_ss(d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float, rgb, is_aod: bool):
    """Garmin-style Body Battery: raised-arm figure + 4 progressive outer energy arcs."""
    arc_starts = (242.0, 210.0, 168.0, 112.0)
    arc_ends   = (222.0, 180.0, 124.0,  36.0)
    arc_rins   = ( 0.86,  0.81,  0.75,  0.69)
    arc_segs   = (    4,     5,     6,     9)

    if not is_aod:
        for s_i in range(4):
            a0, a1, rin, segs = arc_starts[s_i], arc_ends[s_i], sz * arc_rins[s_i], arc_segs[s_i]
            poly = []
            for k in range(segs + 1):
                deg = a0 + (a1 - a0) * k / float(segs)
                rad_a = math.radians(deg)
                poly.append(((cx + sz * math.cos(rad_a)) * SS, (cy - sz * math.sin(rad_a)) * SS))
            for k in range(segs, -1, -1):
                deg = a0 + (a1 - a0) * k / float(segs)
                rad_a = math.radians(deg)
                poly.append(((cx + rin * math.cos(rad_a)) * SS, (cy - rin * math.sin(rad_a)) * SS))
            d.polygon(poly, fill=rgb + (255,))
    else:
        for s_i in range(4):
            a0, a1 = arc_starts[s_i], arc_ends[s_i]
            r_mid = sz * (arc_rins[s_i] + 1.0) * 0.5
            pen_w = 2.0 if s_i >= 2 else 1.0
            pts = []
            for k in range(arc_segs[s_i] + 1):
                deg = a0 + (a1 - a0) * k / float(arc_segs[s_i])
                rad_a = math.radians(deg)
                pts.append((cx + r_mid * math.cos(rad_a), cy - r_mid * math.sin(rad_a)))
            draw_open_poly_ss(d, SS, pts, rgb, pen_w)

    hx, hy, hr = cx + 0.04 * sz, cy + 0.07 * sz, max(2.0, 0.20 * sz)
    if not is_aod:
        d.ellipse(((hx - hr) * SS, (hy - hr) * SS, (hx + hr) * SS, (hy + hr) * SS), fill=rgb + (255,))
        body_pts = [
            (-0.54,  0.04), (-0.44, -0.06), (-0.14,  0.34), ( 0.04,  0.38),
            ( 0.22,  0.34), ( 0.52, -0.06), ( 0.62,  0.04), ( 0.30,  0.46),
            ( 0.26,  0.96), (-0.18,  0.96), (-0.22,  0.46),
        ]
        d.polygon([((cx + u * sz) * SS, (cy + v * sz) * SS) for u, v in body_pts], fill=rgb + (255,))
    else:
        d.ellipse(((hx - hr) * SS, (hy - hr) * SS, (hx + hr) * SS, (hy + hr) * SS), outline=rgb + (255,), width=SS)
        arm_pts = [
            (cx - 0.48 * sz, cy + 0.02 * sz),
            (cx - 0.16 * sz, cy + 0.42 * sz),
            (cx - 0.16 * sz, cy + 0.92 * sz),
            (cx + 0.24 * sz, cy + 0.92 * sz),
            (cx + 0.24 * sz, cy + 0.42 * sz),
            (cx + 0.56 * sz, cy + 0.02 * sz),
        ]
        draw_open_poly_ss(d, SS, arm_pts, rgb, 1.0)


def draw_bolt_ss(d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float, rgb, is_aod: bool, stroke_scale: float = 1.0):
    s = sz / 11.0
    pts = [
        (cx + 1.8 * s, cy - 10.5 * s),
        (cx - 6.8 * s, cy +  1.0 * s),
        (cx - 0.6 * s, cy +  1.0 * s),
        (cx - 2.2 * s, cy + 10.5 * s),
        (cx + 6.8 * s, cy -  1.0 * s),
        (cx + 0.6 * s, cy -  1.0 * s),
    ]
    if not is_aod:
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=rgb + (255,))
    else:
        draw_closed_poly_ss(d, SS, pts, rgb, 2.0 * stroke_scale)


def draw_sun_ss(d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float, rgb, pen_w: float, is_aod: bool):
    """Solid filled core circle + spacing gap + 8 short rays (Active); hollow ring + rays (AOD)."""
    w = max(1, int(round(pen_w * SS)))
    cr = max(3.0, sz * (0.42 if is_aod else 0.48))
    if not is_aod:
        d.ellipse(((cx - cr) * SS, (cy - cr) * SS, (cx + cr) * SS, (cy + cr) * SS), fill=rgb + (255,))
    else:
        d.ellipse(((cx - cr) * SS, (cy - cr) * SS, (cx + cr) * SS, (cy + cr) * SS), outline=rgb + (255,), width=w)
    r_in, r_out = sz * (0.70 if is_aod else 0.74), sz * 1.00
    for i in range(8):
        ang = math.pi * i / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        d.line(
            ((cx + r_in * ca) * SS, (cy + r_in * sa) * SS, (cx + r_out * ca) * SS, (cy + r_out * sa) * SS),
            fill=rgb + (255,),
            width=w,
        )


def draw_moon_ss(d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float, rgb, is_aod: bool, stroke_scale: float = 1.0):
    r_out = sz * 0.90
    r_in  = r_out * 0.994
    ox = cx + r_out * 0.868
    oy = cy - r_out * 0.885
    out_segs, in_segs = 16, 10
    pts = []
    start_out, end_out = 96.9, 354.2
    for i in range(out_segs + 1):
        deg = start_out + (end_out - start_out) * i / float(out_segs)
        rad = math.radians(deg)
        pts.append((cx + r_out * math.cos(rad), cy - r_out * math.sin(rad)))
    start_in, end_in = 277.3, 173.8
    for j in range(1, in_segs + 1):
        deg2 = start_in + (end_in - start_in) * j / float(in_segs)
        rad2 = math.radians(deg2)
        pts.append((ox + r_in * math.cos(rad2), oy - r_in * math.sin(rad2)))
    if not is_aod:
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=rgb + (255,))
    else:
        draw_closed_poly_ss(d, SS, pts, rgb, 2.0 * stroke_scale)


def draw_night_cloud_overlay_ss(
    d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float,
    rgb, bg_rgb, is_aod: bool, stroke_scale: float = 1.0,
):
    r_out = sz * 0.90
    xL, yL, rL = cx + r_out * 0.02, cy + r_out * 0.45, r_out * 0.43
    xR, yR, rR = cx + r_out * 0.60, cy + r_out * 0.60, r_out * 0.28
    bot_y = yL + rL

    cut = (1.5 if is_aod else (1.9 if sz >= 13.0 else 1.6)) * stroke_scale
    mask_rgb = (0, 0, 0) if is_aod else bg_rgb

    def fc(x0, y0, r0, col_rgb):
        d.ellipse(((x0 - r0) * SS, (y0 - r0) * SS, (x0 + r0) * SS, (y0 + r0) * SS), fill=col_rgb + (255,))

    fc(xL, yL, rL + cut, mask_rgb)
    fc(xR, yR, rR + cut, mask_rgb)
    d.rectangle((xL * SS, (yR - cut) * SS, xR * SS, (bot_y + cut) * SS), fill=mask_rgb + (255,))

    if not is_aod:
        fc(xL, yL, rL, rgb)
        fc(xR, yR, rR, rgb)
        d.rectangle((xL * SS, yR * SS, xR * SS, bot_y * SS), fill=rgb + (255,))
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
        draw_closed_poly_ss(d, SS, pts, rgb, 2.0 * stroke_scale)


def draw_cloud_ss(d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float, rgb, is_aod: bool, stroke_scale: float = 1.0):
    if not is_aod:
        def fc(x0, y0, r0):
            d.ellipse(((x0 - r0) * SS, (y0 - r0) * SS, (x0 + r0) * SS, (y0 + r0) * SS), fill=rgb + (255,))
        fc(cx - sz * 0.06, cy - sz * 0.10, sz * 0.42)
        fc(cx - sz * 0.44, cy + sz * 0.04, sz * 0.31)
        fc(cx + sz * 0.40, cy + sz * 0.06, sz * 0.28)
        rx, rw, rh = cx - sz * 0.48, sz * 0.94, sz * 0.32
        ry = cy + sz * 0.26 - rh + sz * 0.08
        d.rounded_rectangle((rx * SS, ry * SS, (rx + rw) * SS, (ry + rh) * SS), radius=(rh * 0.5) * SS, fill=rgb + (255,))
    else:
        c_pts = [
            (cx - sz * 0.52, cy + sz * 0.34), (cx + sz * 0.46, cy + sz * 0.34),
            (cx + sz * 0.66, cy + sz * 0.22), (cx + sz * 0.68, cy - sz * 0.02),
            (cx + sz * 0.50, cy - sz * 0.18), (cx + sz * 0.32, cy - sz * 0.18),
            (cx + sz * 0.20, cy - sz * 0.44), (cx - sz * 0.10, cy - sz * 0.50),
            (cx - sz * 0.36, cy - sz * 0.36), (cx - sz * 0.46, cy - sz * 0.14),
            (cx - sz * 0.68, cy - sz * 0.02), (cx - sz * 0.70, cy + sz * 0.20),
        ]
        draw_closed_poly_ss(d, SS, c_pts, rgb, 2.0 * stroke_scale)


def draw_arc_outline_ss(d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, radius: float, pen_w: float, start_deg: float, end_deg: float, rgb, ccw: bool = True):
    if ccw:
        span = (end_deg - start_deg) % 360.0 or 360.0
        steps = max(12, int(span / 4.0))
        angles = [start_deg + span * i / steps for i in range(steps + 1)]
    else:
        span = (start_deg - end_deg) % 360.0 or 360.0
        steps = max(12, int(span / 4.0))
        angles = [start_deg - span * i / steps for i in range(steps + 1)]
    cap_r = (pen_w * SS) / 2.0
    for a in angles:
        rad = math.radians(a)
        px = (cx + radius * math.cos(rad)) * SS
        py = (cy - radius * math.sin(rad)) * SS
        d.ellipse((px - cap_r, py - cap_r, px + cap_r, py + cap_r), fill=rgb + (255,))


def draw_weather_vector_ss(
    d: ImageDraw.ImageDraw, SS: int, cx: float, cy: float, sz: float,
    wx_kind: str, rgb, is_aod: bool, stroke_scale: float = 1.0, bg_rgb=(0, 0, 0),
):
    pen = (1.0 if (is_aod and sz < 13.0) else 2.0) * stroke_scale
    lw2 = max(1, int(round(2.0 * stroke_scale * SS)))

    if wx_kind in ("clear", "sun", "clear_day"):
        draw_sun_ss(d, SS, cx, cy, sz, rgb, pen, is_aod)
    elif wx_kind == "clear_night":
        draw_moon_ss(d, SS, cx, cy, sz * 0.94, rgb, is_aod, stroke_scale)
    elif wx_kind in ("partly", "pcloudy_day"):
        draw_sun_ss(d, SS, cx + sz * 0.30, cy - sz * 0.28, sz * 0.56, rgb, 1.0 * stroke_scale, is_aod)
        draw_cloud_ss(d, SS, cx - sz * 0.14, cy + sz * 0.22, sz * 0.78, rgb, is_aod, stroke_scale)
    elif wx_kind in ("partly_night", "pcloudy_night"):
        draw_moon_ss(d, SS, cx - sz * 0.03, cy - sz * 0.04, sz * 0.92, rgb, is_aod, stroke_scale)
        draw_night_cloud_overlay_ss(d, SS, cx, cy, sz * 0.92, rgb, bg_rgb, is_aod, stroke_scale)
    elif wx_kind == "cloudy":
        draw_cloud_ss(d, SS, cx, cy + sz * 0.08, sz * 0.98, rgb, is_aod, stroke_scale)
    elif wx_kind == "shower":
        draw_cloud_ss(d, SS, cx, cy - sz * 0.22, sz * 0.86, rgb, is_aod, stroke_scale)
        d.line(((cx - sz * 0.24) * SS, (cy + sz * 0.34) * SS, (cx - sz * 0.38) * SS, (cy + sz * 0.78) * SS), fill=rgb + (255,), width=lw2)
        d.line(((cx + sz * 0.22) * SS, (cy + sz * 0.34) * SS, (cx + sz * 0.08) * SS, (cy + sz * 0.78) * SS), fill=rgb + (255,), width=lw2)
    elif wx_kind == "rain":
        draw_cloud_ss(d, SS, cx, cy - sz * 0.26, sz * 0.86, rgb, is_aod, stroke_scale)
        d.line(((cx - sz * 0.42) * SS, (cy + sz * 0.30) * SS, (cx - sz * 0.58) * SS, (cy + sz * 0.84) * SS), fill=rgb + (255,), width=lw2)
        d.line(((cx + 0.00) * SS,       (cy + sz * 0.30) * SS, (cx - sz * 0.16) * SS, (cy + sz * 0.84) * SS), fill=rgb + (255,), width=lw2)
        d.line(((cx + sz * 0.42) * SS, (cy + sz * 0.30) * SS, (cx + sz * 0.26) * SS, (cy + sz * 0.84) * SS), fill=rgb + (255,), width=lw2)
    elif wx_kind == "tstorm":
        draw_cloud_ss(d, SS, cx, cy - sz * 0.28, sz * 0.86, rgb, is_aod, stroke_scale)
        draw_bolt_ss(d, SS, cx, cy + sz * 0.54, sz * 0.42, rgb, is_aod, stroke_scale)
    elif wx_kind == "snow":
        draw_cloud_ss(d, SS, cx, cy - sz * 0.24, sz * 0.86, rgb, is_aod, stroke_scale)
        dr = max(2.0 * stroke_scale, sz * 0.14)
        for dx, dy in ((-0.44, 0.54), (0.0, 0.74), (0.44, 0.54)):
            px, py = cx + sz * dx, cy + sz * dy
            d.ellipse(((px - dr) * SS, (py - dr) * SS, (px + dr) * SS, (py + dr) * SS), fill=rgb + (255,))
    elif wx_kind == "fog":
        draw_cloud_ss(d, SS, cx, cy - sz * 0.28, sz * 0.82, rgb, is_aod, stroke_scale)
        d.line(((cx - sz * 0.68) * SS, (cy + sz * 0.32) * SS, (cx + sz * 0.68) * SS, (cy + sz * 0.32) * SS), fill=rgb + (255,), width=lw2)
        d.line(((cx - sz * 0.52) * SS, (cy + sz * 0.62) * SS, (cx + sz * 0.52) * SS, (cy + sz * 0.62) * SS), fill=rgb + (255,), width=lw2)
        d.line(((cx - sz * 0.34) * SS, (cy + sz * 0.90) * SS, (cx + sz * 0.34) * SS, (cy + sz * 0.90) * SS), fill=rgb + (255,), width=lw2)
    else:
        y1, y2, y3 = cy - sz * 0.34, cy + sz * 0.06, cy + sz * 0.46
        d.line(((cx - sz * 0.72) * SS, y1 * SS, (cx + sz * 0.42) * SS, y1 * SS), fill=rgb + (255,), width=lw2)
        draw_arc_outline_ss(d, SS, cx + sz * 0.42, y1 - sz * 0.20, sz * 0.20, 2.0 * stroke_scale, 270.0, 90.0, rgb, ccw=True)
        d.line(((cx - sz * 0.84) * SS, y2 * SS, (cx + sz * 0.68) * SS, y2 * SS), fill=rgb + (255,), width=lw2)
        d.line(((cx - sz * 0.56) * SS, y3 * SS, (cx + sz * 0.34) * SS, y3 * SS), fill=rgb + (255,), width=lw2)
        draw_arc_outline_ss(d, SS, cx + sz * 0.34, y3 + sz * 0.18, sz * 0.18, 2.0 * stroke_scale, 90.0, 270.0, rgb, ccw=False)


def draw_field_icon_ss(d: ImageDraw.ImageDraw, SS: int, kind: str, cx: float, cy: float, sz: float, rgb, is_aod: bool, bg_rgb=(0, 0, 0)):
    pen_px = 1.0 if is_aod else 2.0

    def fc(x0, y0, r0):
        d.ellipse(((x0 - r0) * SS, (y0 - r0) * SS, (x0 + r0) * SS, (y0 + r0) * SS), fill=rgb + (255,))

    if kind == "body_battery":
        draw_body_battery_ss(d, SS, cx, cy, sz, rgb, is_aod)
    elif kind == "heart_rate":
        if not is_aod:
            lobe_off, lobe_y, lobe_r = sz * 0.44, cy - sz * 0.24, sz * 0.50
            fc(cx - lobe_off, lobe_y, lobe_r)
            fc(cx + lobe_off, lobe_y, lobe_r)
            rx0, ry0, tip_x, tip_y, lx0, ly0 = cx + sz * 0.90, cy - sz * 0.06, cx, cy + sz * 0.88, cx - sz * 0.90, cy - sz * 0.06
            h_poly = [(cx * SS, (cy - sz * 0.34) * SS)]
            for i in range(7):
                px, py = quad_bezier(rx0, ry0, cx + sz * 0.62, cy + sz * 0.48, tip_x, tip_y, i / 6.0)
                h_poly.append((px * SS, py * SS))
            for j in range(1, 7):
                px, py = quad_bezier(tip_x, tip_y, cx - sz * 0.62, cy + sz * 0.48, lx0, ly0, j / 6.0)
                h_poly.append((px * SS, py * SS))
            d.polygon(h_poly, fill=rgb + (255,))
        else:
            curves = [
                ( 0.00, -0.52,  0.26, -0.96,  0.98, -0.82,  0.98, -0.20),
                ( 0.98, -0.20,  0.98,  0.34,  0.42,  0.68,  0.00,  0.88),
                ( 0.00,  0.88, -0.42,  0.68, -0.98,  0.34, -0.98, -0.20),
                (-0.98, -0.20, -0.98, -0.82, -0.26, -0.96,  0.00, -0.52),
            ]
            rad_h = sz * 0.96
            pts_h = [(cx + cubic_bezier(*c, i / 8.0)[0] * rad_h, cy + cubic_bezier(*c, i / 8.0)[1] * rad_h) for c in curves for i in range(8)]
            draw_closed_poly_ss(d, SS, pts_h, rgb, 2.0)
    elif kind == "steps":
        def fp(fx0, fy0, tilt_rad):
            ca, sa = math.cos(tilt_rad), math.sin(tilt_rad)
            sole = [(0.00,-0.84),(0.20,-0.80),(0.32,-0.62),(0.34,-0.36),(0.30,-0.06),(0.24,0.14),(0.19,0.18),
                    (-0.19,0.18),(-0.24,0.14),(-0.30,-0.06),(-0.34,-0.36),(-0.32,-0.62),(-0.20,-0.80)]
            heel = [(-0.20,0.36),(0.20,0.36),(0.24,0.42),(0.24,0.58),(0.19,0.74),(0.08,0.82),(-0.08,0.82),(-0.19,0.74),(-0.24,0.58),(-0.24,0.42)]
            sp = [(fx0 + (u * ca - v * sa) * sz, fy0 + (u * sa + v * ca) * sz) for u, v in sole]
            hp = [(fx0 + (u * ca - v * sa) * sz, fy0 + (u * sa + v * ca) * sz) for u, v in heel]
            if is_aod:
                draw_closed_poly_ss(d, SS, sp, rgb, 1.0)
                draw_closed_poly_ss(d, SS, hp, rgb, 1.0)
            else:
                d.polygon([(x * SS, y * SS) for x, y in sp], fill=rgb + (255,))
                d.polygon([(x * SS, y * SS) for x, y in hp], fill=rgb + (255,))
        fp(cx - sz * 0.44, cy - sz * 0.14, 0.1396)
        fp(cx + sz * 0.44, cy + sz * 0.16, 0.2443)
    elif kind == "floors":
        pts = [
            (cx - sz * 0.80, cy + sz * 0.72), (cx - sz * 0.80, cy + sz * 0.24),
            (cx - sz * 0.26, cy + sz * 0.24), (cx - sz * 0.26, cy - sz * 0.24),
            (cx + sz * 0.28, cy - sz * 0.24), (cx + sz * 0.28, cy - sz * 0.72),
            (cx + sz * 0.80, cy - sz * 0.72),
        ]
        if not is_aod:
            d.polygon([(x * SS, y * SS) for x, y in pts + [(cx + sz * 0.80, cy + sz * 0.72)]], fill=rgb + (255,))
        else:
            draw_open_poly_ss(d, SS, pts, rgb, 2.0)
    elif kind == "calories":
        pts = [
            (cx + sz * 0.08, cy - sz * 0.94), (cx + sz * 0.44, cy - sz * 0.34),
            (cx + sz * 0.70, cy + sz * 0.14), (cx + sz * 0.54, cy + sz * 0.68),
            (cx,             cy + sz * 0.92), (cx - sz * 0.54, cy + sz * 0.68),
            (cx - sz * 0.70, cy + sz * 0.14), (cx - sz * 0.44, cy - sz * 0.36),
            (cx - sz * 0.18, cy - sz * 0.10),
        ]
        if not is_aod:
            d.polygon([(x * SS, y * SS) for x, y in pts], fill=rgb + (255,))
        else:
            draw_closed_poly_ss(d, SS, pts, rgb, 2.0)
    elif kind == "intensity_min":
        dx = sz * 0.34
        for k in (-1, 1):
            ox = cx + dx * k * 0.65
            draw_open_poly_ss(d, SS, [(ox - sz * 0.24, cy - sz * 0.62), (ox + sz * 0.34, cy), (ox - sz * 0.24, cy + sz * 0.62)], rgb, pen_px)
    elif kind == "stress":
        # Garmin official Stress icon: centered round head with interior lightning bolt + rounded shoulders
        hx, hy = cx, cy - 0.34 * sz
        hr = max(3.0, 0.50 * sz)
        body_pts = [
            (cx - 0.88 * sz, cy + 0.90 * sz), (cx - 0.84 * sz, cy + 0.64 * sz),
            (cx - 0.72 * sz, cy + 0.42 * sz), (cx - 0.50 * sz, cy + 0.26 * sz),
            (cx - 0.32 * sz, cy + 0.22 * sz), (cx + 0.00 * sz, cy + 0.32 * sz),
            (cx + 0.32 * sz, cy + 0.22 * sz), (cx + 0.50 * sz, cy + 0.26 * sz),
            (cx + 0.72 * sz, cy + 0.42 * sz), (cx + 0.84 * sz, cy + 0.64 * sz),
            (cx + 0.88 * sz, cy + 0.90 * sz),
        ]
        if not is_aod:
            fc(hx, hy, hr)
            d.polygon([(x * SS, y * SS) for x, y in body_pts], fill=rgb + (255,))
            bolt_pts = [
                (hx + 0.16 * hr, hy - 0.74 * hr), (hx - 0.44 * hr, hy + 0.06 * hr),
                (hx + 0.04 * hr, hy + 0.06 * hr), (hx - 0.22 * hr, hy + 0.74 * hr),
                (hx + 0.46 * hr, hy - 0.10 * hr), (hx - 0.02 * hr, hy - 0.10 * hr),
            ]
            d.polygon([(x * SS, y * SS) for x, y in bolt_pts], fill=bg_rgb + (255,))
        else:
            d.ellipse(((hx - hr) * SS, (hy - hr) * SS, (hx + hr) * SS, (hy + hr) * SS), outline=rgb + (255,), width=SS)
            draw_closed_poly_ss(d, SS, body_pts, rgb, 1.0)
            z_pts = [
                (hx + 0.14 * hr, hy - 0.62 * hr),
                (hx - 0.28 * hr, hy + 0.02 * hr),
                (hx + 0.26 * hr, hy + 0.02 * hr),
                (hx - 0.14 * hr, hy + 0.62 * hr),
            ]
            draw_open_poly_ss(d, SS, z_pts, rgb, 1.0)
    elif kind == "precip":
        draw_cloud_ss(d, SS, cx, cy - sz * 0.20, sz * 0.82, rgb, is_aod)
        lw = max(1, int(round(pen_px * SS)))
        d.line(((cx - sz * 0.28) * SS, (cy + sz * 0.34) * SS, (cx - sz * 0.42) * SS, (cy + sz * 0.78) * SS), fill=rgb + (255,), width=lw)
        d.line(((cx + sz * 0.22) * SS, (cy + sz * 0.34) * SS, (cx + sz * 0.08) * SS, (cy + sz * 0.78) * SS), fill=rgb + (255,), width=lw)
    elif kind == "vo2_max":
        r0 = sz * 0.78
        cyi = cy + sz * 0.20
        lw = max(1, int(round(pen_px * SS)))
        d.arc(((cx - r0) * SS, (cyi - r0) * SS, (cx + r0) * SS, (cyi + r0) * SS), start=170, end=10, fill=rgb + (255,), width=lw)
        d.line((cx * SS, cyi * SS, (cx + sz * 0.44) * SS, (cy - sz * 0.42) * SS), fill=rgb + (255,), width=lw)
        if not is_aod:
            fc(cx, cyi, 2.2)
    elif kind == "recovery":
        lx, rx, ty, by = cx - sz * 0.58, cx + sz * 0.58, cy - sz * 0.78, cy + sz * 0.78
        lw = max(1, int(round(pen_px * SS)))
        d.line((lx * SS, ty * SS, rx * SS, ty * SS), fill=rgb + (255,), width=lw)
        d.line((lx * SS, by * SS, rx * SS, by * SS), fill=rgb + (255,), width=lw)
        top_t, bot_t = [(lx, ty), (rx, ty), (cx, cy)], [(cx, cy), (rx, by), (lx, by)]
        if not is_aod:
            d.polygon([(x * SS, y * SS) for x, y in top_t], fill=rgb + (255,))
            draw_closed_poly_ss(d, SS, bot_t, rgb, 2.0)
        else:
            draw_closed_poly_ss(d, SS, top_t, rgb, 1.0)
            draw_closed_poly_ss(d, SS, bot_t, rgb, 1.0)
    elif kind == "notifications":
        pts = [
            (cx, cy - sz * 0.84), (cx + sz * 0.44, cy - sz * 0.56),
            (cx + sz * 0.56, cy + sz * 0.14), (cx + sz * 0.78, cy + sz * 0.46),
            (cx - sz * 0.78, cy + sz * 0.46), (cx - sz * 0.56, cy + sz * 0.14),
            (cx - sz * 0.44, cy - sz * 0.56),
        ]
        if not is_aod:
            d.polygon([(x * SS, y * SS) for x, y in pts], fill=rgb + (255,))
            fc(cx, cy + sz * 0.72, max(2.0, sz * 0.22))
        else:
            draw_closed_poly_ss(d, SS, pts, rgb, 1.0)
            d.ellipse(((cx - 2) * SS, (cy + sz * 0.72 - 2) * SS, (cx + 2) * SS, (cy + sz * 0.72 + 2) * SS), outline=rgb + (255,), width=SS)
    elif kind == "dual_time":
        r0 = sz * 0.82
        lw = max(1, int(round(pen_px * SS)))
        d.ellipse(((cx - r0) * SS, (cy - r0) * SS, (cx + r0) * SS, (cy + r0) * SS), outline=rgb + (255,), width=lw)
        d.line((cx * SS, cy * SS, cx * SS, (cy - sz * 0.48) * SS), fill=rgb + (255,), width=lw)
        d.line((cx * SS, cy * SS, (cx + sz * 0.40) * SS, (cy + sz * 0.16) * SS), fill=rgb + (255,), width=lw)
    else:
        draw_weather_vector_ss(d, SS, cx, cy, sz, kind, rgb, is_aod, 1.0, bg_rgb)


# -----------------------------------------------------------------------------
# Main 454x454 Watch Face Renderer (Active & AOD, 100% synced with latest UI)
# -----------------------------------------------------------------------------
def render_watchface(
    theme_idx: int = 4,
    is_aod: bool = False,
    hour_str: str = "10",
    min_str: str = "09",
    sec_str: str = "42",
    date_str: str = "TUE, DEC 22",
    batt: float = 84.0,
    bb_val: str = "86",
    hr_val: str = "68",
    temp_val: str = "24°",
    weather_kind: str = "clear_day",
    steps: int = 8420,
    step_goal: int = 10000,
    slot_top_arc: dict | None = None,
    slot_bottom_wave: dict | None = None,
    slot_chip_top: dict | None = None,
    slot_chip_mid: dict | None = None,
    slot_chip_bot: dict | None = None,
) -> Image.Image:
    """Delegate directly to render_preview.render_watchface (454x454) for 100% parity with latest MaterialUi3View.mc."""
    return _rp.render_watchface(
        theme_idx=theme_idx,
        is_aod=is_aod,
        date_str=date_str,
        hour_str=hour_str,
        min_str=min_str,
        sec_str=sec_str,
        batt=batt,
        bb_val=bb_val,
        hr_val=hr_val,
        wx_val=temp_val,
        wx_kind=weather_kind,
        steps=steps,
        step_goal=step_goal,
        with_bezel=False,
        slot_top_arc=slot_top_arc,
        slot_bottom_wave=slot_bottom_wave,
        slot_chip_top=slot_chip_top,
        slot_chip_mid=slot_chip_mid,
        slot_chip_bot=slot_chip_bot,
        size=454,
    )


def _legacy_render_watchface_unused(
    theme_idx: int = 4,
    is_aod: bool = False,
    hour_str: str = "10",
    min_str: str = "09",
    sec_str: str = "42",
    date_str: str = "TUE, DEC 22",
    batt: float = 84.0,
    bb_val: str = "86",
    hr_val: str = "68",
    temp_val: str = "24°",
    weather_kind: str = "clear_day",
    steps: int = 8420,
    step_goal: int = 10000,
    slot_top_arc: dict | None = None,
    slot_bottom_wave: dict | None = None,
    slot_chip_top: dict | None = None,
    slot_chip_mid: dict | None = None,
    slot_chip_bot: dict | None = None,
) -> Image.Image:
    col = get_theme_colors(theme_idx)
    SS = 2
    canvas = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 255))
    d = ImageDraw.Draw(canvas)

    def S(v):
        return v * SS

    def fill_circle_ss(cx0, cy0, rad0, rgb):
        d.ellipse((S(cx0 - rad0), S(cy0 - rad0), S(cx0 + rad0), S(cy0 + rad0)), fill=rgb + (255,))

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

    # 1. Top-Right Configurable Progress Arc (fills clockwise left -> right: 84 -> 57 deg)
    top_cfg = slot_top_arc or {"kind": "battery", "progress": batt / 100.0, "text": f"{int(round(batt))}%"}
    top_prog = max(0.0, min(1.0, float(top_cfg["progress"])))
    top_kind = top_cfg["kind"]
    top_text = top_cfg["text"]

    arc_r = R * 0.876
    start_deg, span_deg = 84.0, 27.0
    end_deg = start_deg - span_deg
    if not is_aod:
        pen_w = max(6, round(W * 0.0205))
        active_end = start_deg - span_deg * top_prog
        if top_prog < 0.995:
            draw_arc_ss(arc_r, pen_w, start_deg, end_deg, col["batt_trk"], ccw=False)
        if top_prog > 0.005:
            draw_end = end_deg if top_prog >= 0.995 else active_end
            draw_arc_ss(arc_r, pen_w, start_deg, draw_end, col["batt_arc"], ccw=False)

    item_gap_deg = 1.6
    text_gap_deg = 1.8
    icon_half_left_deg = 3.0
    icon_half_right_deg = 3.4
    icon_center_deg = (end_deg - 1.0) - item_gap_deg - icon_half_left_deg
    batt_col = col["aod_batt"] if is_aod else col["batt_txt"]
    icon_r = R * 0.871
    rad = math.radians(icon_center_deg)
    bx, by = CX + icon_r * math.cos(rad), CY - icon_r * math.sin(rad)

    if top_kind == "battery":
        tx, ty = math.sin(rad), math.cos(rad)
        nx, ny = math.cos(rad), -math.sin(rad)
        half_l, half_h, c_rad = W * 0.0220, W * 0.0128, W * 0.0042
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
        nub_s, nub_e, nub_h = half_l + W * 0.0018, half_l + W * 0.0064, half_h * 0.45
        d.polygon([
            (S(bx + tx * nub_s - nx * nub_h), S(by + ty * nub_s - ny * nub_h)),
            (S(bx + tx * nub_e - nx * nub_h), S(by + ty * nub_e - ny * nub_h)),
            (S(bx + tx * nub_e + nx * nub_h), S(by + ty * nub_e + ny * nub_h)),
            (S(bx + tx * nub_s + nx * nub_h), S(by + ty * nub_s + ny * nub_h)),
        ], fill=batt_col + (255,))
        pad_b = W * (0.0058 if is_aod else 0.0054)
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
        draw_field_icon_ss(d, SS, top_kind, bx, by, W * 0.023, batt_col, is_aod, (0, 0, 0))

    # 2. Right-side Configurable 3 Chips (synced geometry)
    chip_cx     = int(math.floor(W * 0.712 + 0.5))
    chip_r      = int(math.floor(W * 0.1045 + 0.5))
    pill_ry     = int(math.floor(chip_r * 0.540 + 0.5))
    chip_gap    = int(math.floor(H * 0.018 + 0.5))
    total_h     = chip_r * 4 + pill_ry * 2 + chip_gap * 2
    group_mid_y = int(math.floor(H * 0.488 + 0.5))
    top_y       = group_mid_y - (total_h // 2)

    bb_cx, bb_cy = float(chip_cx), float(top_y + chip_r)
    hr_cx, hr_cy = float(chip_cx), float(top_y + chip_r * 3 + chip_gap)
    wx_cx, wx_cy = float(chip_cx), float(top_y + chip_r * 4 + chip_gap * 2 + pill_ry)

    garmin_bionic = os.path.expandvars(r"%APPDATA%\Garmin\ConnectIQ\Fonts\Bionic_Bold.ttf")
    roboto_bld = os.path.join(BASE_DIR, "tools", "fonts", "Roboto-Bold.ttf")
    f_bld_arc = garmin_bionic if os.path.exists(garmin_bionic) else (roboto_bld if os.path.exists(roboto_bld) else r"C:\Windows\Fonts\segoeuib.ttf")
    f_bld = r"C:\Windows\Fonts\segoeuib.ttf"
    font_date           = ImageFont.truetype(f_bld_arc, round(W * 0.052))
    font_arc            = ImageFont.truetype(f_bld_arc, round(W * 0.049))
    font_widget         = ImageFont.truetype(f_bld, round(W * 0.056))
    font_widget_compact = ImageFont.truetype(f_bld, round(W * 0.047))
    font_steps          = ImageFont.truetype(f_bld, round(W * 0.052))
    _meas_draw = ImageDraw.Draw(Image.new("RGBA", (10, 10)))

    c1_cfg = slot_chip_top or {"kind": "body_battery", "text": bb_val}
    c2_cfg = slot_chip_mid or {"kind": "heart_rate",   "text": hr_val}
    c3_cfg = slot_chip_bot or {"kind": weather_kind,   "text": temp_val}

    # 2A. Chip 1: Cookie-8
    c1_fg = col["aod_c1"] if is_aod else col["c1_fg"]
    if c1_cfg["kind"] != "none":
        if not is_aod:
            c8_off = int(math.floor(chip_r * 0.63 + 0.5))
            c8_r   = chip_r - c8_off
            c8_dg  = int(math.floor(c8_off * 0.707107 + 0.5))
            c8_cr  = int(chip_r * 0.85)
            fill_circle_ss(bb_cx, bb_cy, c8_cr, col["c1_bg"])
            for ox, oy in ((c8_off, 0), (-c8_off, 0), (0, c8_off), (0, -c8_off),
                           (c8_dg, c8_dg), (-c8_dg, c8_dg), (-c8_dg, -c8_dg), (c8_dg, -c8_dg)):
                fill_circle_ss(bb_cx + ox, bb_cy + oy, c8_r, col["c1_bg"])
        c1_sz = chip_r * (0.37 if c1_cfg["kind"] in ("body_battery", "stress") else 0.31)
        draw_field_icon_ss(d, SS, c1_cfg["kind"], bb_cx, bb_cy - chip_r * 0.28, c1_sz, c1_fg, is_aod, (0, 0, 0) if is_aod else col["c1_bg"])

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
        draw_field_icon_ss(d, SS, c2_cfg["kind"], hr_cx, hr_cy - chip_r * 0.28, c2_sz, c2_fg, is_aod, (0, 0, 0) if is_aod else col["c2_bg"])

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
        draw_field_icon_ss(d, SS, c3_cfg["kind"], scx, wx_cy, wx_icon_sz, c3_fg, is_aod, (0, 0, 0) if is_aod else col["c3_bg"])

    # 3. Bottom Configurable Curved Capsule + Continuous Wavy Progress Bar
    bot_cfg = slot_bottom_wave or {"kind": "steps", "progress": steps / float(step_goal), "text": f"{steps:,}"}
    step_prog = max(0.0, min(1.0, float(bot_cfg["progress"])))
    bot_kind = bot_cfg["kind"]
    steps_str = bot_cfg["text"]

    if not is_aod:
        pill_r = R * 0.778
        pill_thick = round(W * 0.126)
        draw_arc_ss(pill_r, pill_thick, 243.0, 297.0, col["st_bg"], ccw=True)

    prog_r = R * 0.836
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

    text_y = round(CY + R * 0.706)
    bot_font = font_steps
    tw_st = _meas_draw.textlength(steps_str, font=bot_font)
    icon_w_st = round(W * 0.054)
    gap_st = round(W * 0.018)
    if (icon_w_st + gap_st + tw_st) > W * 0.42:
        bot_font = font_widget_compact
        tw_st = _meas_draw.textlength(steps_str, font=bot_font)
    start_x_st = round(CX - (icon_w_st + gap_st + tw_st) / 2.0)
    st_txt_col = col["aod_st_txt"] if is_aod else col["st_txt"]
    draw_field_icon_ss(d, SS, bot_kind, start_x_st + icon_w_st / 2.0, float(text_y), W * 0.0285, st_txt_col, is_aod, (0, 0, 0) if is_aod else col["st_bg"])

    # Downsample 2x supersampled layer to 454x454
    img = canvas.resize((W, H), Image.Resampling.LANCZOS)
    d1 = ImageDraw.Draw(img)

    # Load exact 454x454 BMFonts (Solid Active / Hollow AOD + SDF Cutout Mask)
    font_dir = os.path.join(BASE_DIR, "resources-round-454x454", "fonts")
    time_outline_font = BMFont(os.path.join(font_dir, "time_outline.fnt"))
    time_font = time_outline_font if is_aod else BMFont(os.path.join(font_dir, "time_digits.fnt"))
    mask_font = BMFont(os.path.join(font_dir, "time_mask.fnt"))
    sec_font  = BMFont(os.path.join(font_dir, "sec_digits.fnt"))

    col0_x = int(math.floor(W * 0.261 + 0.5))
    col1_x = int(math.floor(W * 0.443 + 0.5))
    hour_y = int(math.floor(H * 0.383 + 0.5))
    min_y  = int(math.floor(H * 0.613 + 0.5))

    h_col = col["aod_hour"] if is_aod else col["hour"]
    m_col = col["aod_min"]  if is_aod else col["min"]
    is_frost = ((theme_idx % len(THEME_PALETTES_HEX)) == THEME_FROST_BLUE)

    c_h0 = h_col
    c_h1 = m_col if is_frost else h_col
    c_m0 = m_col
    c_m1 = h_col if is_frost else m_col

    def draw_layered_digit(ch, cx0, cy0, rgb, mask_layer):
        if mask_layer:
            mask_font.draw_centered(img, cx0, cy0, ch, (0, 0, 0))
        time_font.draw_centered(img, cx0, cy0, ch, rgb)

    draw_layered_digit(hour_str[0], col0_x, hour_y, c_h0, False)
    draw_layered_digit(hour_str[1], col1_x, hour_y, c_h1, True)
    draw_layered_digit(min_str[0],  col0_x, min_y,  c_m0, True)
    draw_layered_digit(min_str[1],  col1_x, min_y,  c_m1, True)

    # Seconds solid rounded pill (Active ONLY; hidden in AOD)
    if not is_aod:
        sec_w, sec_h = int(math.floor(W * 0.114 + 0.5)), int(math.floor(H * 0.078 + 0.5))
        sec_cx, sec_cy = int(math.floor(W * 0.505 + 0.5)), int(math.floor(H * 0.712 + 0.5))
        sec_x, sec_y = sec_cx - sec_w // 2, sec_cy - sec_h // 2
        sec_cr = sec_h // 2
        bdr = 4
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

    # Curved Date & Top-Right Value
    red_len = (3 if date_str[:3].upper() in ("SAT", "SUN") else 0) if not is_aod else 0
    date_col = col["aod_date"] if is_aod else col["date"]
    draw_radial_text(img, date_str, font_date, 121.3, R * 0.864, date_col, extra_px=W * 0.0028, red_prefix=red_len)

    val_px = d1.textlength(top_text, font=font_arc)
    val_deg = math.degrees(val_px / arc_r)
    val_center_deg = (icon_center_deg - icon_half_right_deg) - text_gap_deg - (val_deg / 2.0)
    draw_radial_text(img, top_text, font_arc, val_center_deg, R * 0.863, batt_col, extra_px=0.0)

    # Right 3-chip values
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

    # Bottom value text
    d1.text((start_x_st + icon_w_st + gap_st, text_y), steps_str, font=bot_font, fill=st_txt_col + (255,), anchor="lm")

    # Circular mask
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, W - 1, H - 1), fill=255)
    final = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    final.paste(img, (0, 0), mask)
    return final


def wrap_in_bezel(face_img: Image.Image, target_size: int) -> Image.Image:
    """Wrap circular face in a sleek dark metallic watch bezel + soft drop shadow."""
    pad = int(target_size * 0.09)
    total = target_size + pad * 2
    out = Image.new("RGBA", (total, total), (0, 0, 0, 0))

    sh = Image.new("RGBA", (total, total), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((pad - 6, pad + 10, total - pad + 6, total - pad + 22), fill=(0, 0, 0, 155))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=18))
    out.alpha_composite(sh)

    bd = ImageDraw.Draw(out)
    bd.ellipse((pad - 12, pad - 12, total - pad + 12, total - pad + 12), fill=(36, 38, 46, 255), outline=(88, 92, 108, 255), width=3)
    bd.ellipse((pad - 4, pad - 4, total - pad + 4, total - pad + 4), fill=(10, 10, 14, 255))

    resized = face_img.resize((target_size, target_size), Image.Resampling.LANCZOS)
    out.alpha_composite(resized, (pad, pad))
    return out


def generate_cover_500(face_img: Image.Image, out_path: str):
    """Create 500x500 Connect IQ Store Cover Image."""
    CW, CH = 500, 500
    bg = Image.new("RGBA", (CW, CH), (15, 16, 24, 255))

    glow = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-90, -100, 310, 290), fill=(199, 180, 244, 58))
    gd.ellipse((200, 210, 590, 590), fill=(165, 236, 191, 48))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=65))
    bg.alpha_composite(glow)

    wrapped = wrap_in_bezel(face_img, 396)
    ox = (CW - wrapped.width) // 2
    oy = (CH - wrapped.height) // 2
    bg.alpha_composite(wrapped, (ox, oy))

    bg.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Saved Cover Image: {out_path}")


def generate_hero_banner(face_main: Image.Image, face_left: Image.Image, face_right: Image.Image, out_path: str):
    """Create 1440x720 Connect IQ Store Hero Banner (M3 You: 14 Themes + 5 Custom Data Slots + AOD)."""
    BW, BH = 1440, 720
    bg = Image.new("RGBA", (BW, BH), (13, 14, 21, 255))

    glow = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-120, -140, 620, 560), fill=(129, 175, 222, 46))
    gd.ellipse((860, -80, 1540, 560), fill=(165, 236, 191, 38))
    gd.ellipse((500, 310, 1180, 860), fill=(254, 143, 118, 30))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=95))
    bg.alpha_composite(glow)

    title_font = ImageFont.truetype(os.path.join(BASE_DIR, "tools", "fonts", "GoogleSansFlex-Bubble.ttf"), 96)
    sub_font   = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 23)
    pill_font  = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 19)

    d = ImageDraw.Draw(bg)
    d.text((66, 142), "M3",  fill=(244, 242, 252, 255), font=title_font)
    d.text((66, 238), "You", fill=(199, 180, 244, 255), font=title_font)

    d.text((68, 372), "13 Expressive Themes · 5 Custom Data Slots", fill=(214, 218, 232, 255), font=sub_font)
    d.text((68, 412), "8 Holiday Eggs · On-Watch Menu · Hollow AOD", fill=(168, 175, 194, 255), font=sub_font)

    chips = [
        ("13 Color Themes", (44, 34, 68, 255), (211, 182, 248, 255)),
        ("5 Custom Slots", (24, 42, 66, 255), (166, 201, 236, 255)),
        ("Wireframe AOD",  (24, 48, 36, 255), (165, 236, 191, 255)),
    ]
    cx_p = 68
    for label, bg_c, fg_c in chips:
        tw = int(d.textlength(label, font=pill_font))
        pw = tw + 30
        d.rounded_rectangle((cx_p, 488, cx_p + pw, 534), radius=23, fill=bg_c)
        d.text((cx_p + pw // 2, 511), label, fill=fg_c, font=pill_font, anchor="mm")
        cx_p += pw + 12

    w_left  = wrap_in_bezel(face_left,  320)
    w_right = wrap_in_bezel(face_right, 320)
    w_main  = wrap_in_bezel(face_main,  430)

    bg.alpha_composite(w_left,  (585, 190))
    bg.alpha_composite(w_right, (1025, 190))
    bg.alpha_composite(w_main,  (758, 108))

    bg.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Saved Hero Banner: {out_path}")


def generate_mono_weather_overview(out_path: str):
    """
    Generate overview sheet of all 11 monochrome geometric day/night weather icons
    showing BOTH Active (solid Stadium Pill + zoomed icon) and AOD (pure-black wireframe + zoomed icon).
    """
    cols, rows = 4, 3
    card_w, card_h = 330, 224
    pad_x, pad_y = 22, 22
    header_h = 84

    sheet_w = cols * card_w + (cols + 1) * pad_x
    sheet_h = header_h + rows * card_h + (rows + 1) * pad_y

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (16, 17, 23, 255))
    sd = ImageDraw.Draw(sheet)

    zh_bold = r"C:\Windows\Fonts\msjhbd.ttc"
    zh_reg  = r"C:\Windows\Fonts\msjh.ttc"
    en_bold = r"C:\Windows\Fonts\segoeuib.ttf"
    if not os.path.exists(zh_bold):
        zh_bold = en_bold
    if not os.path.exists(zh_reg):
        zh_reg = r"C:\Windows\Fonts\segoeui.ttf"

    f_title   = ImageFont.truetype(zh_bold, 28)
    f_sub     = ImageFont.truetype(zh_reg,  16)
    f_card_zh = ImageFont.truetype(zh_bold, 18)
    f_card_en = ImageFont.truetype(en_bold, 13)
    f_tag     = ImageFont.truetype(zh_bold, 13)
    f_pill    = ImageFont.truetype(en_bold, 25)

    sd.text(
        (sheet_w // 2, 32),
        "M3 You — 11 種單色幾何日夜天氣圖示總覽（亮屏實心 vs AOD 線框）",
        font=f_title,
        fill=(240, 242, 250, 255),
        anchor="mm",
    )
    sd.text(
        (sheet_w // 2, 64),
        "上排：2.5× 幾何細節放大檢視 ｜ 下排：454×454 錶面 1:1 實寸天氣膠囊（左：亮屏 Theme #4 ／ 右：AOD 線框 Theme #2）",
        font=f_sub,
        fill=(166, 172, 192, 255),
        anchor="mm",
    )

    col_act = get_theme_colors(4)
    col_aod = get_theme_colors(2)

    SS = 3
    for idx, (wx_key, zh_name, en_name, temp_str) in enumerate(WEATHER_ITEMS):
        r = idx // cols
        c = idx % cols
        x0 = pad_x + c * (card_w + pad_x)
        y0 = header_h + pad_y + r * (card_h + pad_y)

        sd.rounded_rectangle((x0, y0, x0 + card_w, y0 + card_h), radius=18, fill=(26, 28, 37, 255), outline=(52, 56, 72, 255), width=1)
        sd.text((x0 + 16, y0 + 22), f"#{idx:02d} {zh_name}", font=f_card_zh, fill=(236, 238, 248, 255), anchor="lm")
        sd.text((x0 + card_w - 14, y0 + 22), en_name, font=f_card_en, fill=(148, 156, 178, 255), anchor="rm")
        sd.line((x0 + 14, y0 + 42, x0 + card_w - 14, y0 + 42), fill=(44, 48, 62, 255), width=1)

        half_w = (card_w - 30) // 2
        lx = x0 + 12
        rx = x0 + 18 + half_w

        sd.rounded_rectangle((lx, y0 + 50, lx + half_w, y0 + card_h - 12), radius=12, fill=(14, 15, 20, 255))
        sd.text((lx + half_w // 2, y0 + 64), "亮屏 Active", font=f_tag, fill=(199, 180, 244, 255), anchor="mm")

        sd.rounded_rectangle((rx, y0 + 50, rx + half_w, y0 + card_h - 12), radius=12, fill=(0, 0, 0, 255), outline=(38, 40, 50, 255), width=1)
        sd.text((rx + half_w // 2, y0 + 64), "AOD 線框", font=f_tag, fill=(182, 168, 148, 255), anchor="mm")

        card_vec = Image.new("RGBA", (card_w * SS, card_h * SS), (0, 0, 0, 0))
        vd = ImageDraw.Draw(card_vec)

        acx = (lx - x0) + half_w / 2.0
        acy = 109.0
        zoom_r = 28.0
        vd.ellipse(((acx - zoom_r) * SS, (acy - zoom_r) * SS, (acx + zoom_r) * SS, (acy + zoom_r) * SS), fill=col_act["c3_bg"] + (255,))
        draw_weather_vector_ss(vd, SS, acx, acy, 19.5, wx_key, col_act["c3_fg"], is_aod=False, stroke_scale=1.35, bg_rgb=col_act["c3_bg"])

        dcx = (rx - x0) + half_w / 2.0
        dcy = 109.0
        draw_weather_vector_ss(vd, SS, dcx, dcy, 19.5, wx_key, col_aod["aod_c3"], is_aod=True, stroke_scale=1.15, bg_rgb=(0, 0, 0))

        pill_r = 47.0
        pill_ry = 25.5
        py_mid = 176.0
        vd.rounded_rectangle(
            ((acx - pill_r) * SS, (py_mid - pill_ry) * SS, (acx + pill_r) * SS, (py_mid + pill_ry) * SS),
            radius=pill_ry * SS,
            fill=col_act["c3_bg"] + (255,),
        )

        wx_icon_sz = pill_r * 0.295
        wx_gap = pill_r * 0.16
        tw = sd.textlength(temp_str, font=f_pill)
        total_w = wx_icon_sz * 2.0 + wx_gap + tw
        act_icon_x = acx - total_w * 0.5 + wx_icon_sz
        act_text_x = acx - total_w * 0.5 + wx_icon_sz * 2.0 + wx_gap + tw * 0.5
        aod_icon_x = dcx - total_w * 0.5 + wx_icon_sz
        aod_text_x = dcx - total_w * 0.5 + wx_icon_sz * 2.0 + wx_gap + tw * 0.5

        draw_weather_vector_ss(vd, SS, act_icon_x, py_mid, wx_icon_sz, wx_key, col_act["c3_fg"], is_aod=False, stroke_scale=1.0, bg_rgb=col_act["c3_bg"])
        draw_weather_vector_ss(vd, SS, aod_icon_x, py_mid, wx_icon_sz, wx_key, col_aod["aod_c3"], is_aod=True, stroke_scale=1.0, bg_rgb=(0, 0, 0))

        card_vec_1x = card_vec.resize((card_w, card_h), Image.Resampling.LANCZOS)
        sheet.alpha_composite(card_vec_1x, (x0, y0))

        sd.text((round(x0 + act_text_x), round(y0 + py_mid)), temp_str, font=f_pill, fill=col_act["c3_fg"] + (255,), anchor="mm")
        sd.text((round(x0 + aod_text_x), round(y0 + py_mid)), temp_str, font=f_pill, fill=col_aod["aod_c3"] + (255,), anchor="mm")

    # 12th legend card
    lx0 = pad_x + 3 * (card_w + pad_x)
    ly0 = header_h + pad_y + 2 * (card_h + pad_y)
    sd.rounded_rectangle((lx0, ly0, lx0 + card_w, ly0 + card_h), radius=18, fill=(22, 24, 34, 255), outline=(66, 72, 96, 255), width=1)
    sd.text((lx0 + 20, ly0 + 30), "日夜自動切換與單色向量特性", font=f_card_zh, fill=(199, 180, 244, 255), anchor="lm")
    notes = [
        "• 全部 11 種天氣均為純程式碼向量繪製",
        "• 零點陣 PNG 資源，支援 390 / 454 等比縮放",
        "• 自動隨 13 套主題配色切換專屬高對比前景色",
        "• 依 Garmin Weather 日出/日落自動切換彎月",
        "• 無定位資料時自動啟用 18:00–06:00 夜間備援",
        "• AOD 模式自動轉為空心細線框防烙印低亮度",
    ]
    ny = ly0 + 62
    for line in notes:
        sd.text((lx0 + 20, ny), line, font=f_sub, fill=(208, 214, 232, 255), anchor="lm")
        ny += 25

    sheet.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Saved Monochrome Weather Overview: {out_path} ({sheet_w}x{sheet_h})")


if __name__ == "__main__":
    import sys
    weather_out_dir = os.path.join(BASE_DIR, "docs", "previews")
    os.makedirs(weather_out_dir, exist_ok=True)
    weather_out_path = os.path.join(weather_out_dir, "weather_icons_overview.png")

    if "--weather-only" in sys.argv:
        generate_mono_weather_overview(weather_out_path)
        sys.exit(0)

    os.makedirs(OUT_DIR, exist_ok=True)

    for old_shot in glob.glob(os.path.join(OUT_DIR, "screenshot_*.png")):
        os.remove(old_shot)

    # 10 Store Screenshots (454x454): Featured 9 of 14 themes (#0..#8) individually + 1 dedicated AOD screenshot
    screenshot_configs = [
        ("screenshot_01_theme0_lavender_mono.png", dict(
            theme_idx=0, is_aod=False,
            hour_str="10", min_str="09", sec_str="42", date_str="TUE, DEC 22",
            batt=84, bb_val="86", hr_val="68", temp_val="24°",
            weather_kind="clear_day", steps=8420, step_goal=10000,
        )),
        ("screenshot_02_theme1_mint_lime.png", dict(
            theme_idx=1, is_aod=False,
            hour_str="09", min_str="42", sec_str="18", date_str="WED, DEC 23",
            batt=92, bb_val="90", hr_val="64", temp_val="22°",
            weather_kind="pcloudy_day", steps=9150, step_goal=10000,
        )),
        ("screenshot_03_theme2_warm_cream_coral.png", dict(
            theme_idx=2, is_aod=False,
            hour_str="16", min_str="35", sec_str="50", date_str="THU, DEC 24",
            batt=78, bb_val="79", hr_val="72", temp_val="26°",
            weather_kind="clear_day", steps=7680, step_goal=10000,
        )),
        ("screenshot_04_theme3_sakura_lilac.png", dict(
            theme_idx=3, is_aod=False,
            hour_str="21", min_str="15", sec_str="28", date_str="SUN, DEC 20",
            slot_top_arc={"kind": "floors", "progress": 0.80, "text": "8/10"},
            slot_bottom_wave={"kind": "calories", "progress": 0.74, "text": "1,850"},
            slot_chip_top={"kind": "body_battery", "text": "81"},
            slot_chip_mid={"kind": "vo2_max", "text": "52"},
            slot_chip_bot={"kind": "clear_night", "text": "19°"},
        )),
        ("screenshot_05_theme4_lavender_mint.png", dict(
            theme_idx=4, is_aod=False,
            hour_str="10", min_str="09", sec_str="42", date_str="TUE, DEC 22",
            batt=84, bb_val="86", hr_val="68", temp_val="24°",
            weather_kind="clear_day", steps=8420, step_goal=10000,
        )),
        ("screenshot_06_theme5_cornflower_coral.png", dict(
            theme_idx=5, is_aod=False,
            hour_str="11", min_str="58", sec_str="36", date_str="SAT, DEC 19",
            slot_top_arc={"kind": "precip", "progress": 0.25, "text": "25%"},
            slot_bottom_wave={"kind": "stress", "progress": 0.32, "text": "32"},
            slot_chip_top={"kind": "notifications", "text": "3"},
            slot_chip_mid={"kind": "dual_time", "text": "08:58"},
            slot_chip_bot={"kind": "rain", "text": "21°"},
        )),
        ("screenshot_07_theme6_butter_mint.png", dict(
            theme_idx=6, is_aod=False,
            hour_str="08", min_str="25", sec_str="14", date_str="MON, DEC 21",
            slot_top_arc={"kind": "intensity_min", "progress": 0.83, "text": "125m"},
            slot_bottom_wave={"kind": "steps", "progress": 0.65, "text": "6,480"},
            slot_chip_top={"kind": "body_battery", "text": "91"},
            slot_chip_mid={"kind": "stress", "text": "24"},
            slot_chip_bot={"kind": "clear_day", "text": "23°"},
        )),
        ("screenshot_08_theme7_lime_periwinkle.png", dict(
            theme_idx=7, is_aod=False,
            hour_str="19", min_str="48", sec_str="05", date_str="FRI, DEC 25",
            slot_top_arc={"kind": "battery", "progress": 0.72, "text": "72%"},
            slot_bottom_wave={"kind": "calories", "progress": 0.85, "text": "2,120"},
            slot_chip_top={"kind": "intensity_min", "text": "140m"},
            slot_chip_mid={"kind": "heart_rate", "text": "64"},
            slot_chip_bot={"kind": "pcloudy_night", "text": "18°"},
        )),
        ("screenshot_09_theme8_frost_blue.png", dict(
            theme_idx=8, is_aod=False,
            hour_str="10", min_str="07", sec_str="35", date_str="FRI, DEC 18",
            slot_top_arc={"kind": "battery", "progress": 0.88, "text": "88%"},
            slot_bottom_wave={"kind": "steps", "progress": 0.89, "text": "8,920"},
            slot_chip_top={"kind": "body_battery", "text": "85"},
            slot_chip_mid={"kind": "stress", "text": "28"},
            slot_chip_bot={"kind": "clear_day", "text": "22°"},
        )),
        ("screenshot_10_aod_wireframe.png", dict(
            theme_idx=2, is_aod=True,
            hour_str="10", min_str="09", sec_str="00", date_str="TUE, DEC 22",
            batt=84, bb_val="86", hr_val="68", temp_val="24°",
            weather_kind="clear_day", steps=8420, step_goal=10000,
        )),
    ]

    faces = {}
    for fname, kwargs in screenshot_configs:
        face = render_watchface(**kwargs)
        faces[fname] = face
        shot = Image.new("RGB", (W, H), (0, 0, 0))
        shot.paste(face, (0, 0), face)
        out_p = os.path.join(OUT_DIR, fname)
        shot.save(out_p, "PNG", optimize=True)
        print(f"Saved Screenshot: {out_p}")

    # Cover 500x500: Theme #4 Lavender Mint (latest UI, 10:09)
    generate_cover_500(faces["screenshot_05_theme4_lavender_mint.png"], os.path.join(OUT_DIR, "cover_500x500.png"))

    # Hero Banner 1440x720:
    #   Left  = Theme #8 Frost Blue (diagonal sky/mist blue black-groove 10:07 + Venu 3 Floors/Calories/Intensity/Stress/Recovery)
    #   Main  = Theme #4 Lavender Mint (classic default 5 slots, 10:09)
    #   Right = Theme #5 Cornflower Coral (custom lifestyle/weather slots + Rain + Stress)
    face_hero_frost = render_watchface(
        theme_idx=8, is_aod=False,
        hour_str="10", min_str="07", sec_str="35", date_str="FRI, DEC 18",
        slot_top_arc={"kind": "floors", "progress": 0.80, "text": "8/10"},
        slot_bottom_wave={"kind": "calories", "progress": 0.74, "text": "1,850"},
        slot_chip_top={"kind": "intensity_min", "text": "125m"},
        slot_chip_mid={"kind": "stress", "text": "32"},
        slot_chip_bot={"kind": "recovery", "text": "14h"},
    )
    face_hero_berry = render_watchface(
        theme_idx=12, is_aod=False,
        hour_str="11", min_str="58", sec_str="36", date_str="FRI, DEC 25",
        batt=90, bb_val="88", hr_val="72", temp_val="21°",
        weather_kind="clear_day", steps=9420, step_goal=10000,
    )
    generate_hero_banner(
        faces["screenshot_05_theme4_lavender_mint.png"],
        face_hero_frost,
        face_hero_berry,
        os.path.join(OUT_DIR, "hero_1440x720.png"),
    )

    # Extra 11-weather monochrome overview sheet (Active vs AOD)
    generate_mono_weather_overview(weather_out_path)
