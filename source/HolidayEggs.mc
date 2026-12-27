import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

module HolidayEggs {

    const NONE        = 0;
    const XMAS        = 1;
    const NEWYEAR     = 2;
    const HALLOWEEN   = 3;
    const EASTER      = 4;
    const CNY         = 5;
    const DRAGONBOAT  = 6;
    const MIDAUTUMN   = 7;
    const DOUBLETEN   = 8;

    const STICKER_WHITE = 0xF5F7FF;
    const LUNAR_BASE_YEAR = 2025;

    // Daily date cache: detect holiday at most once per calendar day
    var _cachedDayKey as Number  = -1;
    var _cachedHoliday as Number = NONE;

    // Lazy single-holiday geometry cache (null on non-holidays or when disabled -> 0 Heap)
    var _activeHolidayId as Number = NONE;
    var _activeHolidayData as Array or Null = null;

    // Lazy one-time caches for generated parametric contours & star unit directions (cleared on clearCache)
    var _eggNormCache as Array<Numeric> or Null = null;
    var _zongziTriCache as Array<Numeric> or Null = null;
    var _starDirs4 as Array<Float> or Null = null;
    var _starDirs6 as Array<Float> or Null = null;
    var _starDirs12 as Array<Float> or Null = null;

    // Release all cached holiday geometry & parametric contours immediately
    function clearCache() as Void {
        if (_activeHolidayData == null && _activeHolidayId == NONE &&
            _eggNormCache == null && _zongziTriCache == null &&
            _starDirs4 == null && _starDirs6 == null && _starDirs12 == null) {
            return;
        }
        _activeHolidayId = NONE;
        _activeHolidayData = null;
        _eggNormCache = null;
        _zongziTriCache = null;
        _starDirs4 = null;
        _starDirs6 = null;
        _starDirs12 = null;
    }

    function getTodayHoliday() as Number {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var y = now.year as Number;
        var m = now.month as Number;
        var d = now.day as Number;
        var dayKey = y * 10000 + m * 100 + d;

        if (dayKey == _cachedDayKey) {
            return _cachedHoliday;
        }
        _cachedDayKey = dayKey;
        var nextHoliday = detectHoliday(y, m, d);
        _cachedHoliday = nextHoliday;
        if (nextHoliday != _activeHolidayId) {
            clearCache();
        }
        return nextHoliday;
    }

    function detectHoliday(year as Number, month as Number, day as Number) as Number {
        // 1. Christmas Eve & Day (Dec 24-25)
        if (month == 12 && (day == 24 || day == 25)) {
            return XMAS;
        }
        // 2. New Year's Day (Jan 1)
        if (month == 1 && day == 1) {
            return NEWYEAR;
        }
        // 3. Double Ten Day (Oct 10) & Halloween (Oct 30-31)
        if (month == 10 && day == 10) {
            return DOUBLETEN;
        }
        if (month == 10 && (day == 30 || day == 31)) {
            return HALLOWEEN;
        }
        // 4. Lunar festivals (loaded transiently once per day, never retained in RAM)
        var lunarHoliday = detectLunarHoliday(year, month, day);
        if (lunarHoliday != NONE) {
            return lunarHoliday;
        }
        // 5. Easter Sunday (Meeus/Jones/Butcher Gregorian algorithm)
        var easter = computeEaster(year);
        if (month == easter[0] && day == easter[1]) {
            return EASTER;
        }
        return NONE;
    }

    function detectLunarHoliday(year as Number, month as Number, day as Number) as Number {
        var lIdx = year - LUNAR_BASE_YEAR;
        if (lIdx < -1 || lIdx > 15) {
            return NONE;
        }
        try {
            var raw = WatchUi.loadResource(Rez.JsonData.HolidayLunar);
            if (!(raw instanceof Array)) {
                return NONE;
            }
            var tables = raw as Array;
            var cnyArr = getNumArray(tables, 0, 1);
            if (cnyArr != null) {
                var todayJdn = toJdn(year, month, day);
                for (var dy = 0; dy <= 1; dy++) {
                    var idx = (year + dy) - LUNAR_BASE_YEAR;
                    if (idx >= 0 && idx < cnyArr.size()) {
                        var mmdd = cnyArr[idx].toNumber();
                        var cnyJdn = toJdn(year + dy, mmdd / 100, mmdd % 100);
                        var diff = todayJdn - cnyJdn;
                        if (diff >= -1 && diff <= 4) {
                            return CNY;
                        }
                    }
                }
            }
            if (lIdx >= 0) {
                var md = month * 100 + day;
                var dbArr = getNumArray(tables, 1, lIdx + 1);
                if (dbArr != null && md == dbArr[lIdx].toNumber()) {
                    return DRAGONBOAT;
                }
                var maArr = getNumArray(tables, 2, lIdx + 1);
                if (maArr != null && md == maArr[lIdx].toNumber()) {
                    return MIDAUTUMN;
                }
            }
        } catch (ex) {
            DebugLog.logCatch("egg", ex);
        }
        return NONE;
    }

    // Standard Meeus/Jones/Butcher Gregorian Easter Sunday calculation
    function computeEaster(y as Number) as [Number, Number] {
        var a = y % 19;
        var b = y / 100;
        var c = y % 100;
        var d = b / 4;
        var e = b % 4;
        var f = (b + 8) / 25;
        var g = (b - f + 1) / 3;
        var h = (19 * a + b - d - g + 15) % 30;
        var i = c / 4;
        var k = c % 4;
        var l = (32 + 2 * e + 2 * i - h - k) % 7;
        var m = (a + 11 * h + 22 * l) / 451;
        var month = (h + l - 7 * m + 114) / 31;
        var day = ((h + l - 7 * m + 114) % 31) + 1;
        return [month, day];
    }

    // Fliegel-Van Flandern Gregorian date to Julian Day Number for exact cross-month day diffs
    function toJdn(y as Number, m as Number, d as Number) as Number {
        var a = (14 - m) / 12;
        var yy = y + 4800 - a;
        var mm = m + 12 * a - 3;
        return d + (153 * mm + 2) / 5 + 365 * yy + yy / 4 - yy / 100 + yy / 400 - 32045;
    }

    // New Year sun & Halloween ghost peek out from BEHIND the hour ones digit
    function isBehindDigit(holiday as Number) as Boolean {
        return (holiday == NEWYEAR || holiday == HALLOWEEN);
    }

    // Lazy load single holiday JSON resource once per active holiday and cache it
    function ensureHolidayData(holiday as Number) as Array or Null {
        if (holiday == NONE) {
            return null;
        }
        if (_activeHolidayId == holiday && _activeHolidayData != null) {
            return _activeHolidayData;
        }
        clearCache();
        var resId = null;
        if (holiday == XMAS) {
            resId = Rez.JsonData.HolidayXmas;
        } else if (holiday == NEWYEAR) {
            resId = Rez.JsonData.HolidayNewYear;
        } else if (holiday == HALLOWEEN) {
            resId = Rez.JsonData.HolidayHalloween;
        } else if (holiday == EASTER) {
            resId = Rez.JsonData.HolidayEaster;
        } else if (holiday == CNY) {
            resId = Rez.JsonData.HolidayCny;
        } else if (holiday == DRAGONBOAT) {
            resId = Rez.JsonData.HolidayDragonBoat;
        } else if (holiday == MIDAUTUMN) {
            resId = Rez.JsonData.HolidayMidAutumn;
        } else if (holiday == DOUBLETEN) {
            resId = Rez.JsonData.HolidayDoubleTen;
        }
        if (resId == null) {
            return null;
        }
        try {
            var raw = WatchUi.loadResource(resId);
            if (raw instanceof Array) {
                _activeHolidayId = holiday;
                _activeHolidayData = raw as Array;
                return _activeHolidayData;
            }
        } catch (ex) {
            DebugLog.logCatch("egg", ex);
        }
        return null;
    }

    function getNumArray(data as Array, idx as Number, minLen as Number) as Array<Numeric> or Null {
        if (idx < 0 || idx >= data.size()) {
            return null;
        }
        var item = data[idx];
        if (!(item instanceof Array)) {
            return null;
        }
        var arr = item as Array<Numeric>;
        if (arr.size() < minLen) {
            return null;
        }
        return arr;
    }

    // -------------------------------------------------------------------------
    // Sticker-Style Vector Easter Egg Renderers (with white #F5F7FF sticker border)
    // -------------------------------------------------------------------------
    function drawEgg(dc as Graphics.Dc, holiday as Number, cx as Float, cy as Float, sz as Float) as Void {
        var data = ensureHolidayData(holiday);
        if (data == null) {
            return;
        }
        if (holiday == XMAS) {
            drawSantaHat(dc, data, cx, cy, sz);
        } else if (holiday == NEWYEAR) {
            drawNewYearSun(dc, data, cx, cy, sz);
        } else if (holiday == HALLOWEEN) {
            drawHalloweenGhost(dc, data, cx, cy, sz);
        } else if (holiday == EASTER) {
            drawEasterEgg(dc, data, cx, cy, sz);
        } else if (holiday == CNY) {
            drawCnyFirecracker(dc, data, cx, cy, sz);
        } else if (holiday == DRAGONBOAT) {
            drawDragonBoatZongzi(dc, data, cx, cy, sz);
        } else if (holiday == MIDAUTUMN) {
            drawMidAutumnMoon(dc, data, cx, cy, sz);
        } else if (holiday == DOUBLETEN) {
            drawDoubleTenFlag(dc, data, cx, cy, sz);
        }
    }

    function rotPolyCS(
        cx as Float,
        cy as Float,
        sz as Float,
        ca as Float,
        sa as Float,
        pts as Array<Numeric>
    ) as Array<[Numeric, Numeric]> {
        var n = pts.size() / 2;
        var out = new Array<[Numeric, Numeric]>[n];
        for (var i = 0; i < n; i++) {
            var idx = i * 2;
            var lx = pts[idx].toFloat() * sz;
            var ly = pts[idx + 1].toFloat() * sz;
            out[i] = [
                (cx + lx * ca - ly * sa + 0.5f).toNumber(),
                (cy + lx * sa + ly * ca + 0.5f).toNumber()
            ];
        }
        return out;
    }

    function rotPtCS(cx as Float, cy as Float, sz as Float, ca as Float, sa as Float, lx as Float, ly as Float) as [Number, Number] {
        return [
            (cx + (lx * ca - ly * sa) * sz + 0.5f).toNumber(),
            (cy + (lx * sa + ly * ca) * sz + 0.5f).toNumber()
        ];
    }

    // 1. Christmas: Tilted Red & White Santa Hat with fluffy brim & dangling pom-pom
    function drawSantaHat(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var brimXs   = getNumArray(data, 0, 4);
        var brimRs   = getNumArray(data, 1, 4);
        var outerPts = getNumArray(data, 2, 6);
        var bodyPts  = getNumArray(data, 3, 6);
        var hiPts    = getNumArray(data, 4, 6);
        if (brimXs == null || brimRs == null || outerPts == null || bodyPts == null || hiPts == null) {
            return;
        }

        var rad = Math.toRadians(24.0f);
        var ca = Math.cos(rad).toFloat();
        var sa = Math.sin(rad).toFloat();
        var pomPt = rotPtCS(cx, cy, sz, ca, sa, 0.94f, -0.10f);

        // Precompute the 4 brim centers once instead of 3 times
        var brimPts = new Array<[Number, Number]>[4];
        for (var i = 0; i < 4; i++) {
            brimPts[i] = rotPtCS(cx, cy, sz, ca, sa, brimXs[i].toFloat(), 0.44f);
        }

        // White sticker backing
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz, ca, sa, outerPts));
        for (var i = 0; i < 4; i++) {
            dc.fillCircle(brimPts[i][0], brimPts[i][1], ((brimRs[i].toFloat() + 0.16f) * sz + 0.5f).toNumber());
        }
        dc.fillCircle(pomPt[0], pomPt[1], (0.40f * sz + 0.5f).toNumber());

        // Red hat body (rich crimson + highlight facet)
        dc.setColor(0xE53935, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz, ca, sa, bodyPts));

        dc.setColor(0xFF6659, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz, ca, sa, hiPts));

        // Subtle cool-gray shadow under white fur brim & pom-pom for crisp separation
        dc.setColor(0xC8D0E0, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i++) {
            dc.fillCircle(brimPts[i][0], brimPts[i][1], ((brimRs[i].toFloat() + 0.05f) * sz + 0.5f).toNumber());
        }
        dc.fillCircle(pomPt[0], pomPt[1], (0.29f * sz + 0.5f).toNumber());

        // Pure white fluffy brim & dangling pom-pom
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i++) {
            dc.fillCircle(brimPts[i][0], brimPts[i][1], (brimRs[i].toFloat() * sz + 0.5f).toNumber());
        }
        dc.fillCircle(pomPt[0], pomPt[1], (0.24f * sz + 0.5f).toNumber());
    }

    // 2. New Year's Day: Cute Warm Orange-Gold Rising Sun (precomputed ray directions)
    function drawNewYearSun(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var rayCos = getNumArray(data, 0, 8);
        var raySin = getNumArray(data, 1, 8);
        if (rayCos == null || raySin == null) {
            return;
        }

        var icx = cx.toNumber();
        var icy = cy.toNumber();

        // White sticker backing (sunburst silhouette)
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(icx, icy, (0.86f * sz + 0.5f).toNumber());
        var rayBackR = (0.28f * sz + 0.5f).toNumber();
        if (rayBackR < 3) { rayBackR = 3; }
        for (var i = 0; i < 8; i++) {
            var rx = (cx + 0.86f * sz * rayCos[i].toFloat() + 0.5f).toNumber();
            var ry = (cy + 0.86f * sz * raySin[i].toFloat() + 0.5f).toNumber();
            dc.fillCircle(rx, ry, rayBackR);
        }

        // 8 warm orange-gold rounded rays
        var rayPen = (0.22f * sz + 0.5f).toNumber();
        if (rayPen < 3) { rayPen = 3; }
        var rayCap = (rayPen / 2.0f + 0.4f).toNumber();
        dc.setColor(0xFF9800, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(rayPen);
        for (var i = 0; i < 8; i++) {
            var ca = rayCos[i].toFloat();
            var sa = raySin[i].toFloat();
            var rOut = ((i % 2) == 0) ? 0.86f : 0.78f;
            var x0 = (cx + 0.50f * sz * ca + 0.5f).toNumber();
            var y0 = (cy + 0.50f * sz * sa + 0.5f).toNumber();
            var x1 = (cx + rOut * sz * ca + 0.5f).toNumber();
            var y1 = (cy + rOut * sz * sa + 0.5f).toNumber();
            dc.drawLine(x0, y0, x1, y1);
            dc.fillCircle(x1, y1, rayCap);
        }

        // Warm golden disk + soft sunny core + cute specular highlight
        dc.setColor(0xFFA726, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(icx, icy, (0.58f * sz + 0.5f).toNumber());
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(icx, icy, (0.48f * sz + 0.5f).toNumber());
        dc.setColor(0xFFF8E1, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle((cx - 0.16f * sz + 0.5f).toNumber(), (cy - 0.16f * sz + 0.5f).toNumber(), (0.14f * sz + 0.5f).toNumber());
    }

    // 3. Halloween: Cute Chubby Little Ghost peeking from behind hour digit (24 deg tilt, face fully clear)
    function drawHalloweenGhost(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var ghostPts = getNumArray(data, 0, 6);
        if (ghostPts == null) {
            return;
        }

        var rad = Math.toRadians(24.0f);
        var ca = Math.cos(rad).toFloat();
        var sa = Math.sin(rad).toFloat();

        // White sticker outer border
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz * 1.24f, ca, sa, ghostPts));

        // Crisp dark purple-slate outline so white ghost pops cleanly on both sticker edge & digits
        dc.setColor(0x2B263D, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz * 1.07f, ca, sa, ghostPts));

        // Pure white chubby ghost body
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz * 0.94f, ca, sa, ghostPts));

        // Rosy blush cheeks (placed high enough to remain 100% clear across all digits 0-9)
        dc.setColor(0xFF8FA3, Graphics.COLOR_TRANSPARENT);
        var cheekR = (0.13f * sz + 0.5f).toNumber();
        if (cheekR < 2) { cheekR = 2; }
        var lc = rotPtCS(cx, cy, sz, ca, sa, -0.36f, -0.02f);
        var rc = rotPtCS(cx, cy, sz, ca, sa,  0.36f, -0.02f);
        dc.fillCircle(lc[0], lc[1], cheekR);
        dc.fillCircle(rc[0], rc[1], cheekR);

        // Round dark eyes + tiny mouth
        dc.setColor(0x1E1A2D, Graphics.COLOR_TRANSPARENT);
        var eyeR = (0.125f * sz + 0.5f).toNumber();
        if (eyeR < 2) { eyeR = 2; }
        var le = rotPtCS(cx, cy, sz, ca, sa, -0.22f, -0.22f);
        var re = rotPtCS(cx, cy, sz, ca, sa,  0.22f, -0.22f);
        dc.fillCircle(le[0], le[1], eyeR);
        dc.fillCircle(re[0], re[1], eyeR);

        var mo = rotPtCS(cx, cy, sz, ca, sa, 0.00f, 0.02f);
        var moR = (0.08f * sz + 0.5f).toNumber();
        if (moR < 1) { moR = 1; }
        dc.fillCircle(mo[0], mo[1], moR);
    }

    // 4. Easter: Pastel Striped & Polka-Dot Easter Egg
    function drawEasterEgg(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var mintPts = getNumArray(data, 0, 6);
        var pinkPts = getNumArray(data, 1, 6);
        var lavPts  = getNumArray(data, 2, 6);
        var dotXs   = getNumArray(data, 3, 3);
        if (mintPts == null || pinkPts == null || lavPts == null || dotXs == null) {
            return;
        }

        var rad = Math.toRadians(18.0f);
        var ca = Math.cos(rad).toFloat();
        var sa = Math.sin(rad).toFloat();
        var eggNorm = getEggNormPts();
        var innerSz = sz * 0.98f;

        // White sticker border
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz * 1.18f, ca, sa, eggNorm));

        // Soft pastel cream-yellow egg shell
        dc.setColor(0xFFE082, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, innerSz, ca, sa, eggNorm));

        // Upper mint pastel wavy band
        dc.setColor(0x80CBC4, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, innerSz, ca, sa, mintPts));

        // Center pink pastel stripe
        dc.setColor(0xF48FB1, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, innerSz, ca, sa, pinkPts));

        // Lower lavender pastel band
        dc.setColor(0xB39DDB, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, innerSz, ca, sa, lavPts));

        // Cute white polka dots across the pink center band
        dc.setColor(0xFFFDF5, Graphics.COLOR_TRANSPARENT);
        var dotR = (0.095f * sz + 0.5f).toNumber();
        if (dotR < 2) { dotR = 2; }
        for (var i = 0; i < 3; i++) {
            var dp = rotPtCS(cx, cy, innerSz, ca, sa, dotXs[i].toFloat(), 0.13f);
            dc.fillCircle(dp[0], dp[1], dotR);
        }

        // Top soft highlight
        var hi = rotPtCS(cx, cy, innerSz, ca, sa, -0.18f, -0.60f);
        dc.fillCircle(hi[0], hi[1], (0.09f * sz + 0.5f).toNumber());
    }

    function getEggNormPts() as Array<Numeric> {
        var cached = _eggNormCache;
        if (cached != null) {
            return cached;
        }
        var n = 24;
        var pts = new Array<Numeric>[n * 2];
        for (var i = 0; i < n; i++) {
            var th = (2.0 * Math.PI * i) / n;
            var sinT = Math.sin(th);
            var cosT = Math.cos(th);
            // Narrower upper crown (sinT < 0), fuller lower base (sinT > 0)
            var rx = 0.72f * (1.0f + 0.14f * sinT);
            var ry = 0.92f;
            pts[i * 2]     = (rx * cosT).toFloat();
            pts[i * 2 + 1] = (ry * sinT).toFloat();
        }
        _eggNormCache = pts;
        return pts;
    }

    // 5. Lunar New Year (Eve to Day 5): Red/Gold Diamond Spring Couplet + Festive Firecracker Combo
    function drawCnyFirecracker(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var coupletOuter = getNumArray(data, 0, 6);
        var coupletRed   = getNumArray(data, 1, 6);
        var coupletGold  = getNumArray(data, 2, 6);
        var coupletIn    = getNumArray(data, 3, 6);
        var riOuter      = getNumArray(data, 4, 6);
        var riInner      = getNumArray(data, 5, 6);
        var fcOuter      = getNumArray(data, 6, 6);
        var fcDark       = getNumArray(data, 7, 6);
        var fcBody       = getNumArray(data, 8, 6);
        var fcHi         = getNumArray(data, 9, 6);
        var fcTopBand    = getNumArray(data, 10, 6);
        var fcBotBand    = getNumArray(data, 11, 6);
        var fcDiamond    = getNumArray(data, 12, 6);
        if (coupletOuter == null || coupletRed == null || coupletGold == null || coupletIn == null ||
            riOuter == null || riInner == null || fcOuter == null || fcDark == null ||
            fcBody == null || fcHi == null || fcTopBand == null || fcBotBand == null || fcDiamond == null) {
            return;
        }

        // Left-lower tilted diamond Spring Couplet ("春") + Right-upper tilted Firecracker with spark
        var cCx = cx - 0.46f * sz;
        var cCy = cy + 0.08f * sz;
        var cRad = Math.toRadians(-8.0f);
        var cCa = Math.cos(cRad).toFloat();
        var cSa = Math.sin(cRad).toFloat();

        var fCx = cx + 0.42f * sz;
        var fCy = cy + 0.02f * sz;
        var fRad = Math.toRadians(26.0f);
        var fCa = Math.cos(fRad).toFloat();
        var fSa = Math.sin(fRad).toFloat();
        var fSz = sz * 0.86f;
        var sparkPt = rotPtCS(fCx, fCy, fSz, fCa, fSa, 0.12f, -0.92f);

        // Unified white sticker backing covering both Couplet and Firecracker
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cCx, cCy, sz, cCa, cSa, coupletOuter));
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcOuter));
        dc.fillCircle(sparkPt[0], sparkPt[1], (0.42f * fSz + 0.5f).toNumber());

        // --- A. Diamond Spring Couplet (Red #D92626 + Gold border #FFD54F + stylized "春") ---
        dc.setColor(0xD92626, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cCx, cCy, sz, cCa, cSa, coupletRed));
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cCx, cCy, sz, cCa, cSa, coupletGold));
        dc.setColor(0xD92626, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cCx, cCy, sz, cCa, cSa, coupletIn));

        // Stylized golden "春" calligraphy strokes (3 horizontals + sweeping left/right + bottom "日")
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        var strokeW = (0.075f * sz + 0.5f).toNumber();
        if (strokeW < 2) { strokeW = 2; }
        dc.setPenWidth(strokeW);
        var s1a = rotPtCS(cCx, cCy, sz, cCa, cSa, -0.17f, -0.25f);
        var s1b = rotPtCS(cCx, cCy, sz, cCa, cSa,  0.17f, -0.25f);
        var s2a = rotPtCS(cCx, cCy, sz, cCa, cSa, -0.15f, -0.12f);
        var s2b = rotPtCS(cCx, cCy, sz, cCa, cSa,  0.15f, -0.12f);
        var s3a = rotPtCS(cCx, cCy, sz, cCa, cSa, -0.25f,  0.01f);
        var s3b = rotPtCS(cCx, cCy, sz, cCa, cSa,  0.25f,  0.01f);
        var pTop = rotPtCS(cCx, cCy, sz, cCa, cSa,  0.00f, -0.34f);
        var pL   = rotPtCS(cCx, cCy, sz, cCa, cSa, -0.27f,  0.18f);
        var pMid = rotPtCS(cCx, cCy, sz, cCa, cSa,  0.04f, -0.02f);
        var pR   = rotPtCS(cCx, cCy, sz, cCa, cSa,  0.27f,  0.18f);
        dc.drawLine(s1a[0], s1a[1], s1b[0], s1b[1]);
        dc.drawLine(s2a[0], s2a[1], s2b[0], s2b[1]);
        dc.drawLine(s3a[0], s3a[1], s3b[0], s3b[1]);
        dc.drawLine(pTop[0], pTop[1], pL[0], pL[1]);
        dc.drawLine(pMid[0], pMid[1], pR[0], pR[1]);
        dc.fillPolygon(rotPolyCS(cCx, cCy, sz, cCa, cSa, riOuter));
        dc.setColor(0xD92626, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cCx, cCy, sz, cCa, cSa, riInner));

        // --- B. Festive Red & Gold Firecracker slightly overlapping Couplet right edge ---
        dc.setColor(0xB71C1C, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcDark));
        dc.setColor(0xE53935, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcBody));
        dc.setColor(0xFF6659, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcHi));
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcTopBand));
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcBotBand));
        dc.fillPolygon(rotPolyCS(fCx, fCy, fSz, fCa, fSa, fcDiamond));

        // Fuse wire + golden starburst spark
        var f0 = rotPtCS(fCx, fCy, fSz, fCa, fSa, 0.00f, -0.57f);
        var f1 = rotPtCS(fCx, fCy, fSz, fCa, fSa, 0.09f, -0.84f);
        dc.setColor(0x5D4037, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(f0[0], f0[1], f1[0], f1[1]);

        var sx = sparkPt[0].toFloat();
        var sy = sparkPt[1].toFloat();
        dc.setColor(0xFF8F00, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(buildStarPoly(sx, sy, 0.34f * fSz, 0.14f * fSz, 6));
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(buildStarPoly(sx, sy, 0.26f * fSz, 0.11f * fSz, 6));
        dc.setColor(0xFFFDE7, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(sparkPt[0], sparkPt[1], (0.10f * fSz + 0.5f).toNumber());
    }

    // 6. Dragon Boat Festival: Plump Traditional Taiwanese Bamboo-Leaf Zongzi (wide & squat, hemp twine + knot tails)
    function drawDragonBoatZongzi(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var foldPts = getNumArray(data, 0, 6);
        if (foldPts == null) {
            return;
        }

        var rad = Math.toRadians(12.0f);
        var ca = Math.cos(rad).toFloat();
        var sa = Math.sin(rad).toFloat();
        var triNorm = getRoundedTriNormPts();
        var innerSz = sz * 0.99f;
        var tailA = rotPtCS(cx, cy, sz, ca, sa, 0.54f, -0.46f);
        var tailB = rotPtCS(cx, cy, sz, ca, sa, 0.72f, -0.22f);

        // White sticker backing (follows plump wide triangle + hemp string tails)
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz * 1.18f, ca, sa, triNorm));
        dc.fillCircle(tailA[0], tailA[1], (0.20f * sz + 0.5f).toNumber());
        dc.fillCircle(tailB[0], tailB[1], (0.20f * sz + 0.5f).toNumber());

        // Deep warm bamboo-leaf green base (#48703A)
        dc.setColor(0x48703A, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, innerSz, ca, sa, triNorm));

        // Overlapping diagonal lighter bamboo-leaf fold (#679652) across upper-left to bottom-right
        dc.setColor(0x679652, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, innerSz, ca, sa, foldPts));

        // Soft dark-green leaf fold shadow seam (#2F4F26)
        var seam0 = rotPtCS(cx, cy, innerSz, ca, sa, -0.26f, -0.28f);
        var seam1 = rotPtCS(cx, cy, innerSz, ca, sa,  0.14f,  0.58f);
        dc.setColor(0x2F4F26, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(seam0[0], seam0[1], seam1[0], seam1[1]);

        // Secondary delicate bamboo leaf vein on right fold
        var vein0 = rotPtCS(cx, cy, innerSz, ca, sa,  0.16f, -0.34f);
        var vein1 = rotPtCS(cx, cy, innerSz, ca, sa,  0.64f,  0.52f);
        dc.setColor(0x4E7A3E, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(vein0[0], vein0[1], vein1[0], vein1[1]);

        // Cream/hemp twine (#F5E8C8) tightly binding the plump zongzi body (2 crossed cords)
        var sPen = (0.115f * sz + 0.5f).toNumber();
        if (sPen < 2) { sPen = 2; }
        var knotPt = rotPtCS(cx, cy, innerSz, ca, sa, 0.24f, -0.10f);

        // Subtle warm-brown cord shadow for tactile depth
        dc.setColor(0xB8A378, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(sPen + 1);
        var h0 = rotPtCS(cx, cy, innerSz, ca, sa, -0.78f,  0.14f);
        var h1 = rotPtCS(cx, cy, innerSz, ca, sa,  0.76f,  0.16f);
        var d0 = rotPtCS(cx, cy, innerSz, ca, sa, -0.32f, -0.46f);
        var d1 = rotPtCS(cx, cy, innerSz, ca, sa,  0.54f,  0.58f);
        dc.drawLine(h0[0], h0[1], h1[0], h1[1]);
        dc.drawLine(d0[0], d0[1], d1[0], d1[1]);

        // Main hemp twine (#F5E8C8)
        dc.setColor(0xF5E8C8, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(sPen);
        dc.drawLine(h0[0], h0[1], h1[0], h1[1]);
        dc.drawLine(d0[0], d0[1], d1[0], d1[1]);

        // Side hemp knot + two short forked twine tails sticking out from upper-right
        dc.setPenWidth(2);
        dc.drawLine(knotPt[0], knotPt[1], tailA[0], tailA[1]);
        dc.drawLine(knotPt[0], knotPt[1], tailB[0], tailB[1]);

        dc.setColor(0xC9B58C, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(knotPt[0], knotPt[1], (0.15f * sz + 0.5f).toNumber());
        dc.setColor(0xF5E8C8, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(knotPt[0], knotPt[1], (0.11f * sz + 0.5f).toNumber());
    }

    function getRoundedTriNormPts() as Array<Numeric> {
        var cached = _zongziTriCache;
        if (cached != null) {
            return cached;
        }
        // Wide, squat plump triangular zongzi (width ~1.35x height, soft rounded corners)
        var verts = [
            [ 0.00f, -0.78f],
            [ 1.06f,  0.62f],
            [-1.06f,  0.62f]
        ];
        var n = 3;
        var segs = 7;
        var corner = 0.34f;
        var out = new Array<Numeric>[n * (segs + 1) * 2];
        var idx = 0;
        for (var i = 0; i < n; i++) {
            var prev = verts[(i + n - 1) % n];
            var curr = verts[i];
            var next = verts[(i + 1) % n];
            var sx = curr[0] + (prev[0] - curr[0]) * corner;
            var sy = curr[1] + (prev[1] - curr[1]) * corner;
            var ex = curr[0] + (next[0] - curr[0]) * corner;
            var ey = curr[1] + (next[1] - curr[1]) * corner;
            for (var s = 0; s <= segs; s++) {
                var t = s.toFloat() / segs.toFloat();
                var u = 1.0f - t;
                out[idx]     = u * u * sx + 2.0f * u * t * curr[0] + t * t * ex;
                out[idx + 1] = u * u * sy + 2.0f * u * t * curr[1] + t * t * ey;
                idx += 2;
            }
        }
        _zongziTriCache = out;
        return out;
    }

    // 7. Mid-Autumn Festival: Warm Golden Full Moon with Cute White Jade Rabbit & Twinkling Star
    function drawMidAutumnMoon(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var ear1Pts = getNumArray(data, 0, 6);
        var ear2Pts = getNumArray(data, 1, 6);
        if (ear1Pts == null || ear2Pts == null) {
            return;
        }

        var icx = cx.toNumber();
        var icy = cy.toNumber();
        var starX = cx + 0.68f * sz;
        var starY = cy - 0.68f * sz;

        // White sticker outer border (moon + top-right star halo)
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(icx, icy, (1.02f * sz + 0.5f).toNumber());
        dc.fillCircle(starX.toNumber(), starY.toNumber(), (0.34f * sz + 0.5f).toNumber());

        // Warm golden full moon (outer amber rim + glowing gold interior + soft upper gleam)
        dc.setColor(0xFFA000, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(icx, icy, (0.86f * sz + 0.5f).toNumber());
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(icx, icy, (0.76f * sz + 0.5f).toNumber());
        dc.setColor(0xFFE57F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle((cx - 0.14f * sz + 0.5f).toNumber(), (cy - 0.18f * sz + 0.5f).toNumber(), (0.48f * sz + 0.5f).toNumber());

        // Subtle warm-amber drop shadow under white rabbit for sharp silhouette clarity
        dc.setColor(0xE68900, Graphics.COLOR_TRANSPARENT);
        drawRabbitSilhouette(dc, ear1Pts, ear2Pts, cx + 0.04f * sz, cy + 0.05f * sz, sz);

        // Cute white Jade Rabbit silhouette (sitting left-facing with twin tall ears & fluffy tail)
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        drawRabbitSilhouette(dc, ear1Pts, ear2Pts, cx, cy, sz);

        // Twinkling 4-point star at upper right
        dc.setColor(0xFF9800, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(buildStarPoly(starX, starY, 0.28f * sz, 0.09f * sz, 4));
        dc.setColor(0xFFFDE7, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(buildStarPoly(starX, starY, 0.21f * sz, 0.07f * sz, 4));
    }

    function drawRabbitSilhouette(
        dc as Graphics.Dc,
        ear1Pts as Array<Numeric>,
        ear2Pts as Array<Numeric>,
        cx as Float,
        cy as Float,
        sz as Float
    ) as Void {
        // Plump sitting body
        dc.fillEllipse(
            (cx + 0.06f * sz + 0.5f).toNumber(),
            (cy + 0.24f * sz + 0.5f).toNumber(),
            (0.32f * sz + 0.5f).toNumber(),
            (0.24f * sz + 0.5f).toNumber()
        );
        // Round head facing left
        dc.fillCircle(
            (cx - 0.16f * sz + 0.5f).toNumber(),
            (cy - 0.04f * sz + 0.5f).toNumber(),
            (0.20f * sz + 0.5f).toNumber()
        );
        // Twin tall rabbit ears angled slightly back (0 deg: ca=1, sa=0)
        dc.fillPolygon(rotPolyCS(cx, cy, sz, 1.0f, 0.0f, ear1Pts));
        dc.fillPolygon(rotPolyCS(cx, cy, sz, 1.0f, 0.0f, ear2Pts));
        // Fluffy little cotton tail on right
        dc.fillCircle(
            (cx + 0.39f * sz + 0.5f).toNumber(),
            (cy + 0.24f * sz + 0.5f).toNumber(),
            (0.11f * sz + 0.5f).toNumber()
        );
    }

    // 8. Double Ten Day (Oct 10): Taiwan Flag (3:2 Blue Sky, 12-Ray White Sun, Crimson Ground + Gold Pole)
    function drawDoubleTenFlag(dc as Graphics.Dc, data as Array, cx as Float, cy as Float, sz as Float) as Void {
        var outerPts = getNumArray(data, 0, 6);
        var redPts   = getNumArray(data, 1, 6);
        var bluePts  = getNumArray(data, 2, 6);
        if (outerPts == null || redPts == null || bluePts == null) {
            return;
        }

        var rad = Math.toRadians(12.0f);
        var ca = Math.cos(rad).toFloat();
        var sa = Math.sin(rad).toFloat();
        var finialPt = rotPtCS(cx, cy, sz, ca, sa, -0.84f, -0.82f);
        var poleBot  = rotPtCS(cx, cy, sz, ca, sa, -0.84f,  0.88f);

        // White sticker outer border covering flag + golden pole + finial ball
        dc.setColor(STICKER_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz, ca, sa, outerPts));
        dc.fillCircle(finialPt[0], finialPt[1], (0.28f * sz + 0.5f).toNumber());
        dc.fillCircle(poleBot[0], poleBot[1], (0.20f * sz + 0.5f).toNumber());

        // Golden flag pole + top finial ball
        var poleW = (0.12f * sz + 0.5f).toNumber();
        if (poleW < 2) { poleW = 2; }
        dc.setColor(0xD4A24C, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(poleW);
        dc.drawLine(finialPt[0], finialPt[1], poleBot[0], poleBot[1]);
        dc.setColor(0xFFD54F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(finialPt[0], finialPt[1], (0.14f * sz + 0.5f).toNumber());

        // Exact 3:2 flag body: crimson red ground + exact 1/4 Blue Sky canton
        dc.setColor(0xDE1E2A, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz, ca, sa, redPts));
        dc.setColor(0x0A248A, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(rotPolyCS(cx, cy, sz, ca, sa, bluePts));

        // White Sun centered in Blue Sky: 12 sharp white rays + blue ring + solid white disk
        var sunPt = rotPtCS(cx, cy, sz, ca, sa, -0.345f, -0.37f);
        var sx = sunPt[0].toFloat();
        var sy = sunPt[1].toFloat();
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(buildStarPoly(sx, sy, 0.23f * sz, 0.125f * sz, 12));
        dc.setColor(0x0A248A, Graphics.COLOR_TRANSPARENT);
        var ringR = (0.135f * sz + 0.5f).toNumber();
        if (ringR < 2) { ringR = 2; }
        dc.fillCircle(sunPt[0], sunPt[1], ringR);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        var coreR = (0.10f * sz + 0.5f).toNumber();
        if (coreR < 2) { coreR = 2; }
        dc.fillCircle(sunPt[0], sunPt[1], coreR);
    }

    function getStarUnitDirs(points as Number) as Array<Float> {
        if (points == 4 && _starDirs4 != null) {
            return _starDirs4 as Array<Float>;
        } else if (points == 6 && _starDirs6 != null) {
            return _starDirs6 as Array<Float>;
        } else if (points == 12 && _starDirs12 != null) {
            return _starDirs12 as Array<Float>;
        }
        var total = points * 2;
        var dirs = new Array<Float>[total * 2];
        for (var i = 0; i < total; i++) {
            var a = (Math.PI * i) / points - Math.PI / 2.0;
            dirs[i * 2]     = Math.cos(a).toFloat();
            dirs[i * 2 + 1] = Math.sin(a).toFloat();
        }
        if (points == 4) {
            _starDirs4 = dirs;
        } else if (points == 6) {
            _starDirs6 = dirs;
        } else if (points == 12) {
            _starDirs12 = dirs;
        }
        return dirs;
    }

    function buildStarPoly(cx as Float, cy as Float, rOuter as Float, rInner as Float, points as Number) as Array<[Numeric, Numeric]> {
        var dirs = getStarUnitDirs(points);
        var total = dirs.size() / 2;
        var poly = new Array<[Numeric, Numeric]>[total];
        for (var i = 0; i < total; i++) {
            var r = ((i % 2) == 0) ? rOuter : rInner;
            var idx = i * 2;
            poly[i] = [
                (cx + r * dirs[idx] + 0.5f).toNumber(),
                (cy + r * dirs[idx + 1] + 0.5f).toNumber()
            ];
        }
        return poly;
    }

}
