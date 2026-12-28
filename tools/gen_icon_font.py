#!/usr/bin/env python3
"""
Generate monochrome geometric Icon BMFonts for Material UI 3 (M3 You) Garmin Watch Face.
Outputs AngelCode BMFont (.fnt + 8-bit grayscale .png) compatible with Connect IQ SDK 9.3.0
and dc.setColor(fgColor, Graphics.COLOR_TRANSPARENT) across all 15 themes & AOD mode.

Two size tiers are generated per target resolution (390x390 vivoactive6, 416x416 fr265 & 454x454 venu3):
  - icons_md.fnt : Standard chip & bottom-wave icons
  - icons_sm.fnt : Compact top-arc & narrow-pill icons

Dynamic battery icons (drawCurvedBatteryIcon, drawHorizontalBatteryIcon) and
dynamically-rotated bottom-arc footprints (drawRotatedFootprintsIcon) remain vector in FieldIcons.mc.
All 33 static monochrome icons (22 data fields + 11 day/night weather icons) x 2 modes (Active solid + AOD wireframe)
= 66 glyphs are baked into each Icon BMFont atlas.
"""

import argparse
import math
import os
import sys
import numpy as np
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# -----------------------------------------------------------------------------
# Character Mapping Table (must stay in exact sync with source/FieldIcons.mc)
# Pure printable ASCII excluding space, quote ("), backslash (\), and XML specials
# -----------------------------------------------------------------------------
# 22 static non-weather field icons (index 0..21)
FIELD_NAMES = [
    "STEPS",          # 0  : A / a
    "BODY_BATTERY",   # 1  : B / b
    "STRESS",         # 2  : C / c
    "INTENSITY_MIN",  # 3  : D / d
    "PRECIP_CHANCE",  # 4  : E / e
    "HUMIDITY",       # 5  : F / f
    "UV_INDEX",       # 6  : G / g
    "MOVE_BAR",       # 7  : H / h  (v6 finalized: swivel chair + rising stepping figure, no clock)
    "CALORIES",       # 8  : I / i
    "FLOORS",         # 9  : J / j
    "HEART_RATE",     # 10 : K / k
    "FEELS_LIKE",     # 11 : L / l
    "DISTANCE",       # 12 : M / m
    "NOTIFICATIONS",  # 13 : N / n
    "SUN_RISE",       # 14 : O / o
    "SUN_SET",        # 15 : P / p
    "RESPIRATION",    # 16 : Q / q
    "RECOVERY_TIME",  # 17 : R / r
    "DUAL_TIME",      # 18 : S / s
    "RESTING_HR",     # 19 : T / t
    "VO2_MAX",        # 20 : U / u
    "BATTERY_DAYS",   # 21 : W / @
]

# 11 monochrome geometric weather icons (index 0..10, matching DataFields.WX_*)
WX_NAMES = [
    "WX_CLEAR_DAY",      # 0  : 0 / v
    "WX_CLEAR_NIGHT",    # 1  : 1 / w
    "WX_PCLOUDY_DAY",    # 2  : 2 / x
    "WX_PCLOUDY_NIGHT",  # 3  : 3 / y
    "WX_CLOUDY",         # 4  : 4 / z
    "WX_SHOWER",         # 5  : 5 / !
    "WX_RAIN",           # 6  : 6 / #
    "WX_TSTORM",         # 7  : 7 / $
    "WX_SNOW",           # 8  : 8 / %
    "WX_FOG",            # 9  : 9 / +
    "WX_WINDY",          # 10 : V / *
]

ACTIVE_FIELD_CHARS = "ABCDEFGHIJKLMNOPQRSTUW"
AOD_FIELD_CHARS    = "abcdefghijklmnopqrstu@"
ACTIVE_WX_CHARS    = "0123456789V"
AOD_WX_CHARS       = "vwxyz!#$%+*"

# -----------------------------------------------------------------------------
# Exact Normalized Geometry Tables (ported 1:1 from source/FieldIcons.mc)
# -----------------------------------------------------------------------------
SOLE_U = [0.00, 0.20, 0.32, 0.34, 0.30, 0.24, 0.19, -0.19, -0.24, -0.30, -0.34, -0.32, -0.20]
SOLE_V = [-0.84, -0.80, -0.62, -0.36, -0.06, 0.14, 0.18, 0.18, 0.14, -0.06, -0.36, -0.62, -0.80]
HEEL_U = [-0.20, 0.20, 0.24, 0.24, 0.19, 0.08, -0.08, -0.19, -0.24, -0.24]
HEEL_V = [0.36, 0.36, 0.42, 0.58, 0.74, 0.82, 0.82, 0.74, 0.58, 0.42]

BB_BODY_U = [-0.54, -0.44, -0.14, 0.04, 0.22, 0.52, 0.62, 0.30, 0.26, -0.18, -0.22]
BB_BODY_V = [0.04, -0.06, 0.34, 0.38, 0.34, -0.06, 0.04, 0.46, 0.96, 0.96, 0.46]
BB_ARC_STARTS = [242.0, 210.0, 168.0, 112.0]
BB_ARC_ENDS   = [222.0, 180.0, 124.0,  36.0]
BB_ARC_RINS   = [0.86, 0.81, 0.75, 0.69]
BB_ARC_SEGS   = [6, 8, 10, 14]

STRESS_BODY_U = [-0.88, -0.84, -0.72, -0.50, -0.32, 0.00, 0.32, 0.50, 0.72, 0.84, 0.88]
STRESS_BODY_V = [0.90, 0.64, 0.42, 0.26, 0.22, 0.32, 0.22, 0.26, 0.42, 0.64, 0.90]
STRESS_BOLT_U = [0.16, -0.44, 0.04, -0.22, 0.46, -0.02]
STRESS_BOLT_V = [-0.74, 0.06, 0.06, 0.74, -0.10, -0.10]
STRESS_AOD_BOLT_U = [0.14, -0.28, 0.26, -0.14]
STRESS_AOD_BOLT_V = [-0.62, 0.02, 0.02, 0.62]

HEART_U = [
     0.000,  0.122,  0.275,  0.453,  0.634,  0.791,  0.902,  0.956,
     0.948,  0.910,  0.827,  0.707,  0.568,  0.426,  0.282,  0.141,
     0.000, -0.141, -0.282, -0.426, -0.568, -0.707, -0.827, -0.910,
    -0.948, -0.956, -0.902, -0.791, -0.634, -0.453, -0.275, -0.122,
]
HEART_V = [
    -0.595, -0.736, -0.833, -0.872, -0.841, -0.753, -0.605, -0.434,
    -0.243, -0.065,  0.094,  0.238,  0.369,  0.495,  0.616,  0.742,
     0.872,  0.742,  0.616,  0.495,  0.369,  0.238,  0.094, -0.065,
    -0.243, -0.434, -0.605, -0.753, -0.841, -0.872, -0.833, -0.736,
]


# -----------------------------------------------------------------------------
# Supersampled Drawing Primitives (4x SS grayscale mask: 255 = fg, 0 = transparent)
# -----------------------------------------------------------------------------
def _fill_circle(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill: int = 255):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill)


def _draw_circle(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, w: float, fill: int = 255):
    # Smooth thick ring using high-res polyline so stroke width is exact even at small radii
    segs = max(32, int(round(r * 2.5)))
    pts = []
    for i in range(segs + 1):
        a = (2.0 * math.pi * i) / segs
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    _draw_polyline(d, pts, w, fill=fill, closed=False, round_caps=False)


def _draw_seg(d: ImageDraw.ImageDraw, x0: float, y0: float, x1: float, y1: float, w: float, fill: int = 255, round_caps: bool = True):
    iw = max(1, int(round(w)))
    d.line([(x0, y0), (x1, y1)], fill=fill, width=iw)
    if round_caps and w >= 1.5:
        r = w * 0.5
        _fill_circle(d, x0, y0, r, fill=fill)
        _fill_circle(d, x1, y1, r, fill=fill)


def _draw_polyline(d: ImageDraw.ImageDraw, pts, w: float, fill: int = 255, closed: bool = False, round_caps: bool = True):
    n = len(pts)
    if n < 2:
        return
    end = n if closed else n - 1
    for i in range(end):
        a = pts[i]
        b = pts[(i + 1) % n]
        _draw_seg(d, a[0], a[1], b[0], b[1], w, fill=fill, round_caps=round_caps)


def _draw_math_arc(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, start_deg: float, end_deg: float, cw: bool, w: float, fill: int = 255, round_caps: bool = True):
    """Garmin math-angle arc (0=east, 90=north/up, CCW positive)."""
    if cw:
        span = (start_deg - end_deg) % 360.0
        if span == 0:
            span = 360.0
        segs = max(16, int(round(span / 4.0)))
        pts = []
        for i in range(segs + 1):
            deg = start_deg - span * (i / segs)
            rad = math.radians(deg)
            pts.append((cx + r * math.cos(rad), cy - r * math.sin(rad)))
    else:
        span = (end_deg - start_deg) % 360.0
        if span == 0:
            span = 360.0
        segs = max(16, int(round(span / 4.0)))
        pts = []
        for i in range(segs + 1):
            deg = start_deg + span * (i / segs)
            rad = math.radians(deg)
            pts.append((cx + r * math.cos(rad), cy - r * math.sin(rad)))
    _draw_polyline(d, pts, w, fill=fill, closed=False, round_caps=round_caps)


def _draw_arc_wedge(d: ImageDraw.ImageDraw, cx: float, cy: float, r_in: float, r_out: float, start_deg: float, end_deg: float, segs: int, fill: int = 255):
    poly = []
    for i in range(segs + 1):
        deg = start_deg + (end_deg - start_deg) * (i / segs)
        rad = math.radians(deg)
        poly.append((cx + r_out * math.cos(rad), cy - r_out * math.sin(rad)))
    for j in range(segs, -1, -1):
        deg = start_deg + (end_deg - start_deg) * (j / segs)
        rad = math.radians(deg)
        poly.append((cx + r_in * math.cos(rad), cy - r_in * math.sin(rad)))
    d.polygon(poly, fill=fill)


# -----------------------------------------------------------------------------
# Individual Icon Renderers (All coordinates centered at (cx, cy), scaled by sz)
# ss is the supersampling factor (4). Pen widths are specified in 1x px * ss.
# -----------------------------------------------------------------------------
def _aod_w(ss: int, thin: bool = True) -> float:
    # Crisp 1px wireframe in 1x space (1.28px before LANCZOS downscale avoids gaps on diagonals/arcs)
    return (1.28 if thin else 1.55) * ss


def _act_w(ss: int, base_px: float = 2.0) -> float:
    return base_px * ss


def draw_single_footprint(d, fx, fy, sz, tilt_rad, is_aod, ss):
    ca = math.cos(tilt_rad)
    sa = math.sin(tilt_rad)
    sole = [(fx + (u * sz) * ca - (v * sz) * sa, fy + (u * sz) * sa + (v * sz) * ca) for u, v in zip(SOLE_U, SOLE_V)]
    heel = [(fx + (u * sz) * ca - (v * sz) * sa, fy + (u * sz) * sa + (v * sz) * ca) for u, v in zip(HEEL_U, HEEL_V)]
    if not is_aod:
        d.polygon(sole, fill=255)
        d.polygon(heel, fill=255)
    else:
        w = _aod_w(ss, thin=True)
        _draw_polyline(d, sole, w, closed=True)
        _draw_polyline(d, heel, w, closed=True)


def draw_steps(d, cx, cy, sz, is_aod, ss):
    draw_single_footprint(d, cx - sz * 0.44, cy - sz * 0.14, sz, 0.1396, is_aod, ss)
    draw_single_footprint(d, cx + sz * 0.44, cy + sz * 0.16, sz, 0.2443, is_aod, ss)


def draw_body_battery(d, cx, cy, sz, is_aod, ss):
    r_out = sz
    if not is_aod:
        for s in range(4):
            _draw_arc_wedge(d, cx, cy, sz * BB_ARC_RINS[s], r_out, BB_ARC_STARTS[s], BB_ARC_ENDS[s], BB_ARC_SEGS[s])
    else:
        for s in range(4):
            r_mid = max(4.0 * ss, sz * (BB_ARC_RINS[s] + 1.0) * 0.5)
            w = _aod_w(ss, thin=(s < 2))
            _draw_math_arc(d, cx, cy, r_mid, BB_ARC_STARTS[s], BB_ARC_ENDS[s], cw=True, w=w)

    head_x = cx + 0.04 * sz
    head_y = cy + 0.07 * sz
    head_r = max(2.0 * ss, 0.20 * sz)
    if not is_aod:
        _fill_circle(d, head_x, head_y, head_r)
        poly = [(cx + u * sz, cy + v * sz) for u, v in zip(BB_BODY_U, BB_BODY_V)]
        d.polygon(poly, fill=255)
    else:
        w = _aod_w(ss, thin=True)
        _draw_circle(d, head_x, head_y, head_r, w)
        arm_pts = [
            (cx - 0.48 * sz, cy + 0.02 * sz),
            (cx - 0.16 * sz, cy + 0.42 * sz),
            (cx - 0.16 * sz, cy + 0.92 * sz),
            (cx + 0.24 * sz, cy + 0.92 * sz),
            (cx + 0.24 * sz, cy + 0.42 * sz),
            (cx + 0.56 * sz, cy + 0.02 * sz),
        ]
        _draw_polyline(d, arm_pts, w, closed=False)


def draw_stress(d, cx, cy, sz, is_aod, ss):
    head_x = cx
    head_y = cy - 0.34 * sz
    head_r = max(3.0 * ss, 0.50 * sz)
    body_poly = [(cx + u * sz, cy + v * sz) for u, v in zip(STRESS_BODY_U, STRESS_BODY_V)]

    if not is_aod:
        _fill_circle(d, head_x, head_y, head_r, fill=255)
        d.polygon(body_poly, fill=255)
        # Carve interior lightning bolt to transparent (0) so any theme chip bg shows through cleanly!
        bolt_poly = [(head_x + u * head_r, head_y + v * head_r) for u, v in zip(STRESS_BOLT_U, STRESS_BOLT_V)]
        d.polygon(bolt_poly, fill=0)
    else:
        w = _aod_w(ss, thin=True)
        _draw_circle(d, head_x, head_y, head_r, w)
        _draw_polyline(d, body_poly, w, closed=True)
        z_pts = [(head_x + u * head_r, head_y + v * head_r) for u, v in zip(STRESS_AOD_BOLT_U, STRESS_AOD_BOLT_V)]
        _draw_polyline(d, z_pts, w, closed=False)


def draw_intensity(d, cx, cy, sz, is_aod, ss):
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 2.0)
    dx = sz * 0.34
    for k in (-1, 1):
        ox = cx + dx * k * 0.65
        pts = [
            (ox - sz * 0.24, cy - sz * 0.62),
            (ox + sz * 0.34, cy),
            (ox - sz * 0.24, cy + sz * 0.62),
        ]
        _draw_polyline(d, pts, w, closed=False)


def draw_cloud(d, cx, cy, sz, is_aod, ss):
    if not is_aod:
        r_mid = sz * 0.42
        r_l = sz * 0.31
        r_r = sz * 0.28
        base_y = cy + sz * 0.26
        _fill_circle(d, cx - sz * 0.06, cy - sz * 0.10, r_mid)
        _fill_circle(d, cx - sz * 0.44, cy + sz * 0.04, r_l)
        _fill_circle(d, cx + sz * 0.40, cy + sz * 0.06, r_r)
        rx = cx - sz * 0.48
        rw = sz * 0.94
        rh = sz * 0.32
        ry = base_y - rh + sz * 0.08
        d.rounded_rectangle((rx, ry, rx + rw, ry + rh), radius=rh * 0.5, fill=255)
    else:
        c_pts = [
            (cx - sz * 0.52, cy + sz * 0.34),
            (cx + sz * 0.46, cy + sz * 0.34),
            (cx + sz * 0.66, cy + sz * 0.22),
            (cx + sz * 0.68, cy - sz * 0.02),
            (cx + sz * 0.50, cy - sz * 0.18),
            (cx + sz * 0.32, cy - sz * 0.18),
            (cx + sz * 0.20, cy - sz * 0.44),
            (cx - sz * 0.10, cy - sz * 0.50),
            (cx - sz * 0.36, cy - sz * 0.36),
            (cx - sz * 0.46, cy - sz * 0.14),
            (cx - sz * 0.68, cy - sz * 0.02),
            (cx - sz * 0.70, cy + sz * 0.20),
        ]
        _draw_polyline(d, c_pts, _aod_w(ss, thin=True), closed=True)


def draw_precip(d, cx, cy, sz, is_aod, ss):
    draw_cloud(d, cx, cy - sz * 0.20, sz * 0.82, is_aod, ss)
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    _draw_seg(d, cx - sz * 0.28, cy + sz * 0.34, cx - sz * 0.42, cy + sz * 0.78, w)
    _draw_seg(d, cx + sz * 0.22, cy + sz * 0.34, cx + sz * 0.08, cy + sz * 0.78, w)


def draw_droplet(d, cx, cy, sz, is_aod, ss):
    pts = [
        (cx,             cy - sz * 0.92),
        (cx + sz * 0.54, cy - sz * 0.04),
        (cx + sz * 0.68, cy + sz * 0.36),
        (cx + sz * 0.44, cy + sz * 0.78),
        (cx,             cy + sz * 0.90),
        (cx - sz * 0.44, cy + sz * 0.78),
        (cx - sz * 0.68, cy + sz * 0.36),
        (cx - sz * 0.54, cy - sz * 0.04),
    ]
    if not is_aod:
        d.polygon(pts, fill=255)
    else:
        _draw_polyline(d, pts, _aod_w(ss, thin=True), closed=True)


def draw_uv_sun(d, cx, cy, sz, is_aod, ss):
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    r_ring = max(3.0 * ss, sz * 0.48)
    _draw_circle(d, cx, cy, r_ring, w)
    if not is_aod:
        r_dot = max(1.8 * ss, sz * 0.20)
        _fill_circle(d, cx, cy, r_dot)
    r_in = sz * 0.74
    r_out = sz * 1.00
    for i in range(8):
        a = (math.pi * i) / 4.0
        ca, sa = math.cos(a), math.sin(a)
        _draw_seg(d, cx + r_in * ca, cy + r_in * sa, cx + r_out * ca, cy + r_out * sa, w)


def draw_move_bar(d, cx, cy, sz, is_aod, ss):
    """Exact v6 finalized Move Alert icon: left rounded swivel chair + T-base & center-right rising stepping figure (no clock)."""
    if not is_aod:
        chair_w = max(2.0 * ss, sz * 0.14)
        torso_w = max(2.2 * ss, sz * 0.16)
        arm_w   = max(1.8 * ss, sz * 0.12)
        thin_w  = max(1.35 * ss, sz * 0.10)
    else:
        chair_w = _aod_w(ss, thin=True)
        torso_w = _aod_w(ss, thin=True)
        arm_w   = _aod_w(ss, thin=True)
        thin_w  = _aod_w(ss, thin=True)
    caps = not is_aod

    # 1. Left swivel chair: tilted rounded L backrest/seat + T pedestal (centered & enlarged ~13%)
    ch_top_x, ch_top_y   = cx - sz * 0.84, cy - sz * 0.17
    ch_cor_x, ch_cor_y   = cx - sz * 0.70, cy + sz * 0.35
    ch_seat_x, ch_seat_y = cx - sz * 0.57, cy + sz * 0.44
    ch_end_x             = cx - sz * 0.06
    ch_mid_x             = cx - sz * 0.39
    ch_base_y            = cy + sz * 0.82
    _draw_seg(d, ch_top_x,  ch_top_y,  ch_cor_x,  ch_cor_y,  chair_w, round_caps=caps)
    _draw_seg(d, ch_cor_x,  ch_cor_y,  ch_seat_x, ch_seat_y, chair_w, round_caps=caps)
    _draw_seg(d, ch_seat_x, ch_seat_y, ch_end_x,  ch_seat_y, chair_w, round_caps=caps)
    _draw_seg(d, ch_mid_x,  ch_seat_y, ch_mid_x,  ch_base_y, thin_w,  round_caps=False)
    _draw_seg(d, cx - sz * 0.68, ch_base_y, cx - sz * 0.10, ch_base_y, thin_w, round_caps=caps)

    # 2. Center-right rising stepping figure (foot aligned with chair T-base)
    hx = cx + sz * 0.40
    hy = cy - sz * 0.68
    hr = max(2.2 * ss, sz * 0.20)
    if not is_aod:
        _fill_circle(d, hx, hy, hr)
    else:
        _draw_circle(d, hx, hy, hr, thin_w)

    sh_x, sh_y       = cx + sz * 0.31, cy - sz * 0.33
    l_elb_x, l_elb_y = cx - sz * 0.01, cy - sz * 0.19
    r_elb_x, r_elb_y = cx + sz * 0.56, cy - sz * 0.08
    _draw_seg(d, sh_x, sh_y, l_elb_x, l_elb_y, arm_w, round_caps=caps)
    _draw_seg(d, l_elb_x, l_elb_y, cx - sz * 0.18, cy + sz * 0.06, arm_w, round_caps=caps)
    _draw_seg(d, sh_x, sh_y, r_elb_x, r_elb_y, arm_w, round_caps=caps)
    _draw_seg(d, r_elb_x, r_elb_y, cx + sz * 0.85, cy + sz * 0.08, arm_w, round_caps=caps)

    hip_x, hip_y   = cx + sz * 0.20, cy + sz * 0.17
    knee_x, knee_y = cx + sz * 0.49, cy + sz * 0.44
    _draw_seg(d, sh_x, sh_y, hip_x, hip_y, torso_w, round_caps=caps)
    _draw_seg(d, hip_x, hip_y, knee_x, knee_y, torso_w, round_caps=caps)
    _draw_seg(d, knee_x, knee_y, cx + sz * 0.56, ch_base_y, torso_w, round_caps=caps)


def draw_flame(d, cx, cy, sz, is_aod, ss):
    pts = [
        (cx + sz * 0.08, cy - sz * 0.94),
        (cx + sz * 0.44, cy - sz * 0.34),
        (cx + sz * 0.70, cy + sz * 0.14),
        (cx + sz * 0.54, cy + sz * 0.68),
        (cx,             cy + sz * 0.92),
        (cx - sz * 0.54, cy + sz * 0.68),
        (cx - sz * 0.70, cy + sz * 0.14),
        (cx - sz * 0.44, cy - sz * 0.36),
        (cx - sz * 0.18, cy - sz * 0.10),
    ]
    if not is_aod:
        d.polygon(pts, fill=255)
    else:
        _draw_polyline(d, pts, _aod_w(ss, thin=True), closed=True)


def draw_floors(d, cx, cy, sz, is_aod, ss):
    pts = [
        (cx - sz * 0.80, cy + sz * 0.72),
        (cx - sz * 0.80, cy + sz * 0.24),
        (cx - sz * 0.26, cy + sz * 0.24),
        (cx - sz * 0.26, cy - sz * 0.24),
        (cx + sz * 0.28, cy - sz * 0.24),
        (cx + sz * 0.28, cy - sz * 0.72),
        (cx + sz * 0.80, cy - sz * 0.72),
    ]
    if not is_aod:
        poly = pts + [(cx + sz * 0.80, cy + sz * 0.72)]
        d.polygon(poly, fill=255)
    else:
        _draw_polyline(d, pts, _aod_w(ss, thin=False), closed=False)


def draw_heart(d, cx, cy, sz, is_aod, ss):
    pts = [(cx + u * sz, cy + v * sz) for u, v in zip(HEART_U, HEART_V)]
    if not is_aod:
        d.polygon(pts, fill=255)
    else:
        _draw_polyline(d, pts, _aod_w(ss, thin=False), closed=True)


def draw_thermometer(d, cx, cy, sz, is_aod, ss):
    bulb_y = cy + sz * 0.48
    bulb_r = max(2.8 * ss, sz * 0.36)
    stem_w = max(2.8 * ss, sz * 0.32)
    top_y = cy - sz * 0.84
    if not is_aod:
        d.rounded_rectangle((cx - stem_w * 0.5, top_y, cx + stem_w * 0.5, bulb_y), radius=stem_w * 0.5, fill=255)
        _fill_circle(d, cx, bulb_y, bulb_r)
    else:
        w = _aod_w(ss, thin=True)
        d.rounded_rectangle((cx - stem_w * 0.5, top_y, cx + stem_w * 0.5, bulb_y), radius=stem_w * 0.5, outline=255, width=max(1, int(round(w))))
        _draw_circle(d, cx, bulb_y, bulb_r, w)
    tick_w = _aod_w(ss, thin=True)
    tx0 = cx + stem_w * 0.5 + 2.0 * ss
    tx1 = tx0 + sz * 0.28
    _draw_seg(d, tx0, cy - sz * 0.46, tx1, cy - sz * 0.46, tick_w)
    _draw_seg(d, tx0, cy - sz * 0.14, tx1, cy - sz * 0.14, tick_w)


def draw_distance(d, cx, cy, sz, is_aod, ss):
    p0x, p0y = cx - sz * 0.62, cy + sz * 0.56
    p1x, p1y = cx + sz * 0.56, cy - sz * 0.56
    nr = max(2.0 * ss, sz * 0.24)
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    pts = [
        (p0x, p0y),
        (cx + sz * 0.18, cy + sz * 0.56),
        (cx - sz * 0.22, cy - sz * 0.56),
        (p1x, p1y),
    ]
    _draw_polyline(d, pts, w, closed=False)
    if not is_aod:
        _fill_circle(d, p0x, p0y, nr)
        _fill_circle(d, p1x, p1y, nr)
    else:
        _draw_circle(d, p0x, p0y, nr, w)
        _draw_circle(d, p1x, p1y, nr, w)


def draw_bell(d, cx, cy, sz, is_aod, ss):
    pts = [
        (cx,             cy - sz * 0.84),
        (cx + sz * 0.44, cy - sz * 0.56),
        (cx + sz * 0.56, cy + sz * 0.14),
        (cx + sz * 0.78, cy + sz * 0.46),
        (cx - sz * 0.78, cy + sz * 0.46),
        (cx - sz * 0.56, cy + sz * 0.14),
        (cx - sz * 0.44, cy - sz * 0.56),
    ]
    if not is_aod:
        d.polygon(pts, fill=255)
        cl_r = max(1.8 * ss, sz * 0.22)
        _fill_circle(d, cx, cy + sz * 0.72, cl_r)
    else:
        w = _aod_w(ss, thin=True)
        _draw_polyline(d, pts, w, closed=True)
        _draw_circle(d, cx, cy + sz * 0.72, max(1.8 * ss, sz * 0.18), w)


def draw_sun_event(d, cx, cy, sz, is_sunrise, is_aod, ss):
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    hy = cy + sz * 0.34
    _draw_seg(d, cx - sz * 0.88, hy, cx + sz * 0.88, hy, w)
    sun_r = max(3.0 * ss, sz * 0.48)
    _draw_math_arc(d, cx, hy, sun_r, 0.0, 180.0, cw=False, w=w)

    top_y = cy - sz * 0.86
    bot_y = cy - sz * 0.34
    wing = sz * 0.26
    _draw_seg(d, cx, top_y, cx, bot_y, w)
    if is_sunrise:
        _draw_seg(d, cx - wing, top_y + wing, cx, top_y, w)
        _draw_seg(d, cx + wing, top_y + wing, cx, top_y, w)
    else:
        _draw_seg(d, cx - wing, bot_y - wing, cx, bot_y, w)
        _draw_seg(d, cx + wing, bot_y - wing, cx, bot_y, w)


def draw_respiration(d, cx, cy, sz, is_aod, ss):
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    _draw_seg(d, cx, cy - sz * 0.78, cx, cy - sz * 0.12, w)
    lr = max(2.8 * ss, sz * 0.42)
    ly = cy + sz * 0.24
    if not is_aod:
        _fill_circle(d, cx - sz * 0.42, ly, lr)
        _fill_circle(d, cx + sz * 0.42, ly, lr)
    else:
        _draw_circle(d, cx - sz * 0.42, ly, lr, w)
        _draw_circle(d, cx + sz * 0.42, ly, lr, w)


def draw_hourglass(d, cx, cy, sz, is_aod, ss):
    lx = cx - sz * 0.58
    rx = cx + sz * 0.58
    ty = cy - sz * 0.78
    by = cy + sz * 0.78
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    _draw_seg(d, lx, ty, rx, ty, w)
    _draw_seg(d, lx, by, rx, by, w)
    top_tri = [(lx, ty), (rx, ty), (cx, cy)]
    bot_tri = [(cx, cy), (rx, by), (lx, by)]
    if not is_aod:
        d.polygon(top_tri, fill=255)
        _draw_polyline(d, bot_tri, _act_w(ss, 1.8), closed=True)
    else:
        _draw_polyline(d, top_tri, w, closed=True)
        _draw_polyline(d, bot_tri, w, closed=True)


def draw_clock(d, cx, cy, sz, is_aod, ss):
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    r = max(4.0 * ss, sz * 0.82)
    _draw_circle(d, cx, cy, r, w)
    _draw_seg(d, cx, cy, cx, cy - sz * 0.48, w)
    _draw_seg(d, cx, cy, cx + sz * 0.40, cy + sz * 0.16, w)


def draw_resting_hr(d, cx, cy, sz, is_aod, ss):
    # Hollow heart + calm horizontal rest bar beneath
    pts = [(cx + u * sz * 0.86, (cy - sz * 0.08) + v * sz * 0.86) for u, v in zip(HEART_U, HEART_V)]
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.85)
    _draw_polyline(d, pts, w, closed=True)
    y = cy + sz * 0.84
    _draw_seg(d, cx - sz * 0.56, y, cx + sz * 0.56, y, w)


def draw_vo2(d, cx, cy, sz, is_aod, ss):
    w = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    cy_arc = cy + sz * 0.20
    r = max(4.0 * ss, sz * 0.78)
    _draw_math_arc(d, cx, cy_arc, r, 350.0, 190.0, cw=False, w=w)
    _draw_seg(d, cx, cy_arc, cx + sz * 0.44, cy - sz * 0.42, w)
    if not is_aod:
        _fill_circle(d, cx, cy_arc, 2.0 * ss)


def draw_battery_days(d, cx, cy, sz, is_aod, ss):
    """Fixed 50% half-full rounded horizontal battery + bottom-right mini calendar with transparent cutout seam."""
    is_sm = (sz / ss) < 12.0

    # 1. Main body: rounded horizontal battery placed slightly upper-left so positive nub stays fully visible
    bw = sz * 1.56
    bh = sz * 0.98
    bx0 = cx - sz * 0.94
    bx1 = bx0 + bw
    by0 = cy - sz * 0.78
    by1 = by0 + bh
    bcy = (by0 + by1) * 0.5
    b_cr = bh * 0.24

    frame_w = _aod_w(ss, thin=True) if is_aod else max(1.55 * ss, sz * 0.145)
    frame_iw = max(1, int(round(frame_w)))

    d.rounded_rectangle((bx0, by0, bx1, by1), radius=b_cr, outline=255, width=frame_iw)

    # Positive terminal nub on right side of battery (positioned cleanly above mini calendar)
    nub_w = max(1.65 * ss, sz * 0.17)
    nub_h = bh * 0.42
    nx0 = bx1 - 0.15 * ss
    nx1 = bx1 + nub_w
    ny0 = bcy - nub_h * 0.5
    ny1 = bcy + nub_h * 0.5
    if not is_aod:
        d.rounded_rectangle((nx0, ny0, nx1, ny1), radius=nub_w * 0.42, fill=255)
    else:
        # Clean 3-sided terminal nub bracket in AOD so it never merges into a thick blob
        nub_pts = [
            (bx1, ny0),
            (nx1, ny0),
            (nx1, ny1),
            (bx1, ny1),
        ]
        _draw_polyline(d, nub_pts, frame_w, closed=False, round_caps=False)

    # Fixed 50% half-full left charge block with clear inner padding from outer frame
    in_pad = (1.65 if is_aod else (1.28 if is_sm else 1.48)) * ss
    fx0 = bx0 + frame_w + in_pad * 0.65
    fy0 = by0 + frame_w + in_pad * 0.65
    fy1 = by1 - frame_w - in_pad * 0.65
    inner_mid_x = (bx0 + bx1) * 0.50
    fx1 = inner_mid_x

    if not is_aod:
        f_cr = max(0.8 * ss, (fy1 - fy0) * 0.22)
        if fx1 > fx0 + 1.0 * ss and fy1 > fy0 + 1.0 * ss:
            d.rounded_rectangle((fx0, fy0, fx1, fy1), radius=f_cr, fill=255)
    else:
        if is_sm:
            # At 24-26px, crisp 50% vertical divider + clean inner left tick so half-full reads immediately
            _draw_seg(d, inner_mid_x, by0 + frame_w * 0.5, inner_mid_x, by1 - frame_w * 0.5, frame_w, round_caps=False)
            tick_x = (bx0 + inner_mid_x) * 0.5
            _draw_seg(d, tick_x, by0 + frame_w + 1.15 * ss, tick_x, by1 - frame_w - 1.15 * ss, frame_w, round_caps=True)
        else:
            f_cr = max(0.8 * ss, (fy1 - fy0) * 0.18)
            if fx1 > fx0 + 1.5 * ss and fy1 > fy0 + 1.5 * ss:
                d.rounded_rectangle((fx0, fy0, fx1, fy1), radius=f_cr, outline=255, width=frame_iw)

    # 2. Bottom-right mini calendar with transparent cutout seam (fill=0)
    cal_w = sz * (0.80 if is_sm else 0.78)
    cal_h = sz * (0.76 if is_sm else 0.74)
    cal_x1 = cx + sz * 0.94
    cal_x0 = cal_x1 - cal_w
    cal_y1 = cy + sz * 0.84
    cal_y0 = cal_y1 - cal_h
    cal_cr = cal_h * 0.22

    # Twin top binder rings (kept cleanly below battery positive nub)
    ring_lx = cal_x0 + cal_w * 0.28
    ring_rx = cal_x0 + cal_w * 0.72
    ring_top = cal_y0 - sz * (0.13 if is_sm else 0.12)
    ring_bot = cal_y0 + sz * 0.08
    ring_w = _aod_w(ss, thin=True) if is_aod else max(1.30 * ss, sz * 0.115)

    # Transparent cutout seam around calendar body & top rings (alpha=0)
    cut = (1.25 if is_aod else (1.25 if is_sm else 1.45)) * ss
    d.rounded_rectangle(
        (cal_x0 - cut, cal_y0 - cut, cal_x1 + cut, cal_y1 + cut),
        radius=cal_cr + cut * 0.75,
        fill=0,
    )
    ring_cut_w = ring_w + cut * 1.65
    _draw_seg(d, ring_lx, ring_top - cut * 0.30, ring_lx, ring_bot, ring_cut_w, fill=0, round_caps=True)
    _draw_seg(d, ring_rx, ring_top - cut * 0.30, ring_rx, ring_bot, ring_cut_w, fill=0, round_caps=True)

    # Draw mini calendar
    cal_stroke = _aod_w(ss, thin=True) if is_aod else max(1.30 * ss, sz * 0.115)
    cal_iw = max(1, int(round(cal_stroke)))

    # Outer rounded frame
    d.rounded_rectangle((cal_x0, cal_y0, cal_x1, cal_y1), radius=cal_cr, outline=255, width=cal_iw)

    # Top header bar / line
    hdr_y = cal_y0 + cal_h * (0.35 if is_sm else 0.33)
    if not is_aod:
        # Solid header band across top of calendar
        d.rounded_rectangle((cal_x0, cal_y0, cal_x1, hdr_y), radius=cal_cr, fill=255)
        # Square off bottom edge of header band inside calendar frame
        d.rectangle((cal_x0 + cal_stroke * 0.5, cal_y0 + cal_cr * 0.6, cal_x1 - cal_stroke * 0.5, hdr_y), fill=255)
        # On IconsMd (36/38/42px), add two clean minimal date dots inside bottom hollow area; keep IconsSm pure hollow
        if not is_sm:
            dot_y = (hdr_y + (cal_y1 - cal_stroke)) * 0.52
            dot_r = max(0.85 * ss, sz * 0.068)
            _fill_circle(d, cal_x0 + cal_w * 0.34, dot_y, dot_r)
            _fill_circle(d, cal_x0 + cal_w * 0.66, dot_y, dot_r)
    else:
        _draw_seg(d, cal_x0 + cal_stroke * 0.5, hdr_y, cal_x1 - cal_stroke * 0.5, hdr_y, cal_stroke, round_caps=False)

    # Top twin binder rings
    _draw_seg(d, ring_lx, ring_top, ring_lx, ring_bot, ring_w, round_caps=True)
    _draw_seg(d, ring_rx, ring_top, ring_rx, ring_bot, ring_w, round_caps=True)


# -----------------------------------------------------------------------------
# 11 Monochrome Geometric Weather Icons
# -----------------------------------------------------------------------------
def draw_bolt(d, cx, cy, sz, is_aod, ss):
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
        d.polygon(pts, fill=255)
    else:
        _draw_polyline(d, pts, _aod_w(ss, thin=True), closed=True)


def draw_sun(d, cx, cy, sz, is_aod, ss, thin_ray=False):
    core_r = max(2.6 * ss, sz * (0.42 if is_aod else 0.48))
    w = _aod_w(ss, thin=True) if (is_aod or thin_ray) else _act_w(ss, 1.9)
    if not is_aod:
        _fill_circle(d, cx, cy, core_r)
    else:
        _draw_circle(d, cx, cy, core_r, w)
    r_in = sz * (0.70 if is_aod else 0.74)
    r_out = sz * 1.00
    for i in range(8):
        a = (math.pi * i) / 4.0
        ca, sa = math.cos(a), math.sin(a)
        _draw_seg(d, cx + r_in * ca, cy + r_in * sa, cx + r_out * ca, cy + r_out * sa, w)


def draw_moon(d, cx, cy, sz, is_aod, ss):
    r_out = sz * 0.90
    r_in = r_out * 0.994
    ox = cx + r_out * 0.868
    oy = cy - r_out * 0.885
    out_segs = 24
    in_segs = 16
    pts = []
    start_out, end_out = 96.9, 354.2
    for i in range(out_segs + 1):
        deg = start_out + (end_out - start_out) * (i / out_segs)
        rad = math.radians(deg)
        pts.append((cx + r_out * math.cos(rad), cy - r_out * math.sin(rad)))
    start_in, end_in = 277.3, 173.8
    for j in range(1, in_segs + 1):
        deg = start_in + (end_in - start_in) * (j / in_segs)
        rad = math.radians(deg)
        pts.append((ox + r_in * math.cos(rad), oy - r_in * math.sin(rad)))
    if not is_aod:
        d.polygon(pts, fill=255)
    else:
        _draw_polyline(d, pts, _aod_w(ss, thin=False), closed=True)


def draw_night_cloud_overlay(d, cx, cy, sz, is_aod, ss):
    r_out = sz * 0.90
    x_l = cx + r_out * 0.02
    y_l = cy + r_out * 0.45
    r_l = r_out * 0.43
    x_r = cx + r_out * 0.60
    y_r = cy + r_out * 0.60
    r_r = r_out * 0.28
    bot_y = y_l + r_l

    # Transparent cutout seam (fill=0) so theme chip bg / AOD black naturally shows through!
    cut = (1.5 if is_aod else 1.85) * ss
    _fill_circle(d, x_l, y_l, r_l + cut, fill=0)
    _fill_circle(d, x_r, y_r, r_r + cut, fill=0)
    d.rectangle((x_l, y_r - cut, x_r, bot_y + cut), fill=0)

    if not is_aod:
        _fill_circle(d, x_l, y_l, r_l, fill=255)
        _fill_circle(d, x_r, y_r, r_r, fill=255)
        d.rectangle((x_l, y_r, x_r, y_r + r_r), fill=255)
    else:
        seg_l, seg_r = 16, 12
        pts = []
        for i in range(seg_l + 1):
            deg = 10.9 + (270.0 - 10.9) * (i / seg_l)
            rad = math.radians(deg)
            pts.append((x_l + r_l * math.cos(rad), y_l - r_l * math.sin(rad)))
        for j in range(seg_r + 1):
            deg = 270.0 + (484.29 - 270.0) * (j / seg_r)
            rad = math.radians(deg)
            pts.append((x_r + r_r * math.cos(rad), y_r - r_r * math.sin(rad)))
        _draw_polyline(d, pts, _aod_w(ss, thin=False), closed=True)


def draw_weather(d, cx, cy, sz, wx_idx, is_aod, ss):
    w_rain = _aod_w(ss, thin=True) if is_aod else _act_w(ss, 1.9)
    if wx_idx == 0:  # WX_CLEAR_DAY
        draw_sun(d, cx, cy, sz, is_aod, ss)
    elif wx_idx == 1:  # WX_CLEAR_NIGHT
        draw_moon(d, cx, cy, sz * 0.94, is_aod, ss)
    elif wx_idx == 2:  # WX_PCLOUDY_DAY
        draw_sun(d, cx + sz * 0.30, cy - sz * 0.28, sz * 0.56, is_aod, ss, thin_ray=True)
        # Subtle cutout behind cloud so sun rays don't clash with cloud outline in AOD
        if is_aod:
            draw_cloud(d, cx - sz * 0.14, cy + sz * 0.22, sz * 0.78, False, ss)
            # Clear interior of cloud in AOD by re-drawing smaller? Better: fill=0 behind cloud polygon
            c_sz = sz * 0.78
            ccx, ccy = cx - sz * 0.14, cy + sz * 0.22
            c_pts = [
                (ccx - c_sz * 0.52, ccy + c_sz * 0.34),
                (ccx + c_sz * 0.46, ccy + c_sz * 0.34),
                (ccx + c_sz * 0.66, ccy + c_sz * 0.22),
                (ccx + c_sz * 0.68, ccy - c_sz * 0.02),
                (ccx + c_sz * 0.50, ccy - c_sz * 0.18),
                (ccx + c_sz * 0.32, ccy - c_sz * 0.18),
                (ccx + c_sz * 0.20, ccy - c_sz * 0.44),
                (ccx - c_sz * 0.10, ccy - c_sz * 0.50),
                (ccx - c_sz * 0.36, ccy - c_sz * 0.36),
                (ccx - c_sz * 0.46, ccy - c_sz * 0.14),
                (ccx - c_sz * 0.68, ccy - c_sz * 0.02),
                (ccx - c_sz * 0.70, ccy + c_sz * 0.20),
            ]
            d.polygon(c_pts, fill=0)
        draw_cloud(d, cx - sz * 0.14, cy + sz * 0.22, sz * 0.78, is_aod, ss)
    elif wx_idx == 3:  # WX_PCLOUDY_NIGHT
        draw_moon(d, cx - sz * 0.03, cy - sz * 0.04, sz * 0.92, is_aod, ss)
        draw_night_cloud_overlay(d, cx, cy, sz * 0.92, is_aod, ss)
    elif wx_idx == 4:  # WX_CLOUDY
        draw_cloud(d, cx, cy + sz * 0.08, sz * 0.98, is_aod, ss)
    elif wx_idx == 5:  # WX_SHOWER
        draw_cloud(d, cx, cy - sz * 0.22, sz * 0.86, is_aod, ss)
        _draw_seg(d, cx - sz * 0.24, cy + sz * 0.34, cx - sz * 0.38, cy + sz * 0.78, w_rain)
        _draw_seg(d, cx + sz * 0.22, cy + sz * 0.34, cx + sz * 0.08, cy + sz * 0.78, w_rain)
    elif wx_idx == 6:  # WX_RAIN
        draw_cloud(d, cx, cy - sz * 0.26, sz * 0.86, is_aod, ss)
        _draw_seg(d, cx - sz * 0.42, cy + sz * 0.30, cx - sz * 0.58, cy + sz * 0.84, w_rain)
        _draw_seg(d, cx,             cy + sz * 0.30, cx - sz * 0.16, cy + sz * 0.84, w_rain)
        _draw_seg(d, cx + sz * 0.42, cy + sz * 0.30, cx + sz * 0.26, cy + sz * 0.84, w_rain)
    elif wx_idx == 7:  # WX_TSTORM
        draw_cloud(d, cx, cy - sz * 0.28, sz * 0.86, is_aod, ss)
        draw_bolt(d, cx, cy + sz * 0.54, sz * 0.42, is_aod, ss)
    elif wx_idx == 8:  # WX_SNOW
        draw_cloud(d, cx, cy - sz * 0.24, sz * 0.86, is_aod, ss)
        dr = max(1.6 * ss, sz * 0.14)
        _fill_circle(d, cx - sz * 0.44, cy + sz * 0.54, dr)
        _fill_circle(d, cx,             cy + sz * 0.74, dr)
        _fill_circle(d, cx + sz * 0.44, cy + sz * 0.54, dr)
    elif wx_idx == 9:  # WX_FOG
        draw_cloud(d, cx, cy - sz * 0.28, sz * 0.82, is_aod, ss)
        _draw_seg(d, cx - sz * 0.68, cy + sz * 0.32, cx + sz * 0.68, cy + sz * 0.32, w_rain)
        _draw_seg(d, cx - sz * 0.52, cy + sz * 0.62, cx + sz * 0.52, cy + sz * 0.62, w_rain)
        _draw_seg(d, cx - sz * 0.34, cy + sz * 0.90, cx + sz * 0.34, cy + sz * 0.90, w_rain)
    else:  # 10: WX_WINDY
        y1 = cy - sz * 0.34
        y2 = cy + sz * 0.06
        y3 = cy + sz * 0.46
        _draw_seg(d, cx - sz * 0.72, y1, cx + sz * 0.42, y1, w_rain)
        _draw_math_arc(d, cx + sz * 0.42, y1 - sz * 0.20, sz * 0.20, 270.0, 90.0, cw=False, w=w_rain)
        _draw_seg(d, cx - sz * 0.84, y2, cx + sz * 0.68, y2, w_rain)
        _draw_seg(d, cx - sz * 0.56, y3, cx + sz * 0.34, y3, w_rain)
        _draw_math_arc(d, cx + sz * 0.34, y3 + sz * 0.18, sz * 0.18, 90.0, 270.0, cw=True, w=w_rain)


def render_icon_glyph(kind: str, idx: int, sz_1x: float, cell_px: int, is_aod: bool) -> Image.Image:
    ss = 4
    dim = cell_px * ss
    img = Image.new("L", (dim, dim), 0)
    d = ImageDraw.Draw(img)
    cx = dim * 0.5
    cy = dim * 0.5
    sz = sz_1x * ss

    if kind == "field":
        if idx == 0:
            draw_steps(d, cx, cy, sz, is_aod, ss)
        elif idx == 1:
            draw_body_battery(d, cx, cy, sz, is_aod, ss)
        elif idx == 2:
            draw_stress(d, cx, cy, sz, is_aod, ss)
        elif idx == 3:
            draw_intensity(d, cx, cy, sz, is_aod, ss)
        elif idx == 4:
            draw_precip(d, cx, cy, sz, is_aod, ss)
        elif idx == 5:
            draw_droplet(d, cx, cy, sz, is_aod, ss)
        elif idx == 6:
            draw_uv_sun(d, cx, cy, sz, is_aod, ss)
        elif idx == 7:
            draw_move_bar(d, cx, cy, sz, is_aod, ss)
        elif idx == 8:
            draw_flame(d, cx, cy, sz, is_aod, ss)
        elif idx == 9:
            draw_floors(d, cx, cy, sz, is_aod, ss)
        elif idx == 10:
            draw_heart(d, cx, cy, sz, is_aod, ss)
        elif idx == 11:
            draw_thermometer(d, cx, cy, sz, is_aod, ss)
        elif idx == 12:
            draw_distance(d, cx, cy, sz, is_aod, ss)
        elif idx == 13:
            draw_bell(d, cx, cy, sz, is_aod, ss)
        elif idx == 14:
            draw_sun_event(d, cx, cy, sz, True, is_aod, ss)
        elif idx == 15:
            draw_sun_event(d, cx, cy, sz, False, is_aod, ss)
        elif idx == 16:
            draw_respiration(d, cx, cy, sz, is_aod, ss)
        elif idx == 17:
            draw_hourglass(d, cx, cy, sz, is_aod, ss)
        elif idx == 18:
            draw_clock(d, cx, cy, sz, is_aod, ss)
        elif idx == 19:
            draw_resting_hr(d, cx, cy, sz, is_aod, ss)
        elif idx == 20:
            draw_vo2(d, cx, cy, sz, is_aod, ss)
        elif idx == 21:
            draw_battery_days(d, cx, cy, sz, is_aod, ss)
    else:
        draw_weather(d, cx, cy, sz, idx, is_aod, ss)

    out = img.resize((cell_px, cell_px), Image.Resampling.LANCZOS)
    if is_aod:
        # Gentle contrast lift for 1px anti-aliased AOD wireframes so thin strokes stay crisp & unbroken
        arr = np.asarray(out, dtype=np.float32) / 255.0
        arr = np.where(arr > 0.04, np.power(arr, 0.78), 0.0)
        out = Image.fromarray(np.clip(np.round(arr * 255.0), 0, 255).astype(np.uint8), mode="L")
    return out


def generate_icon_font(
    out_dir: str,
    font_name: str,
    sz_std: float,
    sz_bb_stress: float,
    cell_px: int,
):
    """
    Generate an 8-column BMFont atlas (.fnt + _0.png) containing all 66 icon glyphs.
    Every glyph is centered in its exact (cell_px x cell_px) cell with lineHeight=cell_px,
    so dc.drawText(cx, cy, font, ch, TEXT_JUSTIFY_CENTER | TEXT_JUSTIFY_VCENTER)
    places the icon center at (cx, cy) with 0.0px offset.
    """
    os.makedirs(out_dir, exist_ok=True)
    glyph_entries = []

    for i in range(len(FIELD_NAMES)):
        sz = sz_bb_stress if i in (1, 2) else sz_std
        glyph_entries.append((ACTIVE_FIELD_CHARS[i], render_icon_glyph("field", i, sz, cell_px, False)))
    for i in range(len(WX_NAMES)):
        glyph_entries.append((ACTIVE_WX_CHARS[i], render_icon_glyph("wx", i, sz_std, cell_px, False)))
    for i in range(len(FIELD_NAMES)):
        sz = sz_bb_stress if i in (1, 2) else sz_std
        glyph_entries.append((AOD_FIELD_CHARS[i], render_icon_glyph("field", i, sz, cell_px, True)))
    for i in range(len(WX_NAMES)):
        glyph_entries.append((AOD_WX_CHARS[i], render_icon_glyph("wx", i, sz_std, cell_px, True)))

    cols = 8
    rows = (len(glyph_entries) + cols - 1) // cols
    pad = 2
    atlas_w = cols * (cell_px + pad) + pad
    atlas_h = rows * (cell_px + pad) + pad
    atlas = Image.new("L", (atlas_w, atlas_h), 0)

    lines = [
        f'info face="{font_name}" size={cell_px} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=2,2',
        f"common lineHeight={cell_px} base={cell_px} scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0",
        f'page id=0 file="{font_name}_0.png"',
        f"chars count={len(glyph_entries) + 1}",
        f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={cell_px // 2} page=0 chnl=15",
    ]

    for idx, (ch, gimg) in enumerate(glyph_entries):
        col = idx % cols
        row = idx // cols
        x = pad + col * (cell_px + pad)
        y = pad + row * (cell_px + pad)
        atlas.paste(gimg, (x, y))
        lines.append(
            f"char id={ord(ch)} x={x} y={y} width={cell_px} height={cell_px} "
            f"xoffset=0 yoffset=0 xadvance={cell_px} page=0 chnl=15"
        )

    png_path = os.path.join(out_dir, f"{font_name}_0.png")
    fnt_path = os.path.join(out_dir, f"{font_name}.fnt")
    atlas.save(png_path, "PNG")
    with open(fnt_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print(f"Generated {fnt_path} ({atlas_w}x{atlas_h}, cell={cell_px}px, glyphs={len(glyph_entries)})")
    return atlas


def generate_sheet_preview(out_path: str):
    """Render an inspection sheet showing 390px IconsMd + IconsSm (Active & AOD) with labels."""
    res_390 = os.path.join(BASE_DIR, "resources", "fonts")
    res_454 = os.path.join(BASE_DIR, "resources-round-454x454", "fonts")
    md_390 = Image.open(os.path.join(res_390, "icons_md_0.png")).convert("L")
    sm_390 = Image.open(os.path.join(res_390, "icons_sm_0.png")).convert("L")
    md_454 = Image.open(os.path.join(res_454, "icons_md_0.png")).convert("L")
    sm_454 = Image.open(os.path.join(res_454, "icons_sm_0.png")).convert("L")

    scale = 2
    panels = [
        ("390px IconsMd (2x, cell=36px, Active top / AOD bottom)", md_390),
        ("390px IconsSm (2x, cell=24px, Active top / AOD bottom)", sm_390),
        ("454px IconsMd (2x, cell=42px, Active top / AOD bottom)", md_454),
        ("454px IconsSm (2x, cell=26px, Active top / AOD bottom)", sm_454),
    ]

    margin = 20
    header_h = 26
    col_w = max(p[1].width * scale for p in panels) + margin * 2
    row_h_top = max(panels[0][1].height, panels[1][1].height) * scale + header_h + margin * 2
    row_h_bot = max(panels[2][1].height, panels[3][1].height) * scale + header_h + margin * 2

    canvas = Image.new("RGB", (col_w * 2, row_h_top + row_h_bot), (18, 18, 24))
    draw = ImageDraw.Draw(canvas)

    # Tint active half in Lavender fg, AOD half in soft teal-white so both halves pop on dark bg
    positions = [
        (0, 0),
        (col_w, 0),
        (0, row_h_top),
        (col_w, row_h_top),
    ]
    for (title, img), (ox, oy) in zip(panels, positions):
        draw.text((ox + margin, oy + 6), title, fill=(220, 224, 245))
        up = img.resize((img.width * scale, img.height * scale), Image.Resampling.NEAREST)
        rgba = Image.new("RGB", up.size, (0, 0, 0))
        arr = np.asarray(up, dtype=np.float32) / 255.0
        h2 = up.height // 2
        rgb = np.zeros((up.height, up.width, 3), dtype=np.uint8)
        # Active rows (top 4 rows): bright lavender
        rgb[:h2, :, 0] = np.clip(arr[:h2] * 215, 0, 255).astype(np.uint8)
        rgb[:h2, :, 1] = np.clip(arr[:h2] * 208, 0, 255).astype(np.uint8)
        rgb[:h2, :, 2] = np.clip(arr[:h2] * 250, 0, 255).astype(np.uint8)
        # AOD rows (bottom 4 rows): cool dim mint-lavender
        rgb[h2:, :, 0] = np.clip(arr[h2:] * 140, 0, 255).astype(np.uint8)
        rgb[h2:, :, 1] = np.clip(arr[h2:] * 205, 0, 255).astype(np.uint8)
        rgb[h2:, :, 2] = np.clip(arr[h2:] * 195, 0, 255).astype(np.uint8)
        rgba = Image.fromarray(rgb, mode="RGB")
        canvas.paste(rgba, (ox + margin, oy + header_h))
        draw.rectangle((ox + margin - 1, oy + header_h - 1, ox + margin + up.width, oy + header_h + up.height), outline=(70, 72, 92))
        draw.line([(ox + margin, oy + header_h + h2), (ox + margin + up.width, oy + header_h + h2)], fill=(90, 95, 120), width=1)

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    canvas.save(out_path, "PNG")
    print(f"Saved preview sheet: {out_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate monochrome geometric Icon BMFonts for M3 You")
    parser.add_argument(
        "--res",
        nargs="+",
        choices=["390", "416", "454"],
        default=["390", "416", "454"],
        help="Target screen resolutions to generate (default: 390 416 454)",
    )
    parser.add_argument(
        "preview_out",
        nargs="?",
        default=None,
        help="Optional output path for inspection preview sheet PNG",
    )
    args = parser.parse_args()

    if "390" in args.res:
        # 390x390 (vivoactive6)
        res_390 = os.path.join(BASE_DIR, "resources", "fonts")
        generate_icon_font(res_390, "icons_md", sz_std=13.4, sz_bb_stress=15.8, cell_px=36)
        generate_icon_font(res_390, "icons_sm", sz_std=9.5,  sz_bb_stress=9.8,  cell_px=24)

    if "416" in args.res:
        # 416x416 (fr265)
        res_416 = os.path.join(BASE_DIR, "resources-round-416x416", "fonts")
        generate_icon_font(res_416, "icons_md", sz_std=14.3, sz_bb_stress=16.9, cell_px=38)
        generate_icon_font(res_416, "icons_sm", sz_std=10.1, sz_bb_stress=10.5, cell_px=25)

    if "454" in args.res:
        # 454x454 (venu3)
        res_454 = os.path.join(BASE_DIR, "resources-round-454x454", "fonts")
        generate_icon_font(res_454, "icons_md", sz_std=15.6, sz_bb_stress=18.4, cell_px=42)
        generate_icon_font(res_454, "icons_sm", sz_std=11.0, sz_bb_stress=11.4, cell_px=26)

    if args.preview_out:
        generate_sheet_preview(args.preview_out)
