import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

module FieldIcons {

    // -------------------------------------------------------------------------
    // Cached Icon BMFonts (loaded once in MaterialUi3View.onLayout, never in onUpdate)
    // All 33 static monochrome icons (22 fields + 11 weather) x 2 modes (Active/AOD)
    // live in the 4 MB Graphics Pool instead of App RAM bytecode/data.
    // -------------------------------------------------------------------------
    var _fontMd as WatchUi.FontResource or Null = null;
    var _fontSm as WatchUi.FontResource or Null = null;
    var _smCutoffSz as Float = 11.5f;

    // Printable ASCII glyph maps (must stay in exact sync with the generated Icon BMFont glyphs in resources*/fonts/icons_*.fnt)
    // Field indices 0..21:
    //   0:STEPS, 1:BODY_BATTERY, 2:STRESS, 3:INTENSITY_MIN, 4:PRECIP_CHANCE,
    //   5:HUMIDITY, 6:UV_INDEX, 7:MOVE_BAR (v6), 8:CALORIES, 9:FLOORS,
    //   10:HEART_RATE, 11:FEELS_LIKE, 12:DISTANCE, 13:NOTIFICATIONS,
    //   14:SUN_RISE, 15:SUN_SET, 16:RESPIRATION, 17:RECOVERY_TIME,
    //   18:DUAL_TIME, 19:RESTING_HR, 20:VO2_MAX, 21:BATTERY_DAYS
    const ACTIVE_FIELD_CHARS as String = "ABCDEFGHIJKLMNOPQRSTUW";
    const AOD_FIELD_CHARS    as String = "abcdefghijklmnopqrstu@";

    // Weather indices 0..10 (matching DataFields.WX_CLEAR_DAY .. WX_WINDY)
    const ACTIVE_WX_CHARS as String = "0123456789V";
    const AOD_WX_CHARS    as String = "vwxyz!#$%+*";

    // Static footprint geometry tables (kept ONLY for dynamically-rotated bottom-arc steps icon)
    const SOLE_U as Array<Float> = [ 0.00f,  0.20f,  0.32f,  0.34f,  0.30f,  0.24f,  0.19f, -0.19f, -0.24f, -0.30f, -0.34f, -0.32f, -0.20f ];
    const SOLE_V as Array<Float> = [-0.84f, -0.80f, -0.62f, -0.36f, -0.06f,  0.14f,  0.18f,  0.18f,  0.14f, -0.06f, -0.36f, -0.62f, -0.80f ];
    const HEEL_U as Array<Float> = [-0.20f,  0.20f,  0.24f,  0.24f,  0.19f,  0.08f, -0.08f, -0.19f, -0.24f, -0.24f ];
    const HEEL_V as Array<Float> = [ 0.36f,  0.36f,  0.42f,  0.58f,  0.74f,  0.82f,  0.82f,  0.74f,  0.58f,  0.42f ];

    // Pre-allocated polygon buffers + geometry cache for rotated bottom-arc footprints
    var _fpCacheValid as Boolean = false;
    var _fpCacheCx as Float = 0.0f;
    var _fpCacheCy as Float = 0.0f;
    var _fpCacheSz as Float = 0.0f;
    var _fpCacheRot as Float = 0.0f;
    var _fpLeftSole  as Array<[Numeric, Numeric]> or Null = null;
    var _fpLeftHeel  as Array<[Numeric, Numeric]> or Null = null;
    var _fpRightSole as Array<[Numeric, Numeric]> or Null = null;
    var _fpRightHeel as Array<[Numeric, Numeric]> or Null = null;

    function initFonts(
        fontMd as WatchUi.FontResource or Null,
        fontSm as WatchUi.FontResource or Null,
        screenW as Number
    ) as Void {
        _fontMd = fontMd;
        _fontSm = fontSm;
        _smCutoffSz = screenW.toFloat() * 0.0295f;
    }

    // -------------------------------------------------------------------------
    // Top-Right Arc Icon Dispatcher
    // DATA_BATTERY uses exact tangent-tilted dynamic vector battery;
    // all other Group A fields render via compact IconsSm BMFont.
    // -------------------------------------------------------------------------
    function drawArcIcon(
        dc as Graphics.Dc,
        fieldId as Number,
        cx as Float,
        cy as Float,
        radius as Float,
        angleDeg as Float,
        screenW as Number,
        fillRatio as Float,
        color as Number,
        isAod as Boolean
    ) as Void {
        if (fieldId == DataFields.DATA_BATTERY) {
            drawCurvedBatteryIcon(dc, cx, cy, radius, angleDeg, screenW, fillRatio, color, isAod);
            return;
        }
        var rad = Math.toRadians(angleDeg);
        var ix = (cx + radius * Math.cos(rad)).toFloat();
        var iy = (cy - radius * Math.sin(rad)).toFloat();
        var sz = screenW * 0.023f;
        drawFieldIcon(dc, fieldId, ix, iy, sz, color, Graphics.COLOR_BLACK, isAod, null);
    }

    // -------------------------------------------------------------------------
    // Unified Icon Dispatcher (Chips, Bottom Wave, & Non-Battery Arc)
    // -------------------------------------------------------------------------
    function drawFieldIcon(
        dc as Graphics.Dc,
        fieldId as Number,
        cx as Float,
        cy as Float,
        sz as Float,
        color as Number,
        bgColor as Number,
        isAod as Boolean,
        reading as DataFields.FieldReading or Null
    ) as Void {
        if (fieldId == DataFields.DATA_BATTERY) {
            var ratio = (reading != null) ? reading.progress : 0.75f;
            drawHorizontalBatteryIcon(dc, cx, cy, sz, ratio, color, isAod);
            return;
        }

        var ch = resolveGlyphChar(fieldId, isAod, reading);
        if (ch == null) {
            return;
        }

        var font = (sz < _smCutoffSz) ? _fontSm : _fontMd;
        if (font == null) {
            font = _fontMd;
        }
        if (font == null) {
            return;
        }

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            (cx + 0.5f).toNumber(),
            (cy + 0.5f).toNumber(),
            font,
            ch,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function resolveGlyphChar(
        fieldId as Number,
        isAod as Boolean,
        reading as DataFields.FieldReading or Null
    ) as String or Null {
        if (fieldId == DataFields.DATA_WEATHER) {
            var cat = (reading != null) ? reading.wxCat : DataFields.WX_CLEAR_DAY;
            if (cat < 0 || cat > 10) {
                cat = 0;
            }
            var wxTbl = isAod ? AOD_WX_CHARS : ACTIVE_WX_CHARS;
            return wxTbl.substring(cat, cat + 1);
        }

        var idx = -1;
        switch (fieldId) {
            case DataFields.DATA_STEPS:         idx = 0;  break;
            case DataFields.DATA_BODY_BATTERY:  idx = 1;  break;
            case DataFields.DATA_STRESS:        idx = 2;  break;
            case DataFields.DATA_INTENSITY_MIN: idx = 3;  break;
            case DataFields.DATA_PRECIP_CHANCE: idx = 4;  break;
            case DataFields.DATA_HUMIDITY:      idx = 5;  break;
            case DataFields.DATA_UV_INDEX:      idx = 6;  break;
            case DataFields.DATA_MOVE_BAR:      idx = 7;  break;
            case DataFields.DATA_CALORIES:      idx = 8;  break;
            case DataFields.DATA_FLOORS:        idx = 9;  break;
            case DataFields.DATA_HEART_RATE:    idx = 10; break;
            case DataFields.DATA_FEELS_LIKE:    idx = 11; break;
            case DataFields.DATA_DISTANCE:      idx = 12; break;
            case DataFields.DATA_NOTIFICATIONS: idx = 13; break;
            case DataFields.DATA_SUN_EVENT:
                idx = (reading != null && !reading.isNextSunrise) ? 15 : 14;
                break;
            case DataFields.DATA_RESPIRATION:   idx = 16; break;
            case DataFields.DATA_RECOVERY_TIME: idx = 17; break;
            case DataFields.DATA_DUAL_TIME:     idx = 18; break;
            case DataFields.DATA_RESTING_HR:    idx = 19; break;
            case DataFields.DATA_VO2_MAX:       idx = 20; break;
            case DataFields.DATA_BATTERY_DAYS:  idx = 21; break;
            default:
                return null;
        }
        var tbl = isAod ? AOD_FIELD_CHARS : ACTIVE_FIELD_CHARS;
        return tbl.substring(idx, idx + 1);
    }

    // -------------------------------------------------------------------------
    // Dynamic Vector Icons Retained for Real-Time Fill Level / Rotation
    // 1. Top-Right Tangent-Tilted Battery Icon (0..100% dynamic fill)
    // -------------------------------------------------------------------------
    function drawCurvedBatteryIcon(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        angleDeg as Float,
        screenW as Number,
        fillRatio as Float,
        color as Number,
        isAod as Boolean
    ) as Void {
        var rad = Math.toRadians(angleDeg);
        var bx = cx + radius * Math.cos(rad);
        var by = cy - radius * Math.sin(rad);

        var tx = Math.sin(rad);
        var ty = Math.cos(rad);
        var nx = Math.cos(rad);
        var ny = -Math.sin(rad);

        var halfL = screenW * 0.0242f;
        var halfH = screenW * 0.0142f;
        var cRad  = screenW * 0.0046f;

        var p0 = [ (bx - tx * (halfL - cRad) - nx * halfH).toNumber(), (by - ty * (halfL - cRad) - ny * halfH).toNumber() ];
        var p1 = [ (bx + tx * (halfL - cRad) - nx * halfH).toNumber(), (by + ty * (halfL - cRad) - ny * halfH).toNumber() ];
        var p2 = [ (bx + tx * halfL - nx * (halfH - cRad)).toNumber(), (by + ty * halfL - ny * (halfH - cRad)).toNumber() ];
        var p3 = [ (bx + tx * halfL + nx * (halfH - cRad)).toNumber(), (by + ty * halfL + ny * (halfH - cRad)).toNumber() ];
        var p4 = [ (bx + tx * (halfL - cRad) + nx * halfH).toNumber(), (by + ty * (halfL - cRad) + ny * halfH).toNumber() ];
        var p5 = [ (bx - tx * (halfL - cRad) + nx * halfH).toNumber(), (by - ty * (halfL - cRad) + ny * halfH).toNumber() ];
        var p6 = [ (bx - tx * halfL + nx * (halfH - cRad)).toNumber(), (by - ty * halfL + ny * (halfH - cRad)).toNumber() ];
        var p7 = [ (bx - tx * halfL - nx * (halfH - cRad)).toNumber(), (by - ty * halfL - ny * (halfH - cRad)).toNumber() ];

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        dc.drawLine(p0[0], p0[1], p1[0], p1[1]);
        dc.drawLine(p1[0], p1[1], p2[0], p2[1]);
        dc.drawLine(p2[0], p2[1], p3[0], p3[1]);
        dc.drawLine(p3[0], p3[1], p4[0], p4[1]);
        dc.drawLine(p4[0], p4[1], p5[0], p5[1]);
        dc.drawLine(p5[0], p5[1], p6[0], p6[1]);
        dc.drawLine(p6[0], p6[1], p7[0], p7[1]);
        dc.drawLine(p7[0], p7[1], p0[0], p0[1]);

        var nubStart = halfL + screenW * 0.0020f;
        var nubEnd   = halfL + screenW * 0.0070f;
        var nubH     = halfH * 0.45f;
        var n0 = [ (bx + tx * nubStart - nx * nubH).toNumber(), (by + ty * nubStart - ny * nubH).toNumber() ];
        var n1 = [ (bx + tx * nubEnd   - nx * nubH).toNumber(), (by + ty * nubEnd   - ny * nubH).toNumber() ];
        var n2 = [ (bx + tx * nubEnd   + nx * nubH).toNumber(), (by + ty * nubEnd   + ny * nubH).toNumber() ];
        var n3 = [ (bx + tx * nubStart + nx * nubH).toNumber(), (by + ty * nubStart + ny * nubH).toNumber() ];
        dc.fillPolygon([n0, n1, n2, n3]);

        var pad = screenW * (isAod ? 0.0062f : 0.0058f);
        var innerL = (halfL - pad) * 2.0f * fillRatio;
        if (innerL > 1.0f) {
            var u0 = -halfL + pad;
            var u1 = u0 + innerL;
            var ih = halfH - pad;
            var f0 = [ (bx + tx * u0 - nx * ih).toNumber(), (by + ty * u0 - ny * ih).toNumber() ];
            var f1 = [ (bx + tx * u1 - nx * ih).toNumber(), (by + ty * u1 - ny * ih).toNumber() ];
            var f2 = [ (bx + tx * u1 + nx * ih).toNumber(), (by + ty * u1 + ny * ih).toNumber() ];
            var f3 = [ (bx + tx * u0 + nx * ih).toNumber(), (by + ty * u0 + ny * ih).toNumber() ];
            dc.fillPolygon([f0, f1, f2, f3]);
        }
    }

    // 2. Horizontal Battery Icon (0..100% dynamic fill for DATA_BATTERY)
    function drawHorizontalBatteryIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, fillRatio as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var bw = (sz * 1.56f + 0.5f).toNumber();
        var bh = (sz * 0.92f + 0.5f).toNumber();
        var bx = (cx - bw * 0.5f - sz * 0.08f + 0.5f).toNumber();
        var by = (cy - bh * 0.5f + 0.5f).toNumber();
        var cr = (bh / 4);
        if (cr < 2) { cr = 2; }
        dc.setPenWidth(isAod ? 1 : 2);
        dc.drawRoundedRectangle(bx, by, bw, bh, cr);

        var nubW = (sz * 0.22f + 0.5f).toNumber();
        if (nubW < 2) { nubW = 2; }
        var nubH = (bh * 0.44f + 0.5f).toNumber();
        if (nubH < 3) { nubH = 3; }
        dc.fillRectangle(bx + bw, (cy - nubH * 0.5f + 0.5f).toNumber(), nubW, nubH);

        var pad = 3;
        var maxFillW = bw - pad * 2;
        var fillW = (maxFillW.toFloat() * fillRatio + 0.5f).toNumber();
        if (fillW > 1 && bh > pad * 2) {
            dc.fillRectangle(bx + pad, by + pad, fillW, bh - pad * 2);
        }
    }

    // 3. Dynamically-Rotated Bottom-Arc Footprints Icon (angle adapts to step string width)
    // Reuses fixed-size vertex buffers in-place and caches vertices by (cx, cy, sz, rotRad).
    function drawRotatedFootprintsIcon(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        sz as Float,
        rotRad as Float,
        color as Number,
        isAod as Boolean
    ) as Void {
        var leftSole = _fpLeftSole;
        var leftHeel = _fpLeftHeel;
        var rightSole = _fpRightSole;
        var rightHeel = _fpRightHeel;
        if (leftSole == null || leftHeel == null || rightSole == null || rightHeel == null) {
            leftSole  = allocPolyBuf(SOLE_U.size());
            leftHeel  = allocPolyBuf(HEEL_U.size());
            rightSole = allocPolyBuf(SOLE_U.size());
            rightHeel = allocPolyBuf(HEEL_U.size());
            _fpLeftSole  = leftSole;
            _fpLeftHeel  = leftHeel;
            _fpRightSole = rightSole;
            _fpRightHeel = rightHeel;
            _fpCacheValid = false;
        }

        if (!_fpCacheValid || cx != _fpCacheCx || cy != _fpCacheCy || sz != _fpCacheSz || rotRad != _fpCacheRot) {
            var cr = Math.cos(rotRad).toFloat();
            var sr = Math.sin(rotRad).toFloat();
            var lx = -sz * 0.44f;
            var ly = -sz * 0.14f;
            var rx =  sz * 0.44f;
            var ry =  sz * 0.16f;
            fillSingleFootprint(leftSole,  leftHeel,  cx + lx * cr - ly * sr, cy + lx * sr + ly * cr, sz, 0.1396f + rotRad);
            fillSingleFootprint(rightSole, rightHeel, cx + rx * cr - ry * sr, cy + rx * sr + ry * cr, sz, 0.2443f + rotRad);
            _fpCacheCx = cx;
            _fpCacheCy = cy;
            _fpCacheSz = sz;
            _fpCacheRot = rotRad;
            _fpCacheValid = true;
        }

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        drawFootprintPolys(dc, leftSole, leftHeel, isAod);
        drawFootprintPolys(dc, rightSole, rightHeel, isAod);
    }

    function allocPolyBuf(count as Number) as Array<[Numeric, Numeric]> {
        var buf = new Array<[Numeric, Numeric]>[count];
        for (var i = 0; i < count; i++) {
            buf[i] = [0, 0];
        }
        return buf;
    }

    function fillSingleFootprint(
        solePoly as Array<[Numeric, Numeric]>,
        heelPoly as Array<[Numeric, Numeric]>,
        fx as Float,
        fy as Float,
        sz as Float,
        tiltRad as Float
    ) as Void {
        var ca = Math.cos(tiltRad).toFloat();
        var sa = Math.sin(tiltRad).toFloat();

        var sCount = SOLE_U.size();
        for (var i = 0; i < sCount; i++) {
            var u = SOLE_U[i] * sz;
            var v = SOLE_V[i] * sz;
            var pt = solePoly[i];
            pt[0] = (fx + u * ca - v * sa + 0.5f).toNumber();
            pt[1] = (fy + u * sa + v * ca + 0.5f).toNumber();
        }

        var hCount = HEEL_U.size();
        for (var j = 0; j < hCount; j++) {
            var hu = HEEL_U[j] * sz;
            var hv = HEEL_V[j] * sz;
            var hpt = heelPoly[j];
            hpt[0] = (fx + hu * ca - hv * sa + 0.5f).toNumber();
            hpt[1] = (fy + hu * sa + hv * ca + 0.5f).toNumber();
        }
    }

    function drawFootprintPolys(
        dc as Graphics.Dc,
        solePoly as Array<[Numeric, Numeric]>,
        heelPoly as Array<[Numeric, Numeric]>,
        isAod as Boolean
    ) as Void {
        if (isAod) {
            drawClosedPolyline(dc, solePoly, 1);
            drawClosedPolyline(dc, heelPoly, 1);
        } else {
            dc.fillPolygon(solePoly);
            dc.fillPolygon(heelPoly);
        }
    }

    function drawClosedPolyline(dc as Graphics.Dc, pts as Array<[Numeric, Numeric]>, penW as Number) as Void {
        var n = pts.size();
        if (n < 2) {
            return;
        }
        dc.setPenWidth(penW);
        for (var i = 0; i < n; i++) {
            var a = pts[i];
            var b = pts[(i + 1) % n];
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
    }

}
