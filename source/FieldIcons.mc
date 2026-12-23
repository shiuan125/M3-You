import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module FieldIcons {

    // Static footprint geometry tables (eliminate per-second allocations)
    const SOLE_U as Array<Float> = [ 0.00f,  0.20f,  0.32f,  0.34f,  0.30f,  0.24f,  0.19f, -0.19f, -0.24f, -0.30f, -0.34f, -0.32f, -0.20f ];
    const SOLE_V as Array<Float> = [-0.84f, -0.80f, -0.62f, -0.36f, -0.06f,  0.14f,  0.18f,  0.18f,  0.14f, -0.06f, -0.36f, -0.62f, -0.80f ];
    const HEEL_U as Array<Float> = [-0.20f,  0.20f,  0.24f,  0.24f,  0.19f,  0.08f, -0.08f, -0.19f, -0.24f, -0.24f ];
    const HEEL_V as Array<Float> = [ 0.36f,  0.36f,  0.42f,  0.58f,  0.74f,  0.82f,  0.82f,  0.74f,  0.58f,  0.42f ];

    // Static Body Battery figure normalized coordinates (raised V-arms + plump torso)
    const BB_BODY_U as Array<Float> = [
        -0.54f, -0.44f, -0.14f,  0.04f,  0.22f,  0.52f,  0.62f,  0.30f,  0.26f, -0.18f, -0.22f
    ];
    const BB_BODY_V as Array<Float> = [
         0.04f, -0.06f,  0.34f,  0.38f,  0.34f, -0.06f,  0.04f,  0.46f,  0.96f,  0.96f,  0.46f
    ];

    // 4 progressive outer energy arc segments (CW from ~7 o'clock to ~2 o'clock):
    // [startDeg, endDeg, innerRadiusRatio, segments]
    const BB_ARC_STARTS as Array<Float> = [ 242.0f, 210.0f, 168.0f, 112.0f ];
    const BB_ARC_ENDS   as Array<Float> = [ 222.0f, 180.0f, 124.0f,  36.0f ];
    const BB_ARC_RINS   as Array<Float> = [  0.86f,  0.81f,  0.75f,  0.69f ];
    const BB_ARC_SEGS   as Array<Number> = [     3,      4,      5,      7 ];

    // Static Stress icon geometry (Garmin official: centered round head with interior lightning bolt + shoulders)
    const STRESS_BODY_U as Array<Float> = [ -0.88f, -0.84f, -0.72f, -0.50f, -0.32f,  0.00f,  0.32f,  0.50f,  0.72f,  0.84f,  0.88f ];
    const STRESS_BODY_V as Array<Float> = [  0.90f,  0.64f,  0.42f,  0.26f,  0.22f,  0.32f,  0.22f,  0.26f,  0.42f,  0.64f,  0.90f ];
    const STRESS_BOLT_U as Array<Float> = [  0.16f, -0.44f,  0.04f, -0.22f,  0.46f, -0.02f ];
    const STRESS_BOLT_V as Array<Float> = [ -0.74f,  0.06f,  0.06f,  0.74f, -0.10f, -0.10f ];
    const STRESS_AOD_BOLT_U as Array<Float> = [  0.14f, -0.28f,  0.26f, -0.14f ];
    const STRESS_AOD_BOLT_V as Array<Float> = [ -0.62f,  0.02f,  0.02f,  0.62f ];

    // Cached smooth heart outline contour for AOD (normalized)
    var _heartOutlineNorm as Array<[Float, Float]> or Null = null;

    // -------------------------------------------------------------------------
    // Top-Right Arc Icon Dispatcher
    // For DATA_BATTERY: draws exact tangent-tilted hollow battery icon
    // For other Group A fields: draws clean compact vector icon along the arc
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
    // Unified Vector Icon Dispatcher (Chips, Bottom Wave, & Non-Battery Arc)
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
        if (fieldId == DataFields.DATA_BATTERY || fieldId == DataFields.DATA_BATTERY_DAYS) {
            var ratio = (reading != null && fieldId == DataFields.DATA_BATTERY) ? reading.progress : 0.75f;
            drawHorizontalBatteryIcon(dc, cx, cy, sz, ratio, color, isAod);
        } else if (fieldId == DataFields.DATA_STEPS) {
            drawFootprintsIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_BODY_BATTERY) {
            drawBodyBatteryIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_STRESS) {
            drawStressIcon(dc, cx, cy, sz, color, bgColor, isAod);
        } else if (fieldId == DataFields.DATA_INTENSITY_MIN) {
            drawIntensityIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_PRECIP_CHANCE) {
            drawPrecipIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_HUMIDITY) {
            drawDropletIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_UV_INDEX) {
            drawUvSunIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_MOVE_BAR) {
            drawMoveBarIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_CALORIES) {
            drawFlameIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_FLOORS) {
            drawFloorsIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_HEART_RATE) {
            drawHeartIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_WEATHER) {
            var cat = (reading != null) ? reading.wxCat : DataFields.WX_CLEAR_DAY;
            drawWeatherVectorIcon(dc, cx, cy, sz, cat, color, bgColor, isAod);
        } else if (fieldId == DataFields.DATA_FEELS_LIKE) {
            drawThermometerIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_DISTANCE) {
            drawDistanceIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_NOTIFICATIONS) {
            drawBellIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_SUN_EVENT) {
            var isRise = (reading != null) ? reading.isNextSunrise : true;
            drawSunEventIcon(dc, cx, cy, sz, isRise, color, isAod);
        } else if (fieldId == DataFields.DATA_RESPIRATION) {
            drawRespirationIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_RECOVERY_TIME) {
            drawHourglassIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_DUAL_TIME) {
            drawClockIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_RESTING_HR) {
            drawRestingHrIcon(dc, cx, cy, sz, color, isAod);
        } else if (fieldId == DataFields.DATA_VO2_MAX) {
            drawVo2Icon(dc, cx, cy, sz, color, isAod);
        }
    }

    // -------------------------------------------------------------------------
    // Top-Right Tangent-Tilted Battery Icon (Preserved Exact Reference Geometry)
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

        var halfL = screenW * 0.0220f;
        var halfH = screenW * 0.0128f;
        var cRad  = screenW * 0.0042f;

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

        var nubStart = halfL + screenW * 0.0018f;
        var nubEnd   = halfL + screenW * 0.0064f;
        var nubH     = halfH * 0.45f;
        var n0 = [ (bx + tx * nubStart - nx * nubH).toNumber(), (by + ty * nubStart - ny * nubH).toNumber() ];
        var n1 = [ (bx + tx * nubEnd   - nx * nubH).toNumber(), (by + ty * nubEnd   - ny * nubH).toNumber() ];
        var n2 = [ (bx + tx * nubEnd   + nx * nubH).toNumber(), (by + ty * nubEnd   + ny * nubH).toNumber() ];
        var n3 = [ (bx + tx * nubStart + nx * nubH).toNumber(), (by + ty * nubStart + ny * nubH).toNumber() ];
        dc.fillPolygon([n0, n1, n2, n3]);

        var pad = screenW * (isAod ? 0.0058f : 0.0054f);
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

    // -------------------------------------------------------------------------
    // Core Icons: Body Battery, Bolt (Storm), Heart, Footprints, 11 Weather Icons
    // -------------------------------------------------------------------------
    // Garmin-style Body Battery: raised-arm figure + 4 progressive outer energy arcs
    function drawBodyBatteryIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);

        // 1. Outer 4 progressive concentric energy arc segments (outer radius = sz)
        var rOut = sz;
        if (!isAod) {
            for (var s = 0; s < 4; s++) {
                drawArcWedgePoly(dc, cx, cy, sz * BB_ARC_RINS[s], rOut, BB_ARC_STARTS[s], BB_ARC_ENDS[s], BB_ARC_SEGS[s]);
            }
        } else {
            var cxi = (cx + 0.5f).toNumber();
            var cyi = (cy + 0.5f).toNumber();
            for (var s = 0; s < 4; s++) {
                var rMid = (sz * (BB_ARC_RINS[s] + 1.0f) * 0.5f + 0.5f).toNumber();
                if (rMid < 4) { rMid = 4; }
                dc.setPenWidth((s >= 2) ? 2 : 1);
                dc.drawArc(cxi, cyi, rMid, Graphics.ARC_CLOCKWISE, BB_ARC_STARTS[s].toNumber(), BB_ARC_ENDS[s].toNumber());
            }
        }

        // 2. Centered-lower raised-arm figure (head + V-arms & torso)
        var headX = (cx + 0.04f * sz + 0.5f).toNumber();
        var headY = (cy + 0.07f * sz + 0.5f).toNumber();
        var headR = (0.20f * sz + 0.5f).toNumber();
        if (headR < 2) { headR = 2; }

        if (!isAod) {
            dc.fillCircle(headX, headY, headR);
            var n = BB_BODY_U.size();
            var bodyPoly = new Array<[Numeric, Numeric]>[n];
            for (var i = 0; i < n; i++) {
                bodyPoly[i] = [
                    (cx + BB_BODY_U[i] * sz + 0.5f).toNumber(),
                    (cy + BB_BODY_V[i] * sz + 0.5f).toNumber()
                ];
            }
            dc.fillPolygon(bodyPoly);
        } else {
            dc.setPenWidth(1);
            dc.drawCircle(headX, headY, headR);
            // Crisp wireframe V-arms + slim torso contour for AMOLED burn-in safety
            var armPts = [
                [ (cx - 0.48f * sz + 0.5f).toNumber(), (cy + 0.02f * sz + 0.5f).toNumber() ],
                [ (cx - 0.16f * sz + 0.5f).toNumber(), (cy + 0.42f * sz + 0.5f).toNumber() ],
                [ (cx - 0.16f * sz + 0.5f).toNumber(), (cy + 0.92f * sz + 0.5f).toNumber() ],
                [ (cx + 0.24f * sz + 0.5f).toNumber(), (cy + 0.92f * sz + 0.5f).toNumber() ],
                [ (cx + 0.24f * sz + 0.5f).toNumber(), (cy + 0.42f * sz + 0.5f).toNumber() ],
                [ (cx + 0.56f * sz + 0.5f).toNumber(), (cy + 0.02f * sz + 0.5f).toNumber() ]
            ];
            drawOpenPolyline(dc, armPts);
        }
    }

    function drawArcWedgePoly(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        rIn as Float,
        rOut as Float,
        startDeg as Float,
        endDeg as Float,
        segs as Number
    ) as Void {
        var count = (segs + 1) * 2;
        var poly = new Array<[Numeric, Numeric]>[count];
        var idx = 0;
        // Outer arc clockwise (startDeg -> endDeg)
        for (var i = 0; i <= segs; i++) {
            var deg = startDeg + (endDeg - startDeg) * i.toFloat() / segs.toFloat();
            var rad = Math.toRadians(deg);
            poly[idx] = [
                (cx + rOut * Math.cos(rad) + 0.5f).toNumber(),
                (cy - rOut * Math.sin(rad) + 0.5f).toNumber()
            ];
            idx++;
        }
        // Inner arc counter-clockwise (endDeg -> startDeg)
        for (var j = segs; j >= 0; j--) {
            var deg2 = startDeg + (endDeg - startDeg) * j.toFloat() / segs.toFloat();
            var rad2 = Math.toRadians(deg2);
            poly[idx] = [
                (cx + rIn * Math.cos(rad2) + 0.5f).toNumber(),
                (cy - rIn * Math.sin(rad2) + 0.5f).toNumber()
            ];
            idx++;
        }
        dc.fillPolygon(poly);
    }

    function drawBoltIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var s = sz / 11.0f;
        var pts = [
            [ (cx + 1.8f * s + 0.5f).toNumber(),  (cy - 10.5f * s + 0.5f).toNumber() ],
            [ (cx - 6.8f * s + 0.5f).toNumber(),  (cy +  1.0f * s + 0.5f).toNumber() ],
            [ (cx - 0.6f * s + 0.5f).toNumber(),  (cy +  1.0f * s + 0.5f).toNumber() ],
            [ (cx - 2.2f * s + 0.5f).toNumber(),  (cy + 10.5f * s + 0.5f).toNumber() ],
            [ (cx + 6.8f * s + 0.5f).toNumber(),  (cy -  1.0f * s + 0.5f).toNumber() ],
            [ (cx + 0.6f * s + 0.5f).toNumber(),  (cy -  1.0f * s + 0.5f).toNumber() ]
        ];
        if (!isAod) {
            dc.fillPolygon(pts);
        } else {
            drawClosedPolyline(dc, pts, 2);
        }
    }

    function drawHeartIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (!isAod) {
            var lobeOffX = sz * 0.44f;
            var lobeY    = cy - sz * 0.24f;
            var lobeR    = (sz * 0.50f + 0.5f).toNumber();
            if (lobeR < 3) { lobeR = 3; }

            dc.fillCircle((cx - lobeOffX + 0.5f).toNumber(), (lobeY + 0.5f).toNumber(), lobeR);
            dc.fillCircle((cx + lobeOffX + 0.5f).toNumber(), (lobeY + 0.5f).toNumber(), lobeR);

            var rx0 = cx + sz * 0.90f;
            var ry0 = cy - sz * 0.06f;
            var tipX = cx;
            var tipY = cy + sz * 0.88f;
            var lx0 = cx - sz * 0.90f;
            var ly0 = cy - sz * 0.06f;

            var segs = 6;
            var poly = new Array<[Numeric, Numeric]>[segs * 2 + 2];
            var idx = 0;
            poly[idx] = [ (cx + 0.5f).toNumber(), (cy - sz * 0.34f + 0.5f).toNumber() ];
            idx++;
            for (var i = 0; i <= segs; i++) {
                var t = i.toFloat() / segs.toFloat();
                var pt = quadBezier(rx0, ry0, cx + sz * 0.62f, cy + sz * 0.48f, tipX, tipY, t);
                poly[idx] = [ (pt[0] + 0.5f).toNumber(), (pt[1] + 0.5f).toNumber() ];
                idx++;
            }
            for (var j = 1; j <= segs; j++) {
                var t2 = j.toFloat() / segs.toFloat();
                var pt2 = quadBezier(tipX, tipY, cx - sz * 0.62f, cy + sz * 0.48f, lx0, ly0, t2);
                poly[idx] = [ (pt2[0] + 0.5f).toNumber(), (pt2[1] + 0.5f).toNumber() ];
                idx++;
            }
            dc.fillPolygon(poly);
        } else {
            var norm = getHeartOutlineNorm();
            var n = norm.size();
            var rad = sz * 0.96f;
            var pts = new Array<[Numeric, Numeric]>[n];
            for (var k = 0; k < n; k++) {
                var np = norm[k];
                pts[k] = [ (cx + np[0] * rad + 0.5f).toNumber(), (cy + np[1] * rad + 0.5f).toNumber() ];
            }
            drawClosedPolyline(dc, pts, 2);
        }
    }

    function drawFootprintsIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        drawSingleFootprint(dc, cx - sz * 0.44f, cy - sz * 0.14f, sz, 0.1396f, isAod);
        drawSingleFootprint(dc, cx + sz * 0.44f, cy + sz * 0.16f, sz, 0.2443f, isAod);
    }

    function drawSingleFootprint(dc as Graphics.Dc, fx as Float, fy as Float, sz as Float, tiltRad as Float, isAod as Boolean) as Void {
        var ca = Math.cos(tiltRad).toFloat();
        var sa = Math.sin(tiltRad).toFloat();

        var sCount = SOLE_U.size();
        var solePoly = new Array<[Numeric, Numeric]>[sCount];
        for (var i = 0; i < sCount; i++) {
            var u = SOLE_U[i] * sz;
            var v = SOLE_V[i] * sz;
            solePoly[i] = [
                (fx + u * ca - v * sa + 0.5f).toNumber(),
                (fy + u * sa + v * ca + 0.5f).toNumber()
            ];
        }
        if (isAod) {
            drawClosedPolyline(dc, solePoly, 1);
        } else {
            dc.fillPolygon(solePoly);
        }

        var hCount = HEEL_U.size();
        var heelPoly = new Array<[Numeric, Numeric]>[hCount];
        for (var j = 0; j < hCount; j++) {
            var hu = HEEL_U[j] * sz;
            var hv = HEEL_V[j] * sz;
            heelPoly[j] = [
                (fx + hu * ca - hv * sa + 0.5f).toNumber(),
                (fy + hu * sa + hv * ca + 0.5f).toNumber()
            ];
        }
        if (isAod) {
            drawClosedPolyline(dc, heelPoly, 1);
        } else {
            dc.fillPolygon(heelPoly);
        }
    }

    // -------------------------------------------------------------------------
    // Additional Data Field Vector Icons (Active & AOD Wireframe)
    // -------------------------------------------------------------------------
    function drawStressIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, bgColor as Number, isAod as Boolean) as Void {
        // Garmin official Stress icon: centered round head with interior lightning bolt + rounded shoulders
        var headX = cx;
        var headY = cy - 0.34f * sz;
        var headRf = 0.50f * sz;
        var headXi = (headX + 0.5f).toNumber();
        var headYi = (headY + 0.5f).toNumber();
        var headRi = (headRf + 0.5f).toNumber();
        if (headRi < 3) { headRi = 3; }

        var bodyN = STRESS_BODY_U.size();
        var bodyPoly = new Array<[Numeric, Numeric]>[bodyN];
        for (var i = 0; i < bodyN; i++) {
            bodyPoly[i] = [
                (cx + STRESS_BODY_U[i] * sz + 0.5f).toNumber(),
                (cy + STRESS_BODY_V[i] * sz + 0.5f).toNumber()
            ];
        }

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (!isAod) {
            dc.fillCircle(headXi, headYi, headRi);
            dc.fillPolygon(bodyPoly);

            // Carve crisp lightning bolt inside the head using slot background color
            var boltN = STRESS_BOLT_U.size();
            var boltPoly = new Array<[Numeric, Numeric]>[boltN];
            for (var j = 0; j < boltN; j++) {
                boltPoly[j] = [
                    (headX + STRESS_BOLT_U[j] * headRf + 0.5f).toNumber(),
                    (headY + STRESS_BOLT_V[j] * headRf + 0.5f).toNumber()
                ];
            }
            dc.setColor(bgColor, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(boltPoly);
        } else {
            dc.setPenWidth(1);
            dc.drawCircle(headXi, headYi, headRi);
            drawClosedPolyline(dc, bodyPoly, 1);

            var zN = STRESS_AOD_BOLT_U.size();
            var zPts = new Array<[Numeric, Numeric]>[zN];
            for (var k = 0; k < zN; k++) {
                zPts[k] = [
                    (headX + STRESS_AOD_BOLT_U[k] * headRf + 0.5f).toNumber(),
                    (headY + STRESS_AOD_BOLT_V[k] * headRf + 0.5f).toNumber()
                ];
            }
            dc.setPenWidth(1);
            drawOpenPolyline(dc, zPts);
        }
    }

    function drawIntensityIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Double forward chevrons (active intensity burst)
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        var dx = sz * 0.34f;
        for (var k = -1; k <= 1; k += 2) {
            var ox = cx + dx * k * 0.65f;
            var pts = [
                [ (ox - sz * 0.24f).toNumber(), (cy - sz * 0.62f).toNumber() ],
                [ (ox + sz * 0.34f).toNumber(), (cy).toNumber() ],
                [ (ox - sz * 0.24f).toNumber(), (cy + sz * 0.62f).toNumber() ]
            ];
            drawOpenPolyline(dc, pts);
        }
    }

    function drawPrecipIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Compact rain umbrella / cloud + drops
        drawCloudIcon(dc, cx, cy - sz * 0.20f, sz * 0.82f, color, isAod);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        dc.drawLine((cx - sz * 0.28f).toNumber(), (cy + sz * 0.34f).toNumber(), (cx - sz * 0.42f).toNumber(), (cy + sz * 0.78f).toNumber());
        dc.drawLine((cx + sz * 0.22f).toNumber(), (cy + sz * 0.34f).toNumber(), (cx + sz * 0.08f).toNumber(), (cy + sz * 0.78f).toNumber());
    }

    function drawDropletIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pts = [
            [ (cx + 0.5f).toNumber(),              (cy - sz * 0.92f + 0.5f).toNumber() ],
            [ (cx + sz * 0.54f + 0.5f).toNumber(), (cy - sz * 0.04f + 0.5f).toNumber() ],
            [ (cx + sz * 0.68f + 0.5f).toNumber(), (cy + sz * 0.36f + 0.5f).toNumber() ],
            [ (cx + sz * 0.44f + 0.5f).toNumber(), (cy + sz * 0.78f + 0.5f).toNumber() ],
            [ (cx + 0.5f).toNumber(),              (cy + sz * 0.90f + 0.5f).toNumber() ],
            [ (cx - sz * 0.44f + 0.5f).toNumber(), (cy + sz * 0.78f + 0.5f).toNumber() ],
            [ (cx - sz * 0.68f + 0.5f).toNumber(), (cy + sz * 0.36f + 0.5f).toNumber() ],
            [ (cx - sz * 0.54f + 0.5f).toNumber(), (cy - sz * 0.04f + 0.5f).toNumber() ]
        ];
        if (!isAod) {
            dc.fillPolygon(pts);
        } else {
            drawClosedPolyline(dc, pts, 2);
        }
    }

    function drawUvSunIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Distinct UV sun: hollow ring + inner dot (active) + 8 crisp rays
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pen = isAod ? 1 : 2;
        dc.setPenWidth(pen);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        var rRing = (sz * 0.48f + 0.5f).toNumber();
        if (rRing < 3) { rRing = 3; }
        dc.drawCircle(cxi, cyi, rRing);
        if (!isAod) {
            var rDot = (sz * 0.20f + 0.5f).toNumber();
            if (rDot < 2) { rDot = 2; }
            dc.fillCircle(cxi, cyi, rDot);
        }
        var rIn = sz * 0.74f;
        var rOut = sz * 1.00f;
        for (var i = 0; i < 8; i++) {
            var a = (Math.PI * i) / 4.0;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            dc.drawLine(
                (cx + rIn * ca + 0.5f).toNumber(),
                (cy + rIn * sa + 0.5f).toNumber(),
                (cx + rOut * ca + 0.5f).toNumber(),
                (cy + rOut * sa + 0.5f).toNumber()
            );
        }
    }

    function drawMoveBarIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // 3 stacked horizontal step bars (Garmin move bar metaphor)
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var h = (sz * 0.28f + 0.5f).toNumber();
        if (h < 2) { h = 2; }
        var w1 = (sz * 1.48f + 0.5f).toNumber();
        var w2 = (sz * 1.12f + 0.5f).toNumber();
        var w3 = (sz * 0.76f + 0.5f).toNumber();
        var lx = (cx - w1 * 0.5f + 0.5f).toNumber();
        var y1 = (cy - sz * 0.58f + 0.5f).toNumber();
        var y2 = (cy - h * 0.5f + 0.5f).toNumber();
        var y3 = (cy + sz * 0.58f - h + 0.5f).toNumber();
        if (!isAod) {
            dc.fillRoundedRectangle(lx, y1, w1, h, h / 2);
            dc.fillRoundedRectangle(lx, y2, w2, h, h / 2);
            dc.fillRoundedRectangle(lx, y3, w3, h, h / 2);
        } else {
            dc.setPenWidth(2);
            dc.drawLine(lx, y1 + 1, lx + w1, y1 + 1);
            dc.drawLine(lx, y2 + 1, lx + w2, y2 + 1);
            dc.drawLine(lx, y3 + 1, lx + w3, y3 + 1);
        }
    }

    function drawFlameIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pts = [
            [ (cx + sz * 0.08f + 0.5f).toNumber(), (cy - sz * 0.94f + 0.5f).toNumber() ],
            [ (cx + sz * 0.44f + 0.5f).toNumber(), (cy - sz * 0.34f + 0.5f).toNumber() ],
            [ (cx + sz * 0.70f + 0.5f).toNumber(), (cy + sz * 0.14f + 0.5f).toNumber() ],
            [ (cx + sz * 0.54f + 0.5f).toNumber(), (cy + sz * 0.68f + 0.5f).toNumber() ],
            [ (cx + 0.5f).toNumber(),              (cy + sz * 0.92f + 0.5f).toNumber() ],
            [ (cx - sz * 0.54f + 0.5f).toNumber(), (cy + sz * 0.68f + 0.5f).toNumber() ],
            [ (cx - sz * 0.70f + 0.5f).toNumber(), (cy + sz * 0.14f + 0.5f).toNumber() ],
            [ (cx - sz * 0.44f + 0.5f).toNumber(), (cy - sz * 0.36f + 0.5f).toNumber() ],
            [ (cx - sz * 0.18f + 0.5f).toNumber(), (cy - sz * 0.10f + 0.5f).toNumber() ]
        ];
        if (!isAod) {
            dc.fillPolygon(pts);
        } else {
            drawClosedPolyline(dc, pts, 2);
        }
    }

    function drawFloorsIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // 3-step ascending staircase
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pts = [
            [ (cx - sz * 0.80f + 0.5f).toNumber(), (cy + sz * 0.72f + 0.5f).toNumber() ],
            [ (cx - sz * 0.80f + 0.5f).toNumber(), (cy + sz * 0.24f + 0.5f).toNumber() ],
            [ (cx - sz * 0.26f + 0.5f).toNumber(), (cy + sz * 0.24f + 0.5f).toNumber() ],
            [ (cx - sz * 0.26f + 0.5f).toNumber(), (cy - sz * 0.24f + 0.5f).toNumber() ],
            [ (cx + sz * 0.28f + 0.5f).toNumber(), (cy - sz * 0.24f + 0.5f).toNumber() ],
            [ (cx + sz * 0.28f + 0.5f).toNumber(), (cy - sz * 0.72f + 0.5f).toNumber() ],
            [ (cx + sz * 0.80f + 0.5f).toNumber(), (cy - sz * 0.72f + 0.5f).toNumber() ]
        ];
        if (!isAod) {
            var poly = [
                pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[6],
                [ (cx + sz * 0.80f + 0.5f).toNumber(), (cy + sz * 0.72f + 0.5f).toNumber() ]
            ];
            dc.fillPolygon(poly);
        } else {
            dc.setPenWidth(2);
            drawOpenPolyline(dc, pts);
        }
    }

    function drawThermometerIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cxi = (cx + 0.5f).toNumber();
        var bulbY = (cy + sz * 0.48f + 0.5f).toNumber();
        var bulbR = (sz * 0.36f + 0.5f).toNumber();
        if (bulbR < 3) { bulbR = 3; }
        var stemW = (sz * 0.32f + 0.5f).toNumber();
        if (stemW < 3) { stemW = 3; }
        var topY = (cy - sz * 0.84f + 0.5f).toNumber();
        if (!isAod) {
            dc.fillRoundedRectangle(cxi - stemW / 2, topY, stemW, bulbY - topY, stemW / 2);
            dc.fillCircle(cxi, bulbY, bulbR);
        } else {
            dc.setPenWidth(1);
            dc.drawRoundedRectangle(cxi - stemW / 2, topY, stemW, bulbY - topY, stemW / 2);
            dc.drawCircle(cxi, bulbY, bulbR);
        }
        // Two side tick marks
        dc.setPenWidth(1);
        var tx0 = cxi + stemW / 2 + 2;
        var tx1 = tx0 + (sz * 0.28f + 0.5f).toNumber();
        dc.drawLine(tx0, (cy - sz * 0.46f).toNumber(), tx1, (cy - sz * 0.46f).toNumber());
        dc.drawLine(tx0, (cy - sz * 0.14f).toNumber(), tx1, (cy - sz * 0.14f).toNumber());
    }

    function drawDistanceIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Winding route path with start & end nodes
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var p0x = (cx - sz * 0.62f + 0.5f).toNumber();
        var p0y = (cy + sz * 0.56f + 0.5f).toNumber();
        var p1x = (cx + sz * 0.56f + 0.5f).toNumber();
        var p1y = (cy - sz * 0.56f + 0.5f).toNumber();
        var nr = (sz * 0.24f + 0.5f).toNumber();
        if (nr < 2) { nr = 2; }
        dc.setPenWidth(isAod ? 1 : 2);
        var pts = [
            [ p0x, p0y ],
            [ (cx + sz * 0.18f).toNumber(), (cy + sz * 0.56f).toNumber() ],
            [ (cx - sz * 0.22f).toNumber(), (cy - sz * 0.56f).toNumber() ],
            [ p1x, p1y ]
        ];
        drawOpenPolyline(dc, pts);
        if (!isAod) {
            dc.fillCircle(p0x, p0y, nr);
            dc.fillCircle(p1x, p1y, nr);
        } else {
            dc.drawCircle(p0x, p0y, nr);
            dc.drawCircle(p1x, p1y, nr);
        }
    }

    function drawBellIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pts = [
            [ (cx + 0.5f).toNumber(),              (cy - sz * 0.84f + 0.5f).toNumber() ],
            [ (cx + sz * 0.44f + 0.5f).toNumber(), (cy - sz * 0.56f + 0.5f).toNumber() ],
            [ (cx + sz * 0.56f + 0.5f).toNumber(), (cy + sz * 0.14f + 0.5f).toNumber() ],
            [ (cx + sz * 0.78f + 0.5f).toNumber(), (cy + sz * 0.46f + 0.5f).toNumber() ],
            [ (cx - sz * 0.78f + 0.5f).toNumber(), (cy + sz * 0.46f + 0.5f).toNumber() ],
            [ (cx - sz * 0.56f + 0.5f).toNumber(), (cy + sz * 0.14f + 0.5f).toNumber() ],
            [ (cx - sz * 0.44f + 0.5f).toNumber(), (cy - sz * 0.56f + 0.5f).toNumber() ]
        ];
        if (!isAod) {
            dc.fillPolygon(pts);
            var clR = (sz * 0.22f + 0.5f).toNumber();
            if (clR < 2) { clR = 2; }
            dc.fillCircle((cx + 0.5f).toNumber(), (cy + sz * 0.72f + 0.5f).toNumber(), clR);
        } else {
            drawClosedPolyline(dc, pts, 1);
            dc.drawCircle((cx + 0.5f).toNumber(), (cy + sz * 0.72f + 0.5f).toNumber(), 2);
        }
    }

    function drawSunEventIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, isSunrise as Boolean, color as Number, isAod as Boolean) as Void {
        // Horizon line + half sun + up/down directional arrow
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pen = isAod ? 1 : 2;
        dc.setPenWidth(pen);
        var hy = (cy + sz * 0.34f + 0.5f).toNumber();
        dc.drawLine((cx - sz * 0.88f).toNumber(), hy, (cx + sz * 0.88f).toNumber(), hy);

        var sunR = (sz * 0.48f + 0.5f).toNumber();
        if (sunR < 3) { sunR = 3; }
        dc.drawArc((cx + 0.5f).toNumber(), hy, sunR, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);

        // Arrow above the sun arc (pointing up for sunrise, down for sunset)
        var ax = (cx + 0.5f).toNumber();
        var topY = (cy - sz * 0.86f + 0.5f).toNumber();
        var botY = (cy - sz * 0.34f + 0.5f).toNumber();
        var wing = (sz * 0.26f + 0.5f).toNumber();
        dc.drawLine(ax, topY, ax, botY);
        if (isSunrise) {
            dc.drawLine(ax - wing, topY + wing, ax, topY);
            dc.drawLine(ax + wing, topY + wing, ax, topY);
        } else {
            dc.drawLine(ax - wing, botY - wing, ax, botY);
            dc.drawLine(ax + wing, botY - wing, ax, botY);
        }
    }

    function drawRespirationIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Paired lungs / breath arcs
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        var cxi = (cx + 0.5f).toNumber();
        dc.drawLine(cxi, (cy - sz * 0.78f).toNumber(), cxi, (cy - sz * 0.12f).toNumber());
        var lr = (sz * 0.42f + 0.5f).toNumber();
        if (lr < 3) { lr = 3; }
        var ly = (cy + sz * 0.24f + 0.5f).toNumber();
        if (!isAod) {
            dc.fillCircle((cx - sz * 0.42f + 0.5f).toNumber(), ly, lr);
            dc.fillCircle((cx + sz * 0.42f + 0.5f).toNumber(), ly, lr);
        } else {
            dc.drawCircle((cx - sz * 0.42f + 0.5f).toNumber(), ly, lr);
            dc.drawCircle((cx + sz * 0.42f + 0.5f).toNumber(), ly, lr);
        }
    }

    function drawHourglassIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var lx = (cx - sz * 0.58f + 0.5f).toNumber();
        var rx = (cx + sz * 0.58f + 0.5f).toNumber();
        var ty = (cy - sz * 0.78f + 0.5f).toNumber();
        var by = (cy + sz * 0.78f + 0.5f).toNumber();
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();

        dc.setPenWidth(isAod ? 1 : 2);
        dc.drawLine(lx, ty, rx, ty);
        dc.drawLine(lx, by, rx, by);
        var topTri = [ [lx, ty], [rx, ty], [cxi, cyi] ];
        var botTri = [ [cxi, cyi], [rx, by], [lx, by] ];
        if (!isAod) {
            dc.fillPolygon(topTri);
            drawClosedPolyline(dc, botTri, 2);
        } else {
            drawClosedPolyline(dc, topTri, 1);
            drawClosedPolyline(dc, botTri, 1);
        }
    }

    function drawClockIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        var r = (sz * 0.82f + 0.5f).toNumber();
        if (r < 4) { r = 4; }
        dc.drawCircle(cxi, cyi, r);
        dc.drawLine(cxi, cyi, cxi, (cy - sz * 0.48f + 0.5f).toNumber());
        dc.drawLine(cxi, cyi, (cx + sz * 0.40f + 0.5f).toNumber(), (cy + sz * 0.16f + 0.5f).toNumber());
    }

    function drawRestingHrIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Hollow heart with calm horizontal rest bar beneath
        drawHeartIcon(dc, cx, cy - sz * 0.08f, sz * 0.86f, color, true);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        var y = (cy + sz * 0.84f + 0.5f).toNumber();
        dc.drawLine((cx - sz * 0.56f).toNumber(), y, (cx + sz * 0.56f).toNumber(), y);
    }

    function drawVo2Icon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        // Fitness gauge arc + needle
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(isAod ? 1 : 2);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + sz * 0.20f + 0.5f).toNumber();
        var r = (sz * 0.78f + 0.5f).toNumber();
        if (r < 4) { r = 4; }
        dc.drawArc(cxi, cyi, r, Graphics.ARC_COUNTER_CLOCKWISE, 350, 190);
        dc.drawLine(cxi, cyi, (cx + sz * 0.44f + 0.5f).toNumber(), (cy - sz * 0.42f + 0.5f).toNumber());
        if (!isAod) {
            dc.fillCircle(cxi, cyi, 2);
        }
    }

    // -------------------------------------------------------------------------
    // Unified 11-icon Monochrome Geometric Weather Vector Renderer
    // -------------------------------------------------------------------------
    function drawWeatherVectorIcon(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        sz as Float,
        wxCat as Number,
        color as Number,
        bgColor as Number,
        isAod as Boolean
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pen = (isAod && sz < 13.0f) ? 1 : 2;

        if (wxCat == DataFields.WX_CLEAR_DAY) {
            drawSunIcon(dc, cx, cy, sz, color, pen, isAod);
        } else if (wxCat == DataFields.WX_CLEAR_NIGHT) {
            drawMoonIcon(dc, cx, cy, sz * 0.94f, color, isAod);
        } else if (wxCat == DataFields.WX_PCLOUDY_DAY) {
            drawSunIcon(dc, cx + sz * 0.30f, cy - sz * 0.28f, sz * 0.56f, color, 1, isAod);
            drawCloudIcon(dc, cx - sz * 0.14f, cy + sz * 0.22f, sz * 0.78f, color, isAod);
        } else if (wxCat == DataFields.WX_PCLOUDY_NIGHT) {
            drawMoonIcon(dc, cx - sz * 0.03f, cy - sz * 0.04f, sz * 0.92f, color, isAod);
            drawNightCloudOverlay(dc, cx, cy, sz * 0.92f, color, bgColor, isAod);
        } else if (wxCat == DataFields.WX_CLOUDY) {
            drawCloudIcon(dc, cx, cy + sz * 0.08f, sz * 0.98f, color, isAod);
        } else if (wxCat == DataFields.WX_SHOWER) {
            drawCloudIcon(dc, cx, cy - sz * 0.22f, sz * 0.86f, color, isAod);
            dc.setPenWidth(2);
            dc.drawLine((cx - sz * 0.24f).toNumber(), (cy + sz * 0.34f).toNumber(), (cx - sz * 0.38f).toNumber(), (cy + sz * 0.78f).toNumber());
            dc.drawLine((cx + sz * 0.22f).toNumber(), (cy + sz * 0.34f).toNumber(), (cx + sz * 0.08f).toNumber(), (cy + sz * 0.78f).toNumber());
        } else if (wxCat == DataFields.WX_RAIN) {
            drawCloudIcon(dc, cx, cy - sz * 0.26f, sz * 0.86f, color, isAod);
            dc.setPenWidth(2);
            dc.drawLine((cx - sz * 0.42f).toNumber(), (cy + sz * 0.30f).toNumber(), (cx - sz * 0.58f).toNumber(), (cy + sz * 0.84f).toNumber());
            dc.drawLine((cx + 0.0f).toNumber(),       (cy + sz * 0.30f).toNumber(), (cx - sz * 0.16f).toNumber(), (cy + sz * 0.84f).toNumber());
            dc.drawLine((cx + sz * 0.42f).toNumber(), (cy + sz * 0.30f).toNumber(), (cx + sz * 0.26f).toNumber(), (cy + sz * 0.84f).toNumber());
        } else if (wxCat == DataFields.WX_TSTORM) {
            drawCloudIcon(dc, cx, cy - sz * 0.28f, sz * 0.86f, color, isAod);
            drawBoltIcon(dc, cx, cy + sz * 0.54f, sz * 0.42f, color, isAod);
        } else if (wxCat == DataFields.WX_SNOW) {
            drawCloudIcon(dc, cx, cy - sz * 0.24f, sz * 0.86f, color, isAod);
            var dr = (sz * 0.14f + 0.5f).toNumber();
            if (dr < 2) { dr = 2; }
            dc.fillCircle((cx - sz * 0.44f).toNumber(), (cy + sz * 0.54f).toNumber(), dr);
            dc.fillCircle(cx.toNumber(),                (cy + sz * 0.74f).toNumber(), dr);
            dc.fillCircle((cx + sz * 0.44f).toNumber(), (cy + sz * 0.54f).toNumber(), dr);
        } else if (wxCat == DataFields.WX_FOG) {
            drawCloudIcon(dc, cx, cy - sz * 0.28f, sz * 0.82f, color, isAod);
            dc.setPenWidth(2);
            dc.drawLine((cx - sz * 0.68f).toNumber(), (cy + sz * 0.32f).toNumber(), (cx + sz * 0.68f).toNumber(), (cy + sz * 0.32f).toNumber());
            dc.drawLine((cx - sz * 0.52f).toNumber(), (cy + sz * 0.62f).toNumber(), (cx + sz * 0.52f).toNumber(), (cy + sz * 0.62f).toNumber());
            dc.drawLine((cx - sz * 0.34f).toNumber(), (cy + sz * 0.90f).toNumber(), (cx + sz * 0.34f).toNumber(), (cy + sz * 0.90f).toNumber());
        } else {
            dc.setPenWidth(2);
            var y1 = (cy - sz * 0.34f).toNumber();
            var y2 = (cy + sz * 0.06f).toNumber();
            var y3 = (cy + sz * 0.46f).toNumber();
            dc.drawLine((cx - sz * 0.72f).toNumber(), y1, (cx + sz * 0.42f).toNumber(), y1);
            dc.drawArc((cx + sz * 0.42f).toNumber(), (y1 - sz * 0.20f).toNumber(), (sz * 0.20f + 0.5f).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 270, 90);
            dc.drawLine((cx - sz * 0.84f).toNumber(), y2, (cx + sz * 0.68f).toNumber(), y2);
            dc.drawLine((cx - sz * 0.56f).toNumber(), y3, (cx + sz * 0.34f).toNumber(), y3);
            dc.drawArc((cx + sz * 0.34f).toNumber(), (y3 + sz * 0.18f).toNumber(), (sz * 0.18f + 0.5f).toNumber(), Graphics.ARC_CLOCKWISE, 90, 270);
        }
    }

    function drawSunIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, penW as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        var coreR = (sz * (isAod ? 0.42f : 0.48f) + 0.5f).toNumber();
        if (coreR < 3) { coreR = 3; }

        if (!isAod) {
            dc.fillCircle(cxi, cyi, coreR);
        } else {
            dc.setPenWidth(penW);
            dc.drawCircle(cxi, cyi, coreR);
        }

        var rIn  = sz * (isAod ? 0.70f : 0.74f);
        var rOut = sz * 1.00f;
        dc.setPenWidth(penW);
        for (var i = 0; i < 8; i++) {
            var a = (Math.PI * i) / 4.0;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            dc.drawLine(
                (cx + rIn * ca + 0.5f).toNumber(),
                (cy + rIn * sa + 0.5f).toNumber(),
                (cx + rOut * ca + 0.5f).toNumber(),
                (cy + rOut * sa + 0.5f).toNumber()
            );
        }
    }

    function drawMoonIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var rOut = sz * 0.90f;
        var rIn  = rOut * 0.994f;
        var ox   = cx + rOut * 0.868f;
        var oy   = cy - rOut * 0.885f;

        var outSegs = 16;
        var inSegs  = 10;
        var pts = new Array<[Numeric, Numeric]>[outSegs + inSegs + 1];
        var idx = 0;

        var startOut = 96.9f;
        var endOut   = 354.2f;
        for (var i = 0; i <= outSegs; i++) {
            var deg = startOut + (endOut - startOut) * i.toFloat() / outSegs.toFloat();
            var rad = Math.toRadians(deg);
            pts[idx] = [
                (cx + rOut * Math.cos(rad) + 0.5f).toNumber(),
                (cy - rOut * Math.sin(rad) + 0.5f).toNumber()
            ];
            idx++;
        }

        var startIn = 277.3f;
        var endIn   = 173.8f;
        for (var j = 1; j <= inSegs; j++) {
            var deg2 = startIn + (endIn - startIn) * j.toFloat() / inSegs.toFloat();
            var rad2 = Math.toRadians(deg2);
            pts[idx] = [
                (ox + rIn * Math.cos(rad2) + 0.5f).toNumber(),
                (oy - rIn * Math.sin(rad2) + 0.5f).toNumber()
            ];
            idx++;
        }

        if (!isAod) {
            dc.fillPolygon(pts);
        } else {
            drawClosedPolyline(dc, pts, 2);
        }
    }

    function drawNightCloudOverlay(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        sz as Float,
        color as Number,
        bgColor as Number,
        isAod as Boolean
    ) as Void {
        var rOut = sz * 0.90f;
        var xL = cx + rOut * 0.02f;
        var yL = cy + rOut * 0.45f;
        var rL = rOut * 0.43f;
        var xR = cx + rOut * 0.60f;
        var yR = cy + rOut * 0.60f;
        var rR = rOut * 0.28f;
        var botY = yL + rL;

        var cut = isAod ? 1.5f : ((sz >= 13.0f) ? 1.9f : 1.6f);
        dc.setColor(isAod ? Graphics.COLOR_BLACK : bgColor, Graphics.COLOR_TRANSPARENT);
        var rLc = (rL + cut + 0.5f).toNumber();
        var rRc = (rR + cut + 0.5f).toNumber();
        dc.fillCircle((xL + 0.5f).toNumber(), (yL + 0.5f).toNumber(), rLc);
        dc.fillCircle((xR + 0.5f).toNumber(), (yR + 0.5f).toNumber(), rRc);
        var rectTopC = (yR - cut + 0.5f).toNumber();
        var rectHgtC = ((botY + cut) - (yR - cut) + 0.5f).toNumber();
        dc.fillRectangle((xL + 0.5f).toNumber(), rectTopC, (xR - xL + 0.5f).toNumber(), rectHgtC);

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (!isAod) {
            var rLi = (rL + 0.5f).toNumber();
            var rRi = (rR + 0.5f).toNumber();
            dc.fillCircle((xL + 0.5f).toNumber(), (yL + 0.5f).toNumber(), rLi);
            dc.fillCircle((xR + 0.5f).toNumber(), (yR + 0.5f).toNumber(), rRi);
            dc.fillRectangle((xL + 0.5f).toNumber(), (yR + 0.5f).toNumber(), (xR - xL + 0.5f).toNumber(), rRi);
        } else {
            var segL = 12;
            var segR = 10;
            var pts = new Array<[Numeric, Numeric]>[segL + segR + 2];
            var idx = 0;
            for (var i = 0; i <= segL; i++) {
                var deg = 10.9f + (270.0f - 10.9f) * i.toFloat() / segL.toFloat();
                var rad = Math.toRadians(deg);
                pts[idx] = [
                    (xL + rL * Math.cos(rad) + 0.5f).toNumber(),
                    (yL - rL * Math.sin(rad) + 0.5f).toNumber()
                ];
                idx++;
            }
            for (var j = 0; j <= segR; j++) {
                var deg2 = 270.0f + (484.29f - 270.0f) * j.toFloat() / segR.toFloat();
                var rad2 = Math.toRadians(deg2);
                pts[idx] = [
                    (xR + rR * Math.cos(rad2) + 0.5f).toNumber(),
                    (yR - rR * Math.sin(rad2) + 0.5f).toNumber()
                ];
                idx++;
            }
            drawClosedPolyline(dc, pts, 2);
        }
    }

    function drawCloudIcon(dc as Graphics.Dc, cx as Float, cy as Float, sz as Float, color as Number, isAod as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (!isAod) {
            var rMid = (sz * 0.42f + 0.5f).toNumber();
            var rL   = (sz * 0.31f + 0.5f).toNumber();
            var rR   = (sz * 0.28f + 0.5f).toNumber();
            var baseY = cy + sz * 0.26f;
            dc.fillCircle((cx - sz * 0.06f + 0.5f).toNumber(), (cy - sz * 0.10f + 0.5f).toNumber(), rMid);
            dc.fillCircle((cx - sz * 0.44f + 0.5f).toNumber(), (cy + sz * 0.04f + 0.5f).toNumber(), rL);
            dc.fillCircle((cx + sz * 0.40f + 0.5f).toNumber(), (cy + sz * 0.06f + 0.5f).toNumber(), rR);
            var rx = (cx - sz * 0.48f).toNumber();
            var rw = (sz * 0.94f + 0.5f).toNumber();
            var rh = (sz * 0.32f + 0.5f).toNumber();
            dc.fillRoundedRectangle(rx, (baseY - rh + sz * 0.08f).toNumber(), rw, rh, (rh / 2));
        } else {
            var cPts = [
                [ (cx - sz * 0.52f).toNumber(), (cy + sz * 0.34f).toNumber() ],
                [ (cx + sz * 0.46f).toNumber(), (cy + sz * 0.34f).toNumber() ],
                [ (cx + sz * 0.66f).toNumber(), (cy + sz * 0.22f).toNumber() ],
                [ (cx + sz * 0.68f).toNumber(), (cy - sz * 0.02f).toNumber() ],
                [ (cx + sz * 0.50f).toNumber(), (cy - sz * 0.18f).toNumber() ],
                [ (cx + sz * 0.32f).toNumber(), (cy - sz * 0.18f).toNumber() ],
                [ (cx + sz * 0.20f).toNumber(), (cy - sz * 0.44f).toNumber() ],
                [ (cx - sz * 0.10f).toNumber(), (cy - sz * 0.50f).toNumber() ],
                [ (cx - sz * 0.36f).toNumber(), (cy - sz * 0.36f).toNumber() ],
                [ (cx - sz * 0.46f).toNumber(), (cy - sz * 0.14f).toNumber() ],
                [ (cx - sz * 0.68f).toNumber(), (cy - sz * 0.02f).toNumber() ],
                [ (cx - sz * 0.70f).toNumber(), (cy + sz * 0.20f).toNumber() ]
            ];
            drawClosedPolyline(dc, cPts, 2);
        }
    }

    // -------------------------------------------------------------------------
    // Geometry Helpers
    // -------------------------------------------------------------------------
    function drawOpenPolyline(dc as Graphics.Dc, pts as Array<[Numeric, Numeric]>) as Void {
        var n = pts.size();
        for (var i = 0; i < n - 1; i++) {
            var a = pts[i];
            var b = pts[i + 1];
            dc.drawLine(a[0], a[1], b[0], b[1]);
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

    function getHeartOutlineNorm() as Array<[Float, Float]> {
        var norm = _heartOutlineNorm;
        if (norm != null) {
            return norm;
        }
        var segs = 8;
        var out = new Array<[Float, Float]>[segs * 4];
        var idx = 0;
        for (var i = 0; i < segs; i++) {
            var t = i.toFloat() / segs.toFloat();
            out[idx] = cubicBezier(0.0f, -0.52f, 0.26f, -0.96f, 0.98f, -0.82f, 0.98f, -0.20f, t);
            idx++;
        }
        for (var i = 0; i < segs; i++) {
            var t = i.toFloat() / segs.toFloat();
            out[idx] = cubicBezier(0.98f, -0.20f, 0.98f, 0.34f, 0.42f, 0.68f, 0.00f, 0.88f, t);
            idx++;
        }
        for (var i = 0; i < segs; i++) {
            var t = i.toFloat() / segs.toFloat();
            out[idx] = cubicBezier(0.00f, 0.88f, -0.42f, 0.68f, -0.98f, 0.34f, -0.98f, -0.20f, t);
            idx++;
        }
        for (var i = 0; i < segs; i++) {
            var t = i.toFloat() / segs.toFloat();
            out[idx] = cubicBezier(-0.98f, -0.20f, -0.98f, -0.82f, -0.26f, -0.96f, 0.00f, -0.52f, t);
            idx++;
        }
        _heartOutlineNorm = out;
        return out;
    }

    function quadBezier(
        x0 as Float, y0 as Float,
        x1 as Float, y1 as Float,
        x2 as Float, y2 as Float,
        t as Float
    ) as [Float, Float] {
        var u = 1.0f - t;
        var x = u * u * x0 + 2.0f * u * t * x1 + t * t * x2;
        var y = u * u * y0 + 2.0f * u * t * y1 + t * t * y2;
        return [x, y];
    }

    function cubicBezier(
        x0 as Float, y0 as Float,
        x1 as Float, y1 as Float,
        x2 as Float, y2 as Float,
        x3 as Float, y3 as Float,
        t as Float
    ) as [Float, Float] {
        var u = 1.0f - t;
        var uu = u * u;
        var uuu = uu * u;
        var tt = t * t;
        var ttt = tt * t;
        var x = uuu * x0 + 3.0f * uu * t * x1 + 3.0f * u * tt * x2 + ttt * x3;
        var y = uuu * y0 + 3.0f * uu * t * y1 + 3.0f * u * tt * y2 + ttt * y3;
        return [x, y];
    }

}
