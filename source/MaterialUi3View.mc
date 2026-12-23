import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Application.Storage;
import Toybox.Application.WatchFaceConfig;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class MaterialUi3View extends WatchUi.WatchFace {
    // -------------------------------------------------------------------------
    // Fixed 9 Material 3 Expressive Preset Palettes
    // Layout per palette (18 entries):
    // [0] dateColor, [1] battArcColor, [2] battTrackColor, [3] battTextColor,
    // [4] hourColor, [5] minColor, [6] secPillBg, [7] secPillText,
    // [8] chip1Bg, [9] chip1Fg, [10] chip2Bg, [11] chip2Fg, [12] chip3Bg, [13] chip3Fg,
    // [14] stepCapsuleBg, [15] stepTextColor, [16] stepWaveActive, [17] stepWaveTrack
    // -------------------------------------------------------------------------
    private const THEME_COUNT = 9;
    private const THEME_FROST_BLUE = 8;
    private const COLOR_DATE_WEEKEND = 0xFF7B89;
    private const STORAGE_LAST_WFC_STYLE = "LastWfcStyleId";

    private const THEME_PALETTES as Array<Array<Number>> = [
        // 0: Lavender Mono
        [
            0xD8D6E7, 0xCBC6E4, 0x2B2936, 0xC7C7E1,
            0xC7C1E2, 0xD9D1FA, 0xEEEEFB, 0x2F3345,
            0xC6C0F1, 0x352F61, 0xD9D2FB, 0x432E54, 0x9CB0C7, 0x142845,
            0x222337, 0xDDDEF2, 0xD4D2F1, 0x535569
        ],
        // 1: Mint Lime
        [
            0xE3E8DB, 0xB2E5C9, 0x272827, 0xB4E1C7,
            0xACE4CB, 0xC4EE92, 0xE9F7E4, 0x182F1F,
            0xA8E4C2, 0x0E3C25, 0xC1EA91, 0x163215, 0xDDEDD2, 0x17301D,
            0x1D2F20, 0xDFF1DA, 0xA7DFC2, 0x4F6152
        ],
        // 2: Warm Cream Coral
        [
            0xF4EED9, 0xF8EBD1, 0x332A26, 0xF1EAD5,
            0xFAE8C6, 0xE69B83, 0xFAEBCC, 0x2D1B0E,
            0xF9E9CF, 0x7B352B, 0xF9AD9E, 0x6A2419, 0xDECEBB, 0x7E4C19,
            0x311F17, 0xF5E7D5, 0xF4E0B3, 0x645244
        ],
        // 3: Sakura Lilac
        [
            0xEECBC8, 0xFB9EB2, 0x42232D, 0xECA6B5,
            0xFE98AD, 0xD3A8F8, 0xFCD5CE, 0x4B1B2E,
            0xFEB2C5, 0x5D1B37, 0xDFBAF9, 0x541C3B, 0xFCBAA5, 0x561A28,
            0x391324, 0xF8D6D1, 0xF79CAE, 0x6A4848
        ],
        // 4: Lavender Mint
        [
            0xDECEF0, 0xB2EACB, 0x262827, 0xB4E4CC,
            0xC7B4F4, 0xA5ECBF, 0xE6CBFC, 0x371D58,
            0xD3B6F8, 0x412570, 0xA8ECC1, 0x621B4F, 0xE3C6FD, 0x151E4B,
            0x2D1D48, 0xE8D6F9, 0xB4E5C5, 0x534F63
        ],
        // 5: Cornflower Coral
        [
            0xEFEADB, 0x92B1E4, 0x212638, 0xA6BDE2,
            0x89AAE0, 0xFE8F76, 0xFCF4E2, 0x172131,
            0xA0C1F3, 0x0F2A51, 0xFDB1A4, 0x511B1A, 0xADE0FD, 0x052C4B,
            0x172545, 0xE2E7E9, 0xEFA491, 0x5A505B
        ],
        // 6: Butter Mint
        [
            0xF5EFDC, 0xB0E5C9, 0x2B2D28, 0xB4E1C9,
            0xFDE28E, 0x8FDDAD, 0xE4F8E6, 0x13311F,
            0xA8E4C2, 0x0B3B23, 0xFEEBB1, 0xCB663F, 0xA1D7D5, 0x013142,
            0x143826, 0xDFF2DE, 0xF5E29C, 0x546849
        ],
        // 7: Lime Periwinkle
        [
            0xE0E4CB, 0xD7EB84, 0x2C2F22, 0xDFED9C,
            0xD1E85A, 0xB6C0FB, 0xEBF1C9, 0x3F441C,
            0xE0F271, 0x334204, 0xB7C4FA, 0x3A2657, 0xA6DEED, 0x023048,
            0x1E2E13, 0xE7EFCF, 0xD0E678, 0x51613C
        ],
        // 8: Frost Blue (diagonal sky/mist blue digits with crisp black cutout overlap)
        [
            0xDCE9F8, 0x9EC6EC, 0x222E3D, 0xCFE2F5,
            0x81AFDE, 0x6695C2, 0xE2EEFC, 0x162A42,
            0xA6C9EC, 0x142C4A, 0x8BB6E0, 0x10253E, 0xC7DDF2, 0x142B46,
            0x162436, 0xE0EEFC, 0x9BC5EB, 0x40546B
        ]
    ];

    // Active settings state
    private var _themeIndex as Number = 0;
    private var _holidayEggsEnabled as Boolean = true;
    private var _slotTopArc as Number = DataFields.DATA_BATTERY;
    private var _slotBottomWave as Number = DataFields.DATA_STEPS;
    private var _slotChipTop as Number = DataFields.DATA_BODY_BATTERY;
    private var _slotChipMid as Number = DataFields.DATA_HEART_RATE;
    private var _slotChipBot as Number = DataFields.DATA_WEATHER;
    private var _calorieGoal as Number = 2000;
    private var _dualTimeOffset as Number = 0;

    // Precomputed active theme colors
    private var _cDate as Number      = 0xD8D6E7;
    private var _cBattArc as Number   = 0xCBC6E4;
    private var _cBattTrk as Number   = 0x2B2936;
    private var _cBattTxt as Number   = 0xC7C7E1;
    private var _cHour as Number      = 0xC7C1E2;
    private var _cMin as Number       = 0xD9D1FA;
    private var _cSecBg as Number     = 0xEEEEFB;
    private var _cSecTxt as Number    = 0x2F3345;
    private var _cChip1Bg as Number   = 0xC6C0F1;
    private var _cChip1Fg as Number   = 0x352F61;
    private var _cChip2Bg as Number   = 0xD9D2FB;
    private var _cChip2Fg as Number   = 0x432E54;
    private var _cChip3Bg as Number   = 0x9CB0C7;
    private var _cChip3Fg as Number   = 0x142845;
    private var _cStepBg as Number    = 0x222337;
    private var _cStepTxt as Number   = 0xDDDEF2;
    private var _cWaveAct as Number   = 0xD4D2F1;
    private var _cWaveTrk as Number   = 0x535569;

    // Precomputed dimmed AOD colors (low luminance for AMOLED burn-in protection)
    private var _aodDate as Number    = 0x8A8994;
    private var _aodBatt as Number    = 0x737382;
    private var _aodHour as Number    = 0x7B788C;
    private var _aodMin as Number     = 0x87829B;
    private var _aodChip1 as Number   = 0x6F6B87;
    private var _aodChip2 as Number   = 0x7E7A92;
    private var _aodChip3 as Number   = 0x5B6673;
    private var _aodStepTxt as Number = 0x858591;
    private var _aodWaveAct as Number = 0x7B7A8C;
    private var _aodWaveTrk as Number = 0x33323A;

    private var _isSleeping as Boolean = false;

    // Cached radial date glyph metrics (recomputed only when date string or spacing changes)
    private var _cachedDateText as String = "";
    private var _cachedDateWidths as Array<Float> = [] as Array<Float>;
    private var _cachedDateTotalPx as Float = 0.0f;
    private var _cachedDateExtraPx as Float = -1.0f;

    // Layout metrics (computed dynamically for 390x390 vivoactive 6, 416x416 fr265 & 454x454 venu 3)
    private var _w as Number = 390;
    private var _h as Number = 390;
    private var _cx as Float = 195.0f;
    private var _cy as Float = 195.0f;
    private var _r as Float  = 195.0f;

    // Fonts
    private var _fontTimeOutline as WatchUi.FontResource or Null = null;
    private var _fontTime as WatchUi.FontResource or Null = null;
    private var _fontTimeMask as WatchUi.FontResource or Null = null;
    private var _fontSec as WatchUi.FontResource or Null = null;
    private var _fontDate as Graphics.VectorFont or Null = null;
    private var _fontArc as Graphics.VectorFont or Null = null;
    private var _fontWidget as Graphics.FontType = Graphics.FONT_SMALL;
    private var _fontWidgetCompact as Graphics.FontType = Graphics.FONT_XTINY;
    private var _fontSteps as Graphics.FontType = Graphics.FONT_TINY;

    // Precomputed Classic 3-chip M3 Expressive native-circle geometry
    private var _bbCx as Float            = 278.0f;
    private var _hrCx as Float            = 278.0f;
    private var _wxCx as Float            = 278.0f;
    private var _bbCy as Float            = 120.0f;
    private var _hrCy as Float            = 207.0f;
    private var _wxCy as Float            = 277.0f;
    private var _chipR as Float           = 41.0f;
    private var _chipRInt as Number       = 41;
    private var _pillRyInt as Number      = 22;
    private var _cookie8Off as Number     = 26;
    private var _cookie8Diag as Number    = 18;
    private var _cookie8R as Number       = 15;
    private var _cookie8CenterR as Number = 34;
    private var _clover4Off as Number     = 17;
    private var _clover4R as Number       = 24;

    private const WEEKDAYS as Array<String> = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    private const MONTHS as Array<String>   = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize() {
        WatchFace.initialize();
        reloadConfig();
    }

    // -------------------------------------------------------------------------
    // Configuration & Dual-Source Sync (Properties + WatchFaceConfig + Storage)
    // -------------------------------------------------------------------------
    function reloadConfig() as Void {
        readSlotAndMiscProperties();

        var propTheme = readNumberProperty("ThemePreset", 0);
        var themeIdx = propTheme;

        // Only override ThemePreset with WatchFaceConfig.styleId if the user actually
        // changed styleId on the native watch editor since the last recorded styleId.
        // This prevents phone App / Menu2 ThemePreset changes from reverting on onShow/onLayout.
        try {
            if ((Application has :WatchFaceConfig) && (Application.WatchFaceConfig has :getSettings)) {
                var cfg = Application.WatchFaceConfig.getSettings(null);
                if (cfg != null && cfg.styleId != null) {
                    var wfcSid = cfg.styleId as Number;
                    if (wfcSid >= 0 && wfcSid < THEME_COUNT) {
                        var lastWfc = readLastWfcStyleId();
                        if (lastWfc == null || lastWfc != wfcSid) {
                            themeIdx = wfcSid;
                            writeLastWfcStyleId(wfcSid);
                            writeNumberProperty("ThemePreset", wfcSid);
                        }
                    }
                }
            }
        } catch (ex) {
        }

        applyTheme(themeIdx);
    }

    function onAppSettingsChanged() as Void {
        readSlotAndMiscProperties();
        var themeIdx = readNumberProperty("ThemePreset", _themeIndex);
        applyTheme(themeIdx);
    }

    function applyConfig(cfg as WatchFaceConfig.Settings) as Void {
        try {
            var sid = cfg.styleId;
            if (sid != null) {
                var idx = sid as Number;
                applyTheme(idx);
                writeLastWfcStyleId(_themeIndex);
                writeNumberProperty("ThemePreset", _themeIndex);
            }
        } catch (ex) {
        }
    }

    private function readSlotAndMiscProperties() as Void {
        readHolidayProperty();

        _slotTopArc = DataFields.sanitizeProgressField(
            readNumberProperty("SlotTopArc", DataFields.DATA_BATTERY),
            DataFields.DATA_BATTERY
        );
        _slotBottomWave = DataFields.sanitizeProgressField(
            readNumberProperty("SlotBottomWave", DataFields.DATA_STEPS),
            DataFields.DATA_STEPS
        );
        _slotChipTop = DataFields.sanitizeChipField(
            readNumberProperty("SlotChipTop", DataFields.DATA_BODY_BATTERY),
            DataFields.DATA_BODY_BATTERY
        );
        _slotChipMid = DataFields.sanitizeChipField(
            readNumberProperty("SlotChipMid", DataFields.DATA_HEART_RATE),
            DataFields.DATA_HEART_RATE
        );
        _slotChipBot = DataFields.sanitizeChipField(
            readNumberProperty("SlotChipBot", DataFields.DATA_WEATHER),
            DataFields.DATA_WEATHER
        );

        var cg = readNumberProperty("CalorieGoal", 2000);
        if (cg < 500) { cg = 500; }
        if (cg > 10000) { cg = 10000; }
        _calorieGoal = cg;

        var dOff = readNumberProperty("DualTimeOffset", 0);
        if (dOff < -12) { dOff = -12; }
        if (dOff > 14) { dOff = 14; }
        _dualTimeOffset = dOff;

        DataFields.syncSubscriptions([
            _slotTopArc,
            _slotBottomWave,
            _slotChipTop,
            _slotChipMid,
            _slotChipBot
        ] as Array<Number>);
    }

    private function readLastWfcStyleId() as Number or Null {
        try {
            if (Application has :Storage) {
                var v = Storage.getValue(STORAGE_LAST_WFC_STYLE);
                if (v instanceof Number) {
                    return v as Number;
                }
            }
        } catch (ex) {
        }
        return null;
    }

    private function writeLastWfcStyleId(sid as Number) as Void {
        try {
            if (Application has :Storage) {
                Storage.setValue(STORAGE_LAST_WFC_STYLE, sid);
            }
        } catch (ex) {
        }
    }

    private function writeNumberProperty(key as String, val as Number) as Void {
        try {
            if (Application has :Properties) {
                Properties.setValue(key, val);
            }
        } catch (ex) {
        }
    }

    private function applyTheme(idx as Number) as Void {
        if (idx < 0 || idx >= THEME_COUNT) {
            idx = 0;
        }
        _themeIndex = idx;
        var p = THEME_PALETTES[idx];

        _cDate    = p[0];
        _cBattArc = p[1];
        _cBattTrk = p[2];
        _cBattTxt = p[3];
        _cHour    = p[4];
        _cMin     = p[5];
        _cSecBg   = p[6];
        _cSecTxt  = p[7];
        _cChip1Bg = p[8];
        _cChip1Fg = p[9];
        _cChip2Bg = p[10];
        _cChip2Fg = p[11];
        _cChip3Bg = p[12];
        _cChip3Fg = p[13];
        _cStepBg  = p[14];
        _cStepTxt = p[15];
        _cWaveAct = p[16];
        _cWaveTrk = p[17];

        // Compute muted low-OPR AOD colors matching the AOD reference artwork
        _aodDate    = ColorUtils.mix(0x000000, _cDate,    0.64f);
        _aodBatt    = ColorUtils.mix(0x000000, _cBattTxt, 0.58f);
        _aodHour    = ColorUtils.mix(0x000000, _cHour,    0.62f);
        _aodMin     = ColorUtils.mix(0x000000, _cMin,     0.62f);
        _aodChip1   = ColorUtils.mix(0x000000, _cChip1Bg, 0.56f);
        _aodChip2   = ColorUtils.mix(0x000000, _cChip2Bg, 0.58f);
        _aodChip3   = ColorUtils.mix(0x000000, _cChip3Bg, 0.58f);
        _aodStepTxt = ColorUtils.mix(0x000000, _cStepTxt, 0.60f);
        _aodWaveAct = ColorUtils.mix(0x000000, _cWaveAct, 0.58f);
        _aodWaveTrk = ColorUtils.mix(0x000000, _cWaveAct, 0.24f);
    }

    private function readHolidayProperty() as Void {
        try {
            if (!(Application has :Properties)) {
                return;
            }
            var eggVal = Properties.getValue("HolidayEggs");
            if (eggVal instanceof Boolean) {
                _holidayEggsEnabled = eggVal as Boolean;
            } else if (eggVal instanceof Number) {
                _holidayEggsEnabled = ((eggVal as Number) != 0);
            } else {
                _holidayEggsEnabled = true;
            }
        } catch (ex) {
            _holidayEggsEnabled = true;
        }
    }

    private function readNumberProperty(key as String, fallback as Number) as Number {
        try {
            if (!(Application has :Properties)) {
                return fallback;
            }
            var v = Properties.getValue(key);
            if (v instanceof Number) {
                return v as Number;
            } else if (v instanceof Float || v instanceof Double || v instanceof Long) {
                return (v as Numeric).toNumber();
            }
        } catch (ex) {
        }
        return fallback;
    }

    // -------------------------------------------------------------------------
    // Lifecycle & Layout
    // -------------------------------------------------------------------------
    function onLayout(dc as Dc) as Void {
        _w = dc.getWidth();
        _h = dc.getHeight();
        _cx = _w / 2.0f;
        _cy = _h / 2.0f;
        _r = ((_w < _h) ? _w : _h) / 2.0f;

        _fontTimeOutline = WatchUi.loadResource(Rez.Fonts.TimeOutline) as WatchUi.FontResource;
        _fontTime = WatchUi.loadResource(Rez.Fonts.TimeDigits) as WatchUi.FontResource;
        _fontTimeMask = WatchUi.loadResource(Rez.Fonts.TimeMask) as WatchUi.FontResource;
        _fontSec  = WatchUi.loadResource(Rez.Fonts.SecDigits) as WatchUi.FontResource;

        if (Graphics has :getVectorFont) {
            var dateSize    = (_w * 0.052f + 0.5f).toNumber();
            var arcSize     = (_w * 0.049f + 0.5f).toNumber();
            var widSize     = (_w * 0.056f + 0.5f).toNumber();
            var widCompSize = (_w * 0.047f + 0.5f).toNumber();
            var stpSize     = (_w * 0.052f + 0.5f).toNumber();

            _fontDate = Graphics.getVectorFont({
                :face => ["BionicBold", "RobotoCondensedBold", "NotoSansSCMedium", "NanumGothicBold", "RobotoRegular"],
                :size => dateSize
            });
            _fontArc = Graphics.getVectorFont({
                :face => ["BionicBold", "RobotoCondensedBold", "NotoSansSCMedium", "NanumGothicBold", "RobotoRegular"],
                :size => arcSize
            });
            var vfWidget = Graphics.getVectorFont({
                :face => ["RobotoCondensedBold", "BionicBold", "RobotoRegular"],
                :size => widSize
            });
            if (vfWidget != null) {
                _fontWidget = vfWidget;
            }
            var vfWidgetComp = Graphics.getVectorFont({
                :face => ["RobotoCondensedBold", "BionicBold", "RobotoRegular"],
                :size => widCompSize
            });
            if (vfWidgetComp != null) {
                _fontWidgetCompact = vfWidgetComp;
            }
            var vfSteps = Graphics.getVectorFont({
                :face => ["RobotoCondensedBold", "RobotoRegular"],
                :size => stpSize
            });
            if (vfSteps != null) {
                _fontSteps = vfSteps;
            }
        }

        reloadConfig();
        rebuildLayoutGeometry();
    }

    private function rebuildLayoutGeometry() as Void {
        // Equal-width, equal-gap right-side M3 Expressive chips (Cookie-8, Clover-4, Stadium Pill)
        var chipCx    = (_w * 0.712f + 0.5f).toNumber().toFloat();
        var chipRInt  = (_w * 0.1045f + 0.5f).toNumber();
        var pillRyInt = (chipRInt.toFloat() * 0.540f + 0.5f).toNumber();
        var chipGap   = (_h * 0.018f + 0.5f).toNumber();

        var totalH    = chipRInt * 4 + pillRyInt * 2 + chipGap * 2;
        var groupMidY = (_h * 0.488f + 0.5f).toNumber();
        var topY      = groupMidY - (totalH / 2);

        _chipR     = chipRInt.toFloat();
        _chipRInt  = chipRInt;
        _pillRyInt = pillRyInt;
        _bbCx      = chipCx;
        _hrCx      = chipCx;
        _wxCx      = chipCx;
        _bbCy      = (topY + chipRInt).toFloat();
        _hrCy      = (topY + chipRInt * 3 + chipGap).toFloat();
        _wxCy      = (topY + chipRInt * 4 + chipGap * 2 + pillRyInt).toFloat();

        // Cookie-8 native-circle offsets (_cookie8Off + _cookie8R == chipRInt)
        _cookie8Off     = (chipRInt.toFloat() * 0.63f + 0.5f).toNumber();
        _cookie8R       = chipRInt - _cookie8Off;
        _cookie8Diag    = (_cookie8Off.toFloat() * 0.707107f + 0.5f).toNumber();
        _cookie8CenterR = (chipRInt.toFloat() * 0.85f).toNumber();

        // Clover-4 native-circle offsets (_clover4Off + _clover4R == chipRInt)
        _clover4Off = (chipRInt.toFloat() * 0.42f + 0.5f).toNumber();
        _clover4R   = chipRInt - _clover4Off;
    }

    function onShow() as Void {
        reloadConfig();
    }

    function onHide() as Void {
    }

    function onExitSleep() as Void {
        _isSleeping = false;
        WatchUi.requestUpdate();
    }

    function onEnterSleep() as Void {
        _isSleeping = true;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        // Pure AMOLED black background
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var clockTime = System.getClockTime();
        DataFields.beginFrame(clockTime);

        if (_isSleeping) {
            drawAodView(dc, clockTime);
            return;
        }

        // 1. Top-left curved date ("TUE, DEC 22")
        drawCurvedDate(dc, 0.0f, 0.0f, _cDate, true);

        // 2. Top-right configurable progress arc (default: Battery)
        drawTopArcSection(dc, clockTime, 0.0f, 0.0f, false);

        // 3. Left large stacked solid M3 Expressive clock + bottom-right seconds pill
        drawMainClock(dc, clockTime);

        // 4. Right stacked configurable M3 chips (Cookie-8, Clover-4, Stadium Pill)
        drawTopChip(dc, clockTime, 0.0f, 0.0f, false);
        drawMidChip(dc, clockTime, 0.0f, 0.0f, false);
        drawBotChip(dc, clockTime, 0.0f, 0.0f, false);

        // 5. Bottom configurable curved capsule + continuous wavy progress bar (default: Steps)
        drawBottomWaveSection(dc, clockTime, 0.0f, 0.0f, false);
    }

    // -------------------------------------------------------------------------
    // AMOLED Always-On Display (Sleep Mode)
    // Pure black background, hollow outlined digits, borderless wireframe metrics,
    // no top progress arc, no seconds pill, no bottom capsule fill, per-minute burn-in shift
    // -------------------------------------------------------------------------
    private function drawAodView(dc as Dc, clockTime as System.ClockTime) as Void {
        var shiftX = 0.0f;
        var shiftY = 0.0f;
        var ds = DataFields.getDevSettings();
        if (ds != null && (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection) {
            var m = clockTime.min;
            shiftX = (((m % 5) - 2)).toFloat();
            shiftY = ((((m / 5) % 5) - 2)).toFloat();
        }

        // 1. Top-left curved date
        drawCurvedDate(dc, shiftX, shiftY, _aodDate, false);

        // 2. Top-right icon + value ONLY (no progress arc)
        drawTopArcSection(dc, clockTime, shiftX, shiftY, true);

        // 3. Left large stacked hollow thin-stroke outlined clock with overlapping cutout mask
        var hourStr = formatHour(clockTime.hour);
        var minStr  = clockTime.min.format("%02d");
        var col0X   = (_w * 0.261f + shiftX + 0.5f).toNumber();
        var col1X   = (_w * 0.443f + shiftX + 0.5f).toNumber();
        var hourY   = (_h * 0.383f + shiftY + 0.5f).toNumber();
        var minY    = (_h * 0.613f + shiftY + 0.5f).toNumber();

        var fontOut = _fontTimeOutline;
        if (fontOut != null) {
            var isDiagonal = (_themeIndex == THEME_FROST_BLUE);
            drawLayeredClock(dc, fontOut, _fontTimeMask, hourStr, minStr, col0X, col1X, hourY, minY, _aodHour, _aodMin, HolidayEggs.NONE, isDiagonal);
        }

        // 4. Right stacked borderless wireframe metrics (exact same coordinates as active mode)
        drawTopChip(dc, clockTime, shiftX, shiftY, true);
        drawMidChip(dc, clockTime, shiftX, shiftY, true);
        drawBotChip(dc, clockTime, shiftX, shiftY, true);

        // 5. Bottom borderless icon + value + thin wavy progress arc
        drawBottomWaveSection(dc, clockTime, shiftX, shiftY, true);
    }

    // -------------------------------------------------------------------------
    // 1. Top-Left Curved Date ("TUE, DEC 22")
    // -------------------------------------------------------------------------
    private function drawCurvedDate(dc as Dc, shiftX as Float, shiftY as Float, textColor as Number, highlightWeekend as Boolean) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dowIdx = (now.day_of_week as Number) - 1;
        if (dowIdx < 0 || dowIdx >= 7) { dowIdx = 0; }
        var monIdx = (now.month as Number) - 1;
        if (monIdx < 0 || monIdx >= 12) { monIdx = 0; }

        var dateStr = WEEKDAYS[dowIdx] + ", " + MONTHS[monIdx] + " " + now.day.format("%d");
        var isWeekend = highlightWeekend && (dowIdx == 0 || dowIdx == 6);

        var fontDate = _fontDate;
        if (fontDate != null && (dc has :drawRadialText)) {
            var arcR = _r * 0.864f;
            var extraSpacing = _w * 0.0028f;
            drawSpacedRadialText(dc, fontDate, dateStr, 121.3f, arcR, extraSpacing, textColor, isWeekend ? 3 : 0, shiftX, shiftY);
        } else {
            var fbFont = Graphics.FONT_XTINY;
            var fbX = (_w * 0.34f + shiftX).toNumber();
            var fbY = (_h * 0.12f + shiftY).toNumber();
            dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(fbX, fbY, fbFont, dateStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawSpacedRadialText(
        dc as Dc,
        font as Graphics.VectorFont,
        text as String,
        centerDeg as Float,
        radius as Float,
        extraPx as Float,
        baseColor as Number,
        redPrefixLen as Number,
        shiftX as Float,
        shiftY as Float
    ) as Void {
        var len = text.length();
        if (len == 0) {
            return;
        }
        var widths = _cachedDateWidths;
        var totalArcPx = _cachedDateTotalPx;
        if (!text.equals(_cachedDateText) || widths.size() != len || _cachedDateExtraPx != extraPx) {
            widths = new Array<Float>[len];
            totalArcPx = 0.0f;
            for (var i = 0; i < len; i++) {
                var ch = text.substring(i, i + 1);
                var w = (ch != null) ? dc.getTextWidthInPixels(ch, font).toFloat() : 0.0f;
                widths[i] = w;
                totalArcPx += w;
                if (i < len - 1) {
                    totalArcPx += extraPx;
                }
            }
            _cachedDateText = text;
            _cachedDateWidths = widths;
            _cachedDateTotalPx = totalArcPx;
            _cachedDateExtraPx = extraPx;
        }

        var radToDeg = 180.0 / Math.PI;
        var totalDeg = ((totalArcPx / radius) * radToDeg).toFloat();
        var curDeg = centerDeg + totalDeg / 2.0f;
        var radInt = radius.toNumber();
        var cxInt = (_cx + shiftX).toNumber();
        var cyInt = (_cy + shiftY).toNumber();

        for (var i = 0; i < len; i++) {
            var ch = text.substring(i, i + 1);
            var chDeg = ((widths[i] / radius) * radToDeg).toFloat();
            var midDeg = curDeg - chDeg / 2.0f;
            if (ch != null && !ch.equals(" ")) {
                var chColor = (i < redPrefixLen) ? COLOR_DATE_WEEKEND : baseColor;
                dc.setColor(chColor, Graphics.COLOR_TRANSPARENT);
                dc.drawRadialText(
                    cxInt,
                    cyInt,
                    font,
                    ch,
                    Graphics.TEXT_JUSTIFY_CENTER,
                    (midDeg + 0.5f).toNumber(),
                    radInt,
                    Graphics.RADIAL_TEXT_DIRECTION_CLOCKWISE
                );
            }
            curDeg -= chDeg;
            if (i < len - 1) {
                curDeg -= ((extraPx / radius) * radToDeg).toFloat();
            }
        }
    }

    // -------------------------------------------------------------------------
    // 2. Top-Right Configurable Progress Bar (Fills LEFT -> RIGHT) + Icon + Value
    // -------------------------------------------------------------------------
    private function drawTopArcSection(
        dc as Dc,
        clockTime as System.ClockTime,
        shiftX as Float,
        shiftY as Float,
        isAod as Boolean
    ) as Void {
        var reading = DataFields.readField(_slotTopArc, clockTime, _calorieGoal, _dualTimeOffset);
        var progress = reading.progress;
        var valStr = reading.shortStr;

        var arcR = _r * 0.876f;
        var startDeg = 84.0f;
        var spanDeg  = 27.0f;
        var endDeg   = startDeg - spanDeg; // 57.0 deg

        // Active mode draws smooth rounded-cap arc bar (fills clockwise left -> right)
        if (!isAod) {
            var penW = (_w * 0.0205f + 0.5f).toNumber();
            if (penW < 6) { penW = 6; }
            var activeEnd = startDeg - (spanDeg * progress);

            if (progress < 0.995f) {
                drawRoundedArcCW(dc, _cx + shiftX, _cy + shiftY, arcR, penW, startDeg, endDeg, _cBattTrk);
            }
            if (progress > 0.005f) {
                var drawEnd = (progress >= 0.995f) ? endDeg : activeEnd;
                drawRoundedArcCW(dc, _cx + shiftX, _cy + shiftY, arcR, penW, startDeg, drawEnd, _cBattArc);
            }
        }

        // Tightly spaced icon + crisp value matching reference arc band (~51.4 deg icon, ~40.1 deg text)
        var itemGapDeg       = 1.6f;
        var textGapDeg       = 1.8f;
        var iconHalfLeftDeg  = 3.0f;
        var iconHalfRightDeg = 3.4f;
        var arcOuterRightDeg = endDeg - 1.0f;
        var iconCenterDeg    = arcOuterRightDeg - itemGapDeg - iconHalfLeftDeg; // ~51.4 deg

        var iconColor = isAod ? _aodBatt : _cBattTxt;
        FieldIcons.drawArcIcon(
            dc,
            _slotTopArc,
            _cx + shiftX,
            _cy + shiftY,
            _r * 0.871f,
            iconCenterDeg,
            _w,
            progress,
            iconColor,
            isAod
        );

        dc.setColor(iconColor, Graphics.COLOR_TRANSPARENT);
        var fontArc = _fontArc;
        if (fontArc != null && (dc has :drawRadialText)) {
            var valPx = dc.getTextWidthInPixels(valStr, fontArc).toFloat();
            var valDeg = ((valPx / arcR) * (180.0 / Math.PI)).toFloat();
            var iconOuterRightDeg = iconCenterDeg - iconHalfRightDeg;
            var valCenterDeg = iconOuterRightDeg - textGapDeg - (valDeg / 2.0f);
            var textArcR = (_r * 0.863f).toNumber();
            dc.drawRadialText(
                (_cx + shiftX).toNumber(),
                (_cy + shiftY).toNumber(),
                fontArc,
                valStr,
                Graphics.TEXT_JUSTIFY_CENTER,
                (valCenterDeg + 0.5f).toNumber(),
                textArcR,
                Graphics.RADIAL_TEXT_DIRECTION_CLOCKWISE
            );
        } else {
            var fbFont = Graphics.FONT_XTINY;
            var valPx = dc.getTextWidthInPixels(valStr, fbFont).toFloat();
            var valDeg = ((valPx / arcR) * (180.0 / Math.PI)).toFloat();
            var iconOuterRightDeg = iconCenterDeg - iconHalfRightDeg;
            var valCenterDeg = iconOuterRightDeg - textGapDeg - (valDeg / 2.0f);
            var valRad = Math.toRadians(valCenterDeg);
            var vx = (_cx + shiftX + arcR * Math.cos(valRad)).toNumber();
            var vy = (_cy + shiftY - arcR * Math.sin(valRad)).toNumber();
            dc.drawText(vx, vy, fbFont, valStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // -------------------------------------------------------------------------
    // 3. Main Stacked Solid M3 Expressive Clock + Bottom-Right Seconds Pill
    // -------------------------------------------------------------------------
    private function drawMainClock(dc as Dc, clockTime as System.ClockTime) as Void {
        var hourStr = formatHour(clockTime.hour);
        var minStr  = clockTime.min.format("%02d");
        var secStr  = clockTime.sec.format("%02d");

        var col0X = (_w * 0.261f + 0.5f).toNumber();
        var col1X = (_w * 0.443f + 0.5f).toNumber();
        var hourY = (_h * 0.383f + 0.5f).toNumber();
        var minY  = (_h * 0.613f + 0.5f).toNumber();

        var fontFil = _fontTime;
        if (fontFil != null) {
            var holiday = _holidayEggsEnabled ? HolidayEggs.getTodayHoliday() : HolidayEggs.NONE;
            var isDiagonal = (_themeIndex == THEME_FROST_BLUE);
            drawLayeredClock(dc, fontFil, _fontTimeMask, hourStr, minStr, col0X, col1X, hourY, minY, _cHour, _cMin, holiday, isDiagonal);
        }

        // Bottom-right rounded seconds pill nestled cleanly against minute ones digit outer bottom-right
        var secW  = (_w * 0.114f + 0.5f).toNumber();
        var secH  = (_h * 0.078f + 0.5f).toNumber();
        var secCx = (_w * 0.505f + 0.5f).toNumber();
        var secCy = (_h * 0.712f + 0.5f).toNumber();
        var secX  = secCx - secW / 2;
        var secY  = secCy - secH / 2;
        var secCr = secH / 2;
        var bdr   = (_w >= 440) ? 4 : 3;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(secX - bdr, secY - bdr, secW + bdr * 2, secH + bdr * 2, secCr + bdr);

        dc.setColor(_cSecBg, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(secX, secY, secW, secH, secCr);

        var fontSec = _fontSec;
        if (fontSec != null) {
            dc.setColor(_cSecTxt, Graphics.COLOR_TRANSPARENT);
            dc.drawText(secCx, secCy, fontSec, secStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawLayeredClock(
        dc as Dc,
        fontGlyph as WatchUi.FontResource,
        fontMask as WatchUi.FontResource or Null,
        hourStr as String,
        minStr as String,
        col0X as Number,
        col1X as Number,
        hourY as Number,
        minY as Number,
        hourColor as Number,
        minColor as Number,
        holiday as Number,
        diagonalSplit as Boolean
    ) as Void {
        var h0 = (hourStr.length() >= 1) ? hourStr.substring(0, 1) : null;
        var h1 = (hourStr.length() >= 2) ? hourStr.substring(1, 2) : null;
        var m0 = (minStr.length()  >= 1) ? minStr.substring(0, 1)  : null;
        var m1 = (minStr.length()  >= 2) ? minStr.substring(1, 2)  : null;

        var cH0 = hourColor;
        var cH1 = diagonalSplit ? minColor  : hourColor;
        var cM0 = minColor;
        var cM1 = diagonalSplit ? hourColor : minColor;

        var eggBehind = (holiday != HolidayEggs.NONE && HolidayEggs.isBehindDigit(holiday));
        if (eggBehind) {
            drawHourHolidayEgg(dc, fontGlyph, hourStr, col1X, hourY, holiday);
        }

        // Layer 1: Hour tens digit
        if (h0 != null) {
            drawMaskedDigit(dc, fontGlyph, null, h0, col0X, hourY, cH0);
        }

        // Layer 2: Hour ones digit
        if (h1 != null) {
            drawMaskedDigit(dc, fontGlyph, fontMask, h1, col1X, hourY, cH1);
        }

        if (holiday != HolidayEggs.NONE && !eggBehind) {
            drawHourHolidayEgg(dc, fontGlyph, hourStr, col1X, hourY, holiday);
        }

        // Layer 3: Minute tens digit
        if (m0 != null) {
            drawMaskedDigit(dc, fontGlyph, fontMask, m0, col0X, minY, cM0);
        }

        // Layer 4: Minute ones digit
        if (m1 != null) {
            drawMaskedDigit(dc, fontGlyph, fontMask, m1, col1X, minY, cM1);
        }
    }

    private function drawMaskedDigit(
        dc as Dc,
        fontGlyph as WatchUi.FontResource,
        fontMask as WatchUi.FontResource or Null,
        ch as String,
        cx as Number,
        cy as Number,
        color as Number
    ) as Void {
        if (fontMask != null) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy, fontMask, ch, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, fontGlyph, ch, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawHourHolidayEgg(
        dc as Dc,
        fontRef as WatchUi.FontResource,
        hourStr as String,
        onesCxInt as Number,
        hourY as Number,
        holiday as Number
    ) as Void {
        var onesCx = onesCxInt.toFloat();
        var d1 = (hourStr.length() >= 2) ? hourStr.substring(1, 2) : hourStr;
        if (d1 == null) {
            return;
        }
        var onesW = dc.getTextWidthInPixels(d1, fontRef).toFloat();
        var lineH = dc.getFontHeight(fontRef).toFloat();
        var offX = 0.31f;
        var offY = 0.44f;
        var szScale = 0.052f;
        if (holiday == HolidayEggs.NEWYEAR) {
            offX = 0.35f;
            offY = 0.46f;
            szScale = 0.057f;
        } else if (holiday == HolidayEggs.HALLOWEEN) {
            offX = 0.37f;
            offY = 0.48f;
            szScale = 0.055f;
        }
        var eggX = onesCx + onesW * offX;
        var eggY = hourY.toFloat() - lineH * offY;
        HolidayEggs.drawEgg(dc, holiday, eggX, eggY, _w * szScale);
    }

    private function formatHour(hour as Number) as String {
        var devSettings = DataFields.getDevSettings();
        if (devSettings == null || devSettings.is24Hour) {
            return hour.format("%02d");
        }
        var h12 = hour % 12;
        if (h12 == 0) {
            h12 = 12;
        }
        return h12.format("%02d");
    }

    // -------------------------------------------------------------------------
    // 4. Right Configurable M3 Expressive Data Chips (Active: Solid / AOD: Wireframe)
    // -------------------------------------------------------------------------
    private function drawTopChip(dc as Dc, clockTime as System.ClockTime, shiftX as Float, shiftY as Float, isAod as Boolean) as Void {
        if (_slotChipTop == DataFields.DATA_NONE) {
            return;
        }
        drawVerticalChip(
            dc,
            _slotChipTop,
            clockTime,
            _bbCx + shiftX,
            _bbCy + shiftY,
            _cChip1Bg,
            isAod ? _aodChip1 : _cChip1Fg,
            true,
            isAod
        );
    }

    private function drawMidChip(dc as Dc, clockTime as System.ClockTime, shiftX as Float, shiftY as Float, isAod as Boolean) as Void {
        if (_slotChipMid == DataFields.DATA_NONE) {
            return;
        }
        drawVerticalChip(
            dc,
            _slotChipMid,
            clockTime,
            _hrCx + shiftX,
            _hrCy + shiftY,
            _cChip2Bg,
            isAod ? _aodChip2 : _cChip2Fg,
            false,
            isAod
        );
    }

    private function drawVerticalChip(
        dc as Dc,
        fieldId as Number,
        clockTime as System.ClockTime,
        cx as Float,
        cy as Float,
        bgColor as Number,
        fgColor as Number,
        isCookie8 as Boolean,
        isAod as Boolean
    ) as Void {
        if (!isAod) {
            if (isCookie8) {
                drawCookie8Shape(dc, cx, cy, bgColor);
            } else {
                drawClover4Shape(dc, cx, cy, bgColor);
            }
        }

        var reading = DataFields.readField(fieldId, clockTime, _calorieGoal, _dualTimeOffset);
        var valStr = reading.shortStr;

        var iconY = cy - _chipR * 0.28f;
        var iconSz = _chipR * ((fieldId == DataFields.DATA_BODY_BATTERY || fieldId == DataFields.DATA_STRESS) ? 0.37f : 0.31f);
        var bgForIcon = isAod ? Graphics.COLOR_BLACK : bgColor;
        FieldIcons.drawFieldIcon(dc, fieldId, cx, iconY, iconSz, fgColor, bgForIcon, isAod, reading);

        var useFont = (valStr.length() >= 4) ? _fontWidgetCompact : _fontWidget;
        var tw = dc.getTextWidthInPixels(valStr, useFont).toFloat();
        if (tw > _chipR * 1.62f) {
            useFont = _fontWidgetCompact;
        }

        dc.setColor(fgColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            (cx + 0.5f).toNumber(),
            (cy + _chipR * 0.32f + 0.5f).toNumber(),
            useFont,
            valStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawBotChip(dc as Dc, clockTime as System.ClockTime, shiftX as Float, shiftY as Float, isAod as Boolean) as Void {
        if (_slotChipBot == DataFields.DATA_NONE) {
            return;
        }
        var cx = _wxCx + shiftX;
        var cy = _wxCy + shiftY;
        if (!isAod) {
            drawPillShape(dc, cx, cy, _cChip3Bg);
        }

        var fg = isAod ? _aodChip3 : _cChip3Fg;
        var reading = DataFields.readField(_slotChipBot, clockTime, _calorieGoal, _dualTimeOffset);
        var valStr = reading.shortStr;

        var useFont = (valStr.length() >= 4) ? _fontWidgetCompact : _fontWidget;
        var iconSz = _chipR * 0.295f;
        var innerGap = _chipR * 0.16f;
        var tw = dc.getTextWidthInPixels(valStr, useFont).toFloat();
        if ((iconSz * 2.0f + innerGap + tw) > _chipR * 1.76f) {
            useFont = _fontWidgetCompact;
            tw = dc.getTextWidthInPixels(valStr, useFont).toFloat();
            innerGap = _chipR * 0.09f;
            if ((iconSz * 2.0f + innerGap + tw) > _chipR * 1.82f) {
                iconSz = _chipR * 0.25f;
                innerGap = _chipR * 0.06f;
            }
        }
        var totalW = iconSz * 2.0f + innerGap + tw;
        var leftX  = cx - totalW * 0.5f;
        var iconX  = leftX + iconSz;
        var textX  = leftX + iconSz * 2.0f + innerGap + tw * 0.5f;

        var bgCol = isAod ? Graphics.COLOR_BLACK : _cChip3Bg;
        FieldIcons.drawFieldIcon(dc, _slotChipBot, iconX, cy, iconSz, fg, bgCol, isAod, reading);

        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            (textX + 0.5f).toNumber(),
            (cy + 0.5f).toNumber(),
            useFont,
            valStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    // Native hardware-AA chip shapes (100% equal width & true circular arcs)
    private function drawCookie8Shape(dc as Dc, cx as Float, cy as Float, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        var d   = _cookie8Off;
        var dg  = _cookie8Diag;
        var r   = _cookie8R;

        dc.fillCircle(cxi, cyi, _cookie8CenterR);
        dc.fillCircle(cxi + d,  cyi,      r);
        dc.fillCircle(cxi - d,  cyi,      r);
        dc.fillCircle(cxi,      cyi + d,  r);
        dc.fillCircle(cxi,      cyi - d,  r);
        dc.fillCircle(cxi + dg, cyi + dg, r);
        dc.fillCircle(cxi - dg, cyi + dg, r);
        dc.fillCircle(cxi - dg, cyi - dg, r);
        dc.fillCircle(cxi + dg, cyi - dg, r);
    }

    private function drawClover4Shape(dc as Dc, cx as Float, cy as Float, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        var d   = _clover4Off;
        var r   = _clover4R;

        dc.fillRectangle(cxi - d, cyi - d, d * 2, d * 2);
        dc.fillCircle(cxi + d, cyi + d, r);
        dc.fillCircle(cxi - d, cyi + d, r);
        dc.fillCircle(cxi - d, cyi - d, r);
        dc.fillCircle(cxi + d, cyi - d, r);
    }

    private function drawPillShape(dc as Dc, cx as Float, cy as Float, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        dc.fillRoundedRectangle(cxi - _chipRInt, cyi - _pillRyInt, _chipRInt * 2, _pillRyInt * 2, _pillRyInt);
    }

    // -------------------------------------------------------------------------
    // 5. Bottom Configurable Curved Capsule + Continuous Wavy Progress Bar
    // -------------------------------------------------------------------------
    private function drawBottomWaveSection(
        dc as Dc,
        clockTime as System.ClockTime,
        shiftX as Float,
        shiftY as Float,
        isAod as Boolean
    ) as Void {
        var reading = DataFields.readField(_slotBottomWave, clockTime, _calorieGoal, _dualTimeOffset);
        var progress = reading.progress;
        var valStr = reading.fullStr;

        var baseCx = _cx + shiftX;
        var baseCy = _cy + shiftY;

        // Curved dark capsule background ONLY in Active mode (removed completely in AOD)
        if (!isAod) {
            var pillR     = _r * 0.778f;
            var pillThick = (_w * 0.126f + 0.5f).toNumber();
            drawRoundedArcCCW(dc, baseCx, baseCy, pillR, pillThick, 243.0f, 297.0f, _cStepBg);
        }

        // Full-span continuous sine-wave progress bar hugging the bottom bezel curve
        var progR     = _r * 0.836f;
        var progThick = isAod ? 3 : (_w * 0.0128f + 0.5f).toNumber();
        if (!isAod && progThick < 4) { progThick = 4; }

        var progStart  = 245.0f;
        var progEnd    = 295.0f;
        var activeEnd  = progStart + (progEnd - progStart) * progress;
        var waveAmp    = _w * 0.0068f;
        var waveLenDeg = 9.2f;

        var waveActCol = isAod ? _aodWaveAct : _cWaveAct;
        var waveTrkCol = isAod ? _aodWaveTrk : _cWaveTrk;

        if (progress < 0.995f) {
            var trackStart = (progress > 0.005f) ? activeEnd : progStart;
            if (progEnd > trackStart + 0.2f) {
                drawWavyArcCCW(dc, baseCx, baseCy, progR, progThick, trackStart, progEnd, progStart, waveAmp, waveLenDeg, waveTrkCol);
            }
        }
        if (progress > 0.005f) {
            drawWavyArcCCW(dc, baseCx, baseCy, progR, progThick, progStart, activeEnd, progStart, waveAmp, waveLenDeg, waveActCol);
        }

        // Icon + value centered inside curved capsule
        var textY   = (baseCy + _r * 0.706f).toNumber();
        var useFont = _fontSteps;
        var textW   = dc.getTextWidthInPixels(valStr, useFont);
        var iconW   = (_w * 0.054f + 0.5f).toNumber();
        var gap     = (_w * 0.018f + 0.5f).toNumber();
        if ((iconW + gap + textW) > (_w * 0.42f)) {
            useFont = _fontWidgetCompact;
            textW = dc.getTextWidthInPixels(valStr, useFont);
        }
        var totalW  = iconW + gap + textW;
        var startX  = (baseCx - totalW / 2.0f).toNumber();
        var txtCol  = isAod ? _aodStepTxt : _cStepTxt;
        var bgCol   = isAod ? Graphics.COLOR_BLACK : _cStepBg;

        FieldIcons.drawFieldIcon(dc, _slotBottomWave, startX + iconW / 2.0f, textY.toFloat(), _w * 0.0285f, txtCol, bgCol, isAod, reading);

        dc.setColor(txtCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            startX + iconW + gap,
            textY,
            useFont,
            valStr,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    // -------------------------------------------------------------------------
    // Arc Drawing Helpers
    // -------------------------------------------------------------------------
    private function drawRoundedArcCW(
        dc as Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        penWidth as Number,
        startDeg as Float,
        endDeg as Float,
        color as Number
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var capR = (penWidth / 2.0f + 0.35f).toNumber();
        if (capR < 2) { capR = 2; }

        var sRad = Math.toRadians(startDeg);
        var eRad = Math.toRadians(endDeg);
        var sx = (cx + radius * Math.cos(sRad)).toNumber();
        var sy = (cy - radius * Math.sin(sRad)).toNumber();
        var ex = (cx + radius * Math.cos(eRad)).toNumber();
        var ey = (cy - radius * Math.sin(eRad)).toNumber();

        var span = startDeg - endDeg;
        if (span > 1.0f) {
            var sInt = (startDeg + 0.5f).toNumber() % 360;
            var eInt = (endDeg + 0.5f).toNumber() % 360;
            if (sInt < 0) { sInt += 360; }
            if (eInt < 0) { eInt += 360; }
            if (sInt != eInt) {
                dc.setPenWidth(penWidth);
                dc.drawArc(cx.toNumber(), cy.toNumber(), (radius + 0.5f).toNumber(), Graphics.ARC_CLOCKWISE, sInt, eInt);
            }
        }
        dc.fillCircle(sx, sy, capR);
        if (span > 0.5f) {
            dc.fillCircle(ex, ey, capR);
        }
    }

    private function drawWavyArcCCW(
        dc as Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        penWidth as Number,
        startDeg as Float,
        endDeg as Float,
        phaseOriginDeg as Float,
        amp as Float,
        waveLenDeg as Float,
        color as Number
    ) as Void {
        var span = endDeg - startDeg;
        if (span <= 0.1f) {
            return;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var capR = (penWidth / 2.0f + 0.35f).toNumber();
        if (capR < 1) { capR = 1; }

        var steps = (span * 2.2f).toNumber();
        if (steps < 6) { steps = 6; }

        var prevX = 0;
        var prevY = 0;
        dc.setPenWidth(penWidth);

        for (var i = 0; i <= steps; i++) {
            var deg = startDeg + (span * i.toFloat() / steps.toFloat());
            var phase = (2.0 * Math.PI * (deg - phaseOriginDeg)) / waveLenDeg;
            var r = radius + amp * Math.sin(phase);
            var rad = Math.toRadians(deg);
            var px = (cx + r * Math.cos(rad)).toNumber();
            var py = (cy - r * Math.sin(rad)).toNumber();

            if (i > 0) {
                dc.drawLine(prevX, prevY, px, py);
            }
            if (penWidth >= 4 && (i == 0 || i == steps || (i % 2) == 0)) {
                dc.fillCircle(px, py, capR);
            }
            prevX = px;
            prevY = py;
        }
    }

    private function drawRoundedArcCCW(
        dc as Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        penWidth as Number,
        startDeg as Float,
        endDeg as Float,
        color as Number
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var capR = (penWidth / 2.0f + 0.4f).toNumber();

        var sRad = Math.toRadians(startDeg);
        var eRad = Math.toRadians(endDeg);
        var sx = (cx + radius * Math.cos(sRad)).toNumber();
        var sy = (cy - radius * Math.sin(sRad)).toNumber();
        var ex = (cx + radius * Math.cos(eRad)).toNumber();
        var ey = (cy - radius * Math.sin(eRad)).toNumber();

        if ((endDeg - startDeg) > 0.5f) {
            dc.setPenWidth(penWidth);
            dc.drawArc(cx.toNumber(), cy.toNumber(), (radius + 0.5f).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, (startDeg + 0.5f).toNumber(), (endDeg + 0.5f).toNumber());
        }
        dc.fillCircle(sx, sy, capR);
        dc.fillCircle(ex, ey, capR);
    }
}
