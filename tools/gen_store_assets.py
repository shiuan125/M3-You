#!/usr/bin/env python3
"""
Compose Garmin Connect IQ Store submission assets & README 15-theme overview sheet
100% from real Garmin Connect IQ Simulator captures (NO offline mock rendering).

Expected simulator captures inside --sim-dir:
  - theme_00_active.png .. theme_14_active.png  (All 15 preset themes #0-#14, circular clean captures)
  - theme_02_aod.png                            (Dedicated hollow wireframe AOD capture)
  - custom_theme05_lifestyle.png                (#5 Cornflower Coral: Precip / Notif / DualTime / SunEvent / Stress)
  - custom_theme06_fitness.png                  (#6 Butter Mint: IntensityMin / BodyBattery / Stress / MoveBar v6 / Calories)
  - custom_theme08_athlete.png                  (#8 Frost Blue: Battery / Distance / VO2Max / Recovery / Calories)

Outputs:
  - store_assets/cover_500x500.png                        (500x500 Store Cover, Theme #4 Lavender Mint)
  - store_assets/hero_1440x720.png                        (1440x720 Store Hero Banner: #8 Custom, #4 Main, #14 Mocha Cocoa)
  - store_assets/screenshot_01_theme0_lavender_mono.png   (454x454, Theme #0 Lavender Mono)
  - store_assets/screenshot_02_theme1_mint_lime.png       (454x454, Theme #1 Mint Lime)
  - store_assets/screenshot_03_theme2_warm_cream_coral.png(454x454, Theme #2 Warm Cream Coral)
  - store_assets/screenshot_04_theme3_sakura_lilac.png    (454x454, Theme #3 Sakura Lilac)
  - store_assets/screenshot_05_theme4_lavender_mint.png   (454x454, Theme #4 Lavender Mint)
  - store_assets/screenshot_06_theme5_cornflower_coral.png(454x454, Theme #5 Cornflower Coral + Custom Lifestyle)
  - store_assets/screenshot_07_theme6_butter_mint.png     (454x454, Theme #6 Butter Mint + Custom Fitness & Move Bar v6)
  - store_assets/screenshot_08_theme7_lime_periwinkle.png (454x454, Theme #7 Lime Periwinkle)
  - store_assets/screenshot_09_theme8_frost_blue.png      (454x454, Theme #8 Frost Blue + Custom Athlete Metrics)
  - store_assets/screenshot_10_aod_wireframe.png          (454x454, Dedicated Hollow Wireframe AOD Mode)
  - store_assets/screenshot_11_theme9_caramel_peach.png   (454x454, Theme #9 Caramel Peach)
  - store_assets/screenshot_12_theme10_cool_graphite.png  (454x454, Theme #10 Cool Graphite)
  - store_assets/screenshot_13_theme11_warm_stone.png     (454x454, Theme #11 Warm Stone)
  - store_assets/screenshot_14_theme12_berry_good.png     (454x454, Theme #12 Berry Berry Berry Good)
  - store_assets/screenshot_15_theme13_violet_gold.png    (454x454, Theme #13 Violet Gold)
  - store_assets/screenshot_16_theme14_mocha_cocoa.png    (454x454, Theme #14 Mocha Cocoa Fixed-Track Gradient)
  - docs/previews/themes_overview.png                     (All 15 Themes Real Simulator Capture Overview, 5x3 grid)
"""

import argparse
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

from font_resolver import (
    configure_cli_overrides,
    resolve_cjk_bold_font,
    resolve_cjk_regular_font,
    resolve_font,
    resolve_ui_bold_font,
    resolve_ui_regular_font,
)

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(BASE_DIR, "store_assets")
DOCS_PREVIEWS_DIR = os.path.join(BASE_DIR, "docs", "previews")
STORE_SHOT_SIZE = 454

# All 15 Fixed Preset Themes (#0..#14, displayed as #1..#15 in README & Store)
ALL_15_THEMES = [
    (0,  "Lavender Mono",          "薰衣草紫",         "screenshot_01_theme0_lavender_mono.png"),
    (1,  "Mint Lime",              "薄荷青檸綠",       "screenshot_02_theme1_mint_lime.png"),
    (2,  "Warm Cream Coral",       "暖奶油珊瑚橘",     "screenshot_03_theme2_warm_cream_coral.png"),
    (3,  "Sakura Lilac",           "櫻花粉丁香紫",     "screenshot_04_theme3_sakura_lilac.png"),
    (4,  "Lavender Mint",          "薰衣草薄荷",       "screenshot_05_theme4_lavender_mint.png"),
    (5,  "Cornflower Coral",       "矢車菊藍珊瑚橘",   "screenshot_06_theme5_cornflower_coral.png"),
    (6,  "Butter Mint",            "奶油黃薄荷綠",     "screenshot_07_theme6_butter_mint.png"),
    (7,  "Lime Periwinkle",        "萊姆黃綠長春花紫", "screenshot_08_theme7_lime_periwinkle.png"),
    (8,  "Frost Blue",             "冰霧藍",           "screenshot_09_theme8_frost_blue.png"),
    (9,  "Caramel Peach",          "焦糖蜜桃",         "screenshot_11_theme9_caramel_peach.png"),
    (10, "Cool Graphite",          "冷石墨灰",         "screenshot_12_theme10_cool_graphite.png"),
    (11, "Warm Stone",             "暖卵石灰",         "screenshot_13_theme11_warm_stone.png"),
    (12, "Berry Berry Berry Good", "非常莓好",         "screenshot_14_theme12_berry_good.png"),
    (13, "Violet Gold",            "紫羅蘭金",         "screenshot_15_theme13_violet_gold.png"),
    (14, "Mocha Cocoa",            "摩卡可可",         "screenshot_16_theme14_mocha_cocoa.png"),
]


def load_circular_capture(path: str, size: int = STORE_SHOT_SIZE) -> Image.Image:
    """Load a real simulator watch-face capture, resize cleanly, and apply crisp circular alpha mask."""
    if not os.path.isfile(path):
        raise FileNotFoundError(f"Missing real simulator capture: {path}")
    im = Image.open(path).convert("RGBA")
    if im.size != (size, size):
        im = im.resize((size, size), Image.Resampling.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    return out


def save_store_screenshot(face_rgba: Image.Image, out_path: str):
    """Save 454x454 RGB Connect IQ Store screenshot on pure black background."""
    shot = Image.new("RGB", face_rgba.size, (0, 0, 0))
    shot.paste(face_rgba, (0, 0), face_rgba)
    shot.save(out_path, "PNG", optimize=True)
    print(f"Saved Store Screenshot: {out_path} ({shot.width}x{shot.height})")


def wrap_in_bezel(face_img: Image.Image, target_size: int) -> Image.Image:
    """Wrap circular simulator capture in a sleek dark metallic watch bezel + soft drop shadow."""
    pad = int(target_size * 0.09)
    total = target_size + pad * 2
    out = Image.new("RGBA", (total, total), (0, 0, 0, 0))

    sh = Image.new("RGBA", (total, total), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((pad - 6, pad + 10, total - pad + 6, total - pad + 22), fill=(0, 0, 0, 155))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=18))
    out.alpha_composite(sh)

    bd = ImageDraw.Draw(out)
    bd.ellipse(
        (pad - 12, pad - 12, total - pad + 12, total - pad + 12),
        fill=(36, 38, 46, 255),
        outline=(88, 92, 108, 255),
        width=3,
    )
    bd.ellipse((pad - 4, pad - 4, total - pad + 4, total - pad + 4), fill=(10, 10, 14, 255))

    resized = face_img.resize((target_size, target_size), Image.Resampling.LANCZOS)
    out.alpha_composite(resized, (pad, pad))
    return out


def generate_cover_500(face_img: Image.Image, out_path: str):
    """Create 500x500 Connect IQ Store Cover Image from real simulator capture."""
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
    print(f"Saved Cover Image: {out_path} ({CW}x{CH})")


def generate_hero_banner(face_main: Image.Image, face_left: Image.Image, face_right: Image.Image, out_path: str):
    """Create 1440x720 Connect IQ Store Hero Banner (15 Expressive Themes + 5 Custom Data Slots + Hollow AOD)."""
    BW, BH = 1440, 720
    bg = Image.new("RGBA", (BW, BH), (13, 14, 21, 255))

    glow = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-120, -140, 620, 560), fill=(129, 175, 222, 46))
    gd.ellipse((860, -80, 1540, 560), fill=(185, 128, 96, 44))
    gd.ellipse((500, 310, 1180, 860), fill=(199, 180, 244, 34))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=95))
    bg.alpha_composite(glow)

    title_ttf = resolve_font(
        ["GoogleSansFlex-Bubble.ttf"],
        role="Hero Title (Google Sans Flex)",
        source_hint="tools/fonts/GoogleSansFlex-Bubble.ttf (Google Fonts)",
        allow_global_override=False,
    )
    title_font = ImageFont.truetype(title_ttf, 96)
    sub_font = ImageFont.truetype(resolve_ui_regular_font(), 23)
    pill_font = ImageFont.truetype(resolve_ui_bold_font(), 19)

    d = ImageDraw.Draw(bg)
    d.text((66, 142), "M3", fill=(244, 242, 252, 255), font=title_font)
    d.text((66, 238), "You", fill=(199, 180, 244, 255), font=title_font)

    d.text((68, 372), "15 Expressive Themes · 5 Custom Data Slots", fill=(214, 218, 232, 255), font=sub_font)
    d.text((68, 412), "8 Holiday Eggs · On-Watch Menu · Hollow AOD", fill=(168, 175, 194, 255), font=sub_font)

    chips = [
        ("15 Color Themes", (44, 34, 68, 255), (211, 182, 248, 255)),
        ("5 Custom Slots",  (24, 42, 66, 255), (166, 201, 236, 255)),
        ("Wireframe AOD",   (24, 48, 36, 255), (165, 236, 191, 255)),
    ]
    cx_p = 68
    for label, bg_c, fg_c in chips:
        tw = int(d.textlength(label, font=pill_font))
        pw = tw + 30
        d.rounded_rectangle((cx_p, 488, cx_p + pw, 534), radius=23, fill=bg_c)
        d.text((cx_p + pw // 2, 511), label, fill=fg_c, font=pill_font, anchor="mm")
        cx_p += pw + 12

    w_left = wrap_in_bezel(face_left, 320)
    w_right = wrap_in_bezel(face_right, 320)
    w_main = wrap_in_bezel(face_main, 430)

    bg.alpha_composite(w_left, (585, 190))
    bg.alpha_composite(w_right, (1025, 190))
    bg.alpha_composite(w_main, (758, 108))

    bg.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Saved Hero Banner: {out_path} ({BW}x{BH})")


def generate_themes_15_overview(sim_dir: str, out_path: str):
    """Compose 5x3 high-res overview sheet of all 15 themes (#1-#15) from real simulator captures."""
    cols, rows = 5, 3
    face_sz = 270
    card_w, card_h = 310, 358
    pad_x, pad_y = 22, 22
    header_h = 98

    sheet_w = cols * card_w + (cols + 1) * pad_x
    sheet_h = header_h + rows * card_h + (rows + 1) * pad_y

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (14, 15, 21, 255))
    sd = ImageDraw.Draw(sheet)

    zh_bold = resolve_cjk_bold_font()
    zh_reg = resolve_cjk_regular_font()
    en_bold = resolve_ui_bold_font()

    f_title = ImageFont.truetype(zh_bold, 32)
    f_sub = ImageFont.truetype(zh_reg, 17)
    f_zh = ImageFont.truetype(zh_bold, 20)
    f_en = ImageFont.truetype(en_bold, 14)

    sd.text(
        (sheet_w // 2, 36),
        "M3 You — 15 套 Material 3 主題配色實拍總覽（#1–#15）",
        font=f_title,
        fill=(242, 244, 252, 255),
        anchor="mm",
    )
    sd.text(
        (sheet_w // 2, 72),
        "100% Garmin Connect IQ 模擬器（vívoactive 6 · 390×390）最新 .prg 真實渲染截圖 · 含 #15 摩卡可可固定軌道漸層",
        font=f_sub,
        fill=(166, 174, 194, 255),
        anchor="mm",
    )

    for idx, en_name, zh_name, _ in ALL_15_THEMES:
        r = idx // cols
        c = idx % cols
        x0 = pad_x + c * (card_w + pad_x)
        y0 = header_h + pad_y + r * (card_h + pad_y)

        sd.rounded_rectangle(
            (x0, y0, x0 + card_w, y0 + card_h),
            radius=22,
            fill=(23, 25, 34, 255),
            outline=(48, 52, 68, 255),
            width=1,
        )

        face = load_circular_capture(os.path.join(sim_dir, f"theme_{idx:02d}_active.png"), size=face_sz)
        fx = x0 + (card_w - face_sz) // 2
        fy = y0 + 18
        # Subtle bezel ring
        sd.ellipse((fx - 4, fy - 4, fx + face_sz + 4, fy + face_sz + 4), fill=(10, 10, 14, 255), outline=(66, 70, 86, 255), width=2)
        sheet.alpha_composite(face, (fx, fy))

        sd.text(
            (x0 + card_w // 2, y0 + 312),
            f"#{idx + 1} {zh_name}",
            font=f_zh,
            fill=(240, 242, 250, 255),
            anchor="mm",
        )
        sd.text(
            (x0 + card_w // 2, y0 + 338),
            en_name,
            font=f_en,
            fill=(152, 160, 182, 255),
            anchor="mm",
        )

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sheet.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Saved 15-Theme Overview: {out_path} ({sheet_w}x{sheet_h})")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Compose M3 You Connect IQ Store assets from real simulator captures")
    parser.add_argument(
        "--sim-dir",
        type=str,
        required=True,
        help="Directory containing real simulator captures (theme_00_active.png .. theme_14_active.png, theme_02_aod.png, custom_*.png)",
    )
    parser.add_argument("--font", type=str, default=None, help="Explicit font file override (or set M3_FONT_PATH)")
    parser.add_argument("--font-dir", action="append", default=None, help="Additional font search directory (or set M3_FONT_DIR)")
    args = parser.parse_args()
    configure_cli_overrides(font_path=args.font, font_dirs=args.font_dir)

    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(DOCS_PREVIEWS_DIR, exist_ok=True)

    # Custom data-field override map for Store screenshots #6, #7, #9
    custom_overrides = {
        5: "custom_theme05_lifestyle.png",
        6: "custom_theme06_fitness.png",
        8: "custom_theme08_athlete.png",
    }

    faces_by_idx = {}
    for idx, _, _, out_fname in ALL_15_THEMES:
        src_name = custom_overrides.get(idx, f"theme_{idx:02d}_active.png")
        face = load_circular_capture(os.path.join(args.sim_dir, src_name), size=STORE_SHOT_SIZE)
        faces_by_idx[idx] = face
        save_store_screenshot(face, os.path.join(OUT_DIR, out_fname))

    # Dedicated Hollow Wireframe AOD screenshot (screenshot_10_aod_wireframe.png)
    face_aod = load_circular_capture(os.path.join(args.sim_dir, "theme_02_aod.png"), size=STORE_SHOT_SIZE)
    save_store_screenshot(face_aod, os.path.join(OUT_DIR, "screenshot_10_aod_wireframe.png"))

    # Cover 500x500: Theme #4 Lavender Mint real capture
    generate_cover_500(faces_by_idx[4], os.path.join(OUT_DIR, "cover_500x500.png"))

    # Hero Banner 1440x720:
    #   Left  = Theme #8 Frost Blue (Diagonal Black-Groove + Custom Athlete Metrics)
    #   Main  = Theme #4 Lavender Mint (Signature Default 5 Slots)
    #   Right = Theme #14 Mocha Cocoa (Latest 15th Theme with Fixed-Track Gradient)
    generate_hero_banner(
        faces_by_idx[4],
        faces_by_idx[8],
        faces_by_idx[14],
        os.path.join(OUT_DIR, "hero_1440x720.png"),
    )

    # All 15 Themes Real Simulator Overview for README.md
    generate_themes_15_overview(args.sim_dir, os.path.join(DOCS_PREVIEWS_DIR, "themes_overview.png"))
