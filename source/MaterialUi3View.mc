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
    // Fixed 15 Material 3 Expressive Preset Palettes (#0-#14)
    // Layout per palette (18 entries):
    // [0] dateColor, [1] battArcColor, [2] battTrackColor, [3] battTextColor,
    // [4] hourColor, [5] minColor, [6] secPillBg, [7] secPillText,
    // [8] chip1Bg, [9] chip1Fg, [10] chip2Bg, [11] chip2Fg, [12] chip3Bg, [13] chip3Fg,
    // [14] stepCapsuleBg, [15] stepTextColor, [16] stepWaveActive, [17] stepWaveTrack
    // -------------------------------------------------------------------------
    private const THEME_FROST_BLUE = 8;
    private const THEME_CARAMEL_PEACH = 9;
    private const THEME_MOCHA_COCOA = 14;
    private const THEME_COUNT = THEME_MOCHA_COCOA + 1;
    private const STORAGE_LAST_WFC_STYLE = "LastWfcStyleId";

    // Mocha Cocoa (#14) fixed-track progress gradient stops:
    // t=0.0 Soft Oat Cream -> t=0.5 Velvet Mocha -> t=1.0 Warm Dark Roast Cocoa
    private const MOCHA_GRAD_START = 0xF4E4D4;
    private const MOCHA_GRAD_MID   = 0xC9906C;
    private const MOCHA_GRAD_END   = 0x8F563A;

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
            0xA8E4C2, 0x0B3B23, 0xFEEBB1, 0x9E3F1B, 0xA1D7D5, 0x013142,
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
        ],
        // 9: Caramel Peach (diagonal terracotta peach / caramel cinnamon with warm latte-coffee earth palette)
        [
            0xF5E6D8, 0xD99682, 0x36241C, 0xF5E6D8,
            0xD99682, 0xAD673C, 0x2A1C15, 0xF5E6D8,
            0xE4AE9B, 0x3B1D12, 0xC88055, 0x2D160C, 0xEED8C5, 0x3E2215,
            0x2B1D16, 0xF5E6D8, 0xD99682, 0x5E463B
        ],
        // 10: Cool Graphite (stacked hour/minute two-tone cool blue-gray, same layout as themes 0-7)
        [
            0xD5DCE4, 0xA7B4C2, 0x2A2F36, 0xC9D2DB,
            0xC5CED8, 0x8B9AAB, 0xE8EDF2, 0x2A3138,
            0xB4C0CC, 0x1C2630, 0x97A6B6, 0x15202A, 0xD0D7DE, 0x24303A,
            0x1C2228, 0xD8DEE6, 0xC2CCD6, 0x4A5560
        ],
        // 11: Warm Stone (stacked hour/minute two-tone warm taupe, same layout as themes 0-7)
        [
            0xE4DCD4, 0xC4B6A8, 0x322C28, 0xDDD4CB,
            0xD2C6BA, 0xA89080, 0xF0EAE4, 0x3A322C,
            0xC9BDB2, 0x3A2E26, 0xB5A698, 0x2E241C, 0xE0D6CC, 0x3C322A,
            0x2A2420, 0xE6DDD4, 0xCDBFB2, 0x5C524A
        ],
        // 12: Berry Berry Berry Good (Blueberry hour x Strawberry minute x Raspberry accents)
        [
            0xF7DCE8, 0xFF7FA8, 0x3A1E30, 0xF7D4E4,
            0x9BB4FF, 0xFF8FA6, 0xE57CC0, 0x320D28,
            0xA6BCFF, 0x1B265C, 0xFF99AE, 0x591225, 0xE292CC, 0x441038,
            0x221933, 0xF8E4EE, 0xA3B8FF, 0x4B355C
        ],
        // 13: Violet Gold (LA Lakers Forum Purple x Championship Gold)
        [
            0xF5E6A8, 0xFFC93C, 0x331E4D, 0xF7E9B2,
            0xBD8AFF, 0xFFC837, 0xFFD86B, 0x270C4D,
            0xC494FF, 0x210845, 0xFFCA3A, 0x2B0F4E, 0xE6D3FF, 0x2A0B52,
            0x24123D, 0xFFE58F, 0xFFC93C, 0x5A3D82
        ],
        // 14: Mocha Cocoa (Velvet Oat Cream x Mocha Cocoa with fixed-track gradient progress bars)
        [
            0xF3E6D8, 0xF4E4D4, 0x2C1F1A, 0xF3E6D8,
            0xF2E2D2, 0xB98060, 0x342119, 0xF5E8DA,
            0x6D4738, 0xFAF0E6, 0xBC8A6B, 0x26140D, 0xEEDCCD, 0x331B12,
            0x2A1C16, 0xF3E6D8, 0xE6CEBA, 0x4F392E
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
    private var _isEditorPreview as Boolean = false;

    // Layout metrics (computed dynamically for 390x390 vivoactive 6, 416x416 fr265 & 454x454 venu 3)
    private var _w as Number = 390;
    private var _h as Number = 390;
    private var _cx as Float = 195.0f;
    private var _cy as Float = 195.0f;
    private var _r as Float  = 195.0f;

    // Fonts (all loaded once in onLayout, never in onUpdate)
    private var _fontTimeOutline as WatchUi.FontResource or Null = null;
    private var _fontTime as WatchUi.FontResource or Null = null;
    private var _fontTimeMask as WatchUi.FontResource or Null = null;
    private var _fontSec as WatchUi.FontResource or Null = null;
    private var _fontUiBold as WatchUi.FontResource or Null = null;
    private var _fontUiBoldSm as WatchUi.FontResource or Null = null;
    private var _fontWidget as Graphics.FontType = Graphics.FONT_SMALL;
    private var _fontWidgetCompact as Graphics.FontType = Graphics.FONT_XTINY;
    private var _fontSteps as Graphics.FontType = Graphics.FONT_TINY;

    // Offscreen curved BMFont caches (Approach 3B)
    private var _dateArcCache as CurvedTextCache = new CurvedTextCache();
    private var _topArcCache as CurvedTextCache = new CurvedTextCache();
    private var _botArcCache as CurvedTextCache = new CurvedTextCache();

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
    private var _cookie7R as Number       = 16;
    private var _cookie7CenterR as Number = 34;
    private var _cookie7Dx as Array<Number> = [0, 17, 21, 10, -10, -21, -17];
    private var _cookie7Dy as Array<Number> = [-22, -14, 5, 20, 20, 5, -14];
    private var _clover4Off as Number     = 17;
    private var _clover4R as Number       = 24;

    private var _battArcR as Float = 180.0f;
    private var _battCxInt as Number = 195;
    private var _battCyInt as Number = 195;
    private var _battArcRInt as Number = 180;
    private var _battPenW as Number = 7;
    private var _battCapR as Number = 3;
    private var _battStartDeg as Float = 84.0f;
    private var _battSpanDeg as Float = 29.0f;
    private var _battEndDeg as Float = 55.0f;
    private var _battArcStartInt as Number = 83;
    private var _battArcEndInt as Number = 56;
    private var _battCapSX as Number = 217;
    private var _battCapSY as Number = 17;
    private var _battCapEX as Number = 295;
    private var _battCapEY as Number = 47;
    private var _battFillEndInt as Number = -1;
    private var _battFillCapX as Number = 217;
    private var _battFillCapY as Number = 17;

    // Precomputed & cached bottom curved steps arc geometry (zero per-second allocations)
    private var _stepTextR as Float = 156.0f;
    private var _botCacheStr as String = "";
    private var _botCacheSlot as Number = -1;
    private var _botTextAngleDeg as Float = 274.0f;
    private var _botIconOffX as Float = 0.0f;
    private var _botIconOffY as Float = 154.0f;
    private var _botIconRotRad as Float = 0.0f;
    private var _botUseCompact as Boolean = false;

    private const WEEKDAYS as Array<String> = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    private const MONTHS as Array<String>   = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize(isEditorPreview as Boolean) {
        WatchFace.initialize();
        _isEditorPreview = isEditorPreview;
        DataFields.setEditorPreview(isEditorPreview);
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
            DebugLog.logCatch("wfc", ex);
        }

        applyTheme(themeIdx);
    }

    function onAppSettingsChanged() as Void {
        readSlotAndMiscProperties();
        var themeIdx = readNumberProperty("ThemePreset", _themeIndex);
        applyTheme(themeIdx);
    }

    function applyConfig(cfg as WatchFaceConfig.Settings) as Void {
        var sid = cfg.styleId;
        if (sid instanceof Number) {
            applyTheme(sid as Number);
            writeLastWfcStyleId(_themeIndex);
            writeNumberProperty("ThemePreset", _themeIndex);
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

        var rawDualOff = readNumberProperty("DualTimeOffset", 0);
        var dOff = DataFields.normalizeDualTimeOffsetMinutes(rawDualOff);
        if (dOff != rawDualOff) {
            SettingsMenu.writeProp("DualTimeOffset", dOff);
        }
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
            DebugLog.logCatch("stg", ex);
        }
        return null;
    }

    private function writeLastWfcStyleId(sid as Number) as Void {
        try {
            if (Application has :Storage) {
                Storage.setValue(STORAGE_LAST_WFC_STYLE, sid);
            }
        } catch (ex) {
            DebugLog.logCatch("stg", ex);
        }
    }

    private function writeNumberProperty(key as String, val as Number) as Void {
        try {
            if (Application has :Properties) {
                Properties.setValue(key, val);
            }
        } catch (ex) {
            DebugLog.logCatch("prop", ex);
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
        var aodMinScale   = (idx == THEME_CARAMEL_PEACH) ? 0.75f : ((idx == THEME_MOCHA_COCOA) ? 0.76f : 0.62f);
        var aodChip2Scale = (idx == THEME_CARAMEL_PEACH || idx == THEME_MOCHA_COCOA) ? 0.75f : 0.58f;
        _aodDate    = ColorUtils.mix(0x000000, _cDate,    0.64f);
        _aodBatt    = ColorUtils.mix(0x000000, _cBattTxt, 0.58f);
        _aodHour    = ColorUtils.mix(0x000000, _cHour,    0.62f);
        _aodMin     = ColorUtils.mix(0x000000, _cMin,     aodMinScale);
        if (idx == THEME_MOCHA_COCOA) {
            _aodChip1 = ColorUtils.mix(0x000000, ColorUtils.mix(_cChip1Bg, _cChip3Bg, 0.35f), 0.72f);
        } else {
            _aodChip1 = ColorUtils.mix(0x000000, _cChip1Bg, 0.56f);
        }
        _aodChip2   = ColorUtils.mix(0x000000, _cChip2Bg, aodChip2Scale);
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
            DebugLog.logCatch("prop", ex);
            _holidayEggsEnabled = true;
        }
        if (!_holidayEggsEnabled) {
            HolidayEggs.clearCache();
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
            DebugLog.logCatch("prop", ex);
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
        _fontUiBold = WatchUi.loadResource(Rez.Fonts.UiBold) as WatchUi.FontResource;
        _fontUiBoldSm = WatchUi.loadResource(Rez.Fonts.UiBoldSm) as WatchUi.FontResource;
        FieldIcons.initFonts(
            WatchUi.loadResource(Rez.Fonts.IconsMd) as WatchUi.FontResource,
            WatchUi.loadResource(Rez.Fonts.IconsSm) as WatchUi.FontResource,
            _w
        );

        if (_fontUiBold != null) {
            _fontWidget = _fontUiBold as WatchUi.FontResource;
            _fontSteps = _fontUiBold as WatchUi.FontResource;
        }
        if (_fontUiBoldSm != null) {
            _fontWidgetCompact = _fontUiBoldSm as WatchUi.FontResource;
        }

        reloadConfig();
        rebuildLayoutGeometry();
    }

    private function rebuildLayoutGeometry() as Void {
        // Equal-width, equal-gap right-side M3 Expressive shapes (Plan A1 real-watch-safe expanded)
        var chipCx    = (_w * 0.720f + 0.5f).toNumber().toFloat();
        var chipRInt  = (_w * 0.112f + 0.5f).toNumber();
        var pillRyInt = (chipRInt.toFloat() * 0.540f + 0.5f).toNumber();
        var chipGap   = (_h * 0.017f + 0.5f).toNumber();

        var totalH    = chipRInt * 4 + pillRyInt * 2 + chipGap * 2;
        var groupMidY = (_h * 0.490f + 0.5f).toNumber();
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

        // Cookie-7 native-circle offsets (_cookie7Off + _cookie7R == chipRInt, top lobe at -90 deg)
        var cookie7Off  = (chipRInt.toFloat() * 0.59f + 0.5f).toNumber();
        _cookie7R       = chipRInt - cookie7Off;
        _cookie7CenterR = (chipRInt.toFloat() * 0.85f).toNumber();
        var dx7 = new Array<Number>[7];
        var dy7 = new Array<Number>[7];
        for (var k = 0; k < 7; k++) {
            var ang = -Math.PI * 0.5 + (2.0 * Math.PI * k) / 7.0;
            var cv = Math.cos(ang);
            var sv = Math.sin(ang);
            dx7[k] = (cookie7Off.toFloat() * cv + ((cv >= 0.0) ? 0.5f : -0.5f)).toNumber();
            dy7[k] = (cookie7Off.toFloat() * sv + ((sv >= 0.0) ? 0.5f : -0.5f)).toNumber();
        }
        _cookie7Dx = dx7;
        _cookie7Dy = dy7;

        // Clover-4 native-circle offsets (_clover4Off + _clover4R == chipRInt)
        _clover4Off = (chipRInt.toFloat() * 0.42f + 0.5f).toNumber();
        _clover4R   = chipRInt - _clover4Off;

        _battArcR = _r * 0.923f;
        _battCxInt = Math.round(_cx).toNumber();
        _battCyInt = Math.round(_cy).toNumber();
        _battArcRInt = Math.round(_battArcR).toNumber();
        // Flush round caps: fillCircle(r) spans 2*r+1 px, so keep 2*capR+1 <= penW to prevent bulbous dot ends
        _battPenW = (_w >= 440) ? 8 : 7;
        _battCapR = 3;
        _battStartDeg = 84.0f;
        _battSpanDeg = 29.0f;
        _battEndDeg = _battStartDeg - _battSpanDeg;

        var capDeg = ((_battCapR.toFloat() / _battArcRInt.toFloat()) * (180.0 / Math.PI)).toFloat();
        _battArcStartInt = Math.round(_battStartDeg - capDeg).toNumber();
        _battArcEndInt   = Math.round(_battEndDeg + capDeg).toNumber();

        var sRad = Math.toRadians(_battArcStartInt.toFloat());
        _battCapSX = Math.round(_battCxInt.toFloat() + _battArcRInt.toFloat() * Math.cos(sRad)).toNumber();
        _battCapSY = Math.round(_battCyInt.toFloat() - _battArcRInt.toFloat() * Math.sin(sRad)).toNumber();
        var eRad = Math.toRadians(_battArcEndInt.toFloat());
        _battCapEX = Math.round(_battCxInt.toFloat() + _battArcRInt.toFloat() * Math.cos(eRad)).toNumber();
        _battCapEY = Math.round(_battCyInt.toFloat() - _battArcRInt.toFloat() * Math.sin(eRad)).toNumber();
        _battFillEndInt = -1;

        _stepTextR = _r * 0.802f;
        _botCacheStr = "";
        _botCacheSlot = -1;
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
        // Release top-right arc offscreen cache in AOD to free Graphics Pool
        _topArcCache.release();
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
        drawCurvedDate(dc, 0.0f, 0.0f, _cDate);

        // 2. Top-right configurable progress arc (default: Battery)
        drawTopArcSection(dc, clockTime, 0.0f, 0.0f, false);

        // 3. Left large stacked solid M3 Expressive clock + bottom-right seconds pill
        drawMainClock(dc, clockTime);

        // 4. Right stacked configurable M3 chips (Cookie-7, Clover-4, Stadium Pill)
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
        drawCurvedDate(dc, shiftX, shiftY, _aodDate);

        // 2. Top-right icon + value ONLY (no progress arc)
        drawTopArcSection(dc, clockTime, shiftX, shiftY, true);

        // 3. Left large stacked hollow thin-stroke outlined clock with overlapping cutout mask
        var hourStr = formatHour(_isEditorPreview ? 10 : clockTime.hour);
        var minStr  = (_isEditorPreview ? 8 : clockTime.min).format("%02d");
        var col0X   = (_w * 0.230f + shiftX + 0.5f).toNumber();
        var col1X   = (_w * 0.422f + shiftX + 0.5f).toNumber();
        var hourY   = (_h * 0.369f + shiftY + 0.5f).toNumber();
        var minY    = (_h * 0.625f + shiftY + 0.5f).toNumber();

        var fontOut = _fontTimeOutline;
        if (fontOut != null) {
            var isDiagonal = (_themeIndex == THEME_FROST_BLUE || _themeIndex == THEME_CARAMEL_PEACH);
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
    // 1. Top-Left Curved Date ("TUE, DEC 22") - Approach 3B cached rotated BMFont
    // -------------------------------------------------------------------------
    private function drawCurvedDate(dc as Dc, shiftX as Float, shiftY as Float, textColor as Number) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dowIdx = (now.day_of_week as Number) - 1;
        if (dowIdx < 0 || dowIdx >= 7) { dowIdx = 0; }
        var monIdx = (now.month as Number) - 1;
        if (monIdx < 0 || monIdx >= 12) { monIdx = 0; }

        var dayNum = now.day as Number;
        var dateStr = WEEKDAYS[dowIdx] + ", " + MONTHS[monIdx] + " " + dayNum.format("%d");

        var fontDate = _fontUiBold;
        if (fontDate != null) {
            _dateArcCache.drawCached(
                dc,
                _cx + shiftX,
                _cy + shiftY,
                _battArcR,
                127.0f,
                dateStr,
                fontDate,
                0,
                textColor,
                false
            );
        } else {
            dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
            var fbFont = Graphics.FONT_SMALL;
            var fbX = (_w * 0.34f + shiftX).toNumber();
            var fbY = (_h * 0.12f + shiftY).toNumber();
            dc.drawText(fbX, fbY, fbFont, dateStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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

        var arcR = _battArcR;
        var endDeg = _battEndDeg;

        // Active: hardware anti-aliased true circular arc + exact integer-aligned end caps
        if (!isAod) {
            if (dc has :setAntiAlias) {
                dc.setAntiAlias(true);
            }
            if (progress < 0.995f) {
                dc.setColor(_cBattTrk, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(_battPenW);
                dc.drawArc(_battCxInt, _battCyInt, _battArcRInt, Graphics.ARC_CLOCKWISE, _battArcStartInt, _battArcEndInt);
                dc.fillCircle(_battCapSX, _battCapSY, _battCapR);
                dc.fillCircle(_battCapEX, _battCapEY, _battCapR);
            }
            if (progress > 0.005f) {
                if (_themeIndex == THEME_MOCHA_COCOA) {
                    drawTopArcMochaGradient(dc, progress);
                } else {
                    var fillSpan = (_battArcStartInt - _battArcEndInt).toFloat();
                    var targetEndInt = (_battArcStartInt.toFloat() - fillSpan * progress + 0.5f).toNumber();
                    if (targetEndInt < _battArcEndInt) { targetEndInt = _battArcEndInt; }
                    if (targetEndInt > _battArcStartInt) { targetEndInt = _battArcStartInt; }

                    if (targetEndInt != _battFillEndInt) {
                        _battFillEndInt = targetEndInt;
                        if (targetEndInt == _battArcEndInt) {
                            _battFillCapX = _battCapEX;
                            _battFillCapY = _battCapEY;
                        } else if (targetEndInt == _battArcStartInt) {
                            _battFillCapX = _battCapSX;
                            _battFillCapY = _battCapSY;
                        } else {
                            var fRad = Math.toRadians(targetEndInt.toFloat());
                            _battFillCapX = Math.round(_battCxInt.toFloat() + _battArcRInt.toFloat() * Math.cos(fRad)).toNumber();
                            _battFillCapY = Math.round(_battCyInt.toFloat() - _battArcRInt.toFloat() * Math.sin(fRad)).toNumber();
                        }
                    }

                    dc.setColor(_cBattArc, Graphics.COLOR_TRANSPARENT);
                    if (targetEndInt < _battArcStartInt) {
                        dc.setPenWidth(_battPenW);
                        dc.drawArc(_battCxInt, _battCyInt, _battArcRInt, Graphics.ARC_CLOCKWISE, _battArcStartInt, targetEndInt);
                        dc.fillCircle(_battCapSX, _battCapSY, _battCapR);
                        dc.fillCircle(_battFillCapX, _battFillCapY, _battCapR);
                    } else {
                        dc.fillCircle(_battCapSX, _battCapSY, _battCapR);
                    }
                }
            }
        }

        // Equal visual gaps: arc end -> battery left, nub right -> percent left
        var gapDeg = 2.1f;
        var degPerPx = ((180.0 / Math.PI) / arcR).toFloat();
        var outlineHalf = 1.0f;
        var iconHalfLeftDeg  = (_w * 0.0242f + outlineHalf) * degPerPx;
        var iconHalfRightDeg = (_w * 0.0242f + _w * 0.0070f + outlineHalf) * degPerPx;
        var iconCenterDeg    = endDeg - gapDeg - iconHalfLeftDeg;

        var iconColor = isAod ? _aodBatt : _cBattTxt;
        FieldIcons.drawArcIcon(
            dc,
            _slotTopArc,
            _cx + shiftX,
            _cy + shiftY,
            arcR,
            iconCenterDeg,
            _w,
            progress,
            iconColor,
            isAod
        );

        var fontArc = _fontUiBold;
        if (fontArc != null) {
            var valPx = dc.getTextWidthInPixels(valStr, fontArc).toFloat();
            var valDeg = ((valPx / arcR) * (180.0 / Math.PI)).toFloat();
            var iconOuterRightDeg = iconCenterDeg - iconHalfRightDeg;
            var valCenterDeg = iconOuterRightDeg - gapDeg - (valDeg / 2.0f);
            if (isAod) {
                _topArcCache.drawDirect(
                    dc,
                    _cx + shiftX,
                    _cy + shiftY,
                    arcR,
                    valCenterDeg,
                    valStr,
                    fontArc,
                    iconColor,
                    false
                );
            } else {
                _topArcCache.drawCached(
                    dc,
                    _cx + shiftX,
                    _cy + shiftY,
                    arcR,
                    valCenterDeg,
                    valStr,
                    fontArc,
                    0,
                    iconColor,
                    false
                );
            }
        } else {
            dc.setColor(iconColor, Graphics.COLOR_TRANSPARENT);
            var fbFont = Graphics.FONT_SMALL;
            var valPx = dc.getTextWidthInPixels(valStr, fbFont).toFloat();
            var valDeg = ((valPx / arcR) * (180.0 / Math.PI)).toFloat();
            var iconOuterRightDeg = iconCenterDeg - iconHalfRightDeg;
            var valCenterDeg = iconOuterRightDeg - gapDeg - (valDeg / 2.0f);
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
        var hourStr = formatHour(_isEditorPreview ? 10 : clockTime.hour);
        var minStr  = (_isEditorPreview ? 8 : clockTime.min).format("%02d");
        var secStr  = (_isEditorPreview ? 36 : clockTime.sec).format("%02d");

        var col0X = (_w * 0.230f + 0.5f).toNumber();
        var col1X = (_w * 0.422f + 0.5f).toNumber();
        var hourY = (_h * 0.369f + 0.5f).toNumber();
        var minY  = (_h * 0.625f + 0.5f).toNumber();

        var fontFil = _fontTime;
        if (fontFil != null) {
            var holiday = _holidayEggsEnabled ? HolidayEggs.getTodayHoliday() : HolidayEggs.NONE;
            var isDiagonal = (_themeIndex == THEME_FROST_BLUE || _themeIndex == THEME_CARAMEL_PEACH);
            drawLayeredClock(dc, fontFil, _fontTimeMask, hourStr, minStr, col0X, col1X, hourY, minY, _cHour, _cMin, holiday, isDiagonal);
        }

        // Bottom-right rounded seconds pill (digit cap-height matches HR _fontWidget, exact 0px flush bottom & right)
        var secW  = (_w * 0.104f + 0.5f).toNumber();
        var secH  = (_h * 0.070f + 0.5f).toNumber();
        var secCx = (_w * 0.4751f + 0.5f).toNumber();
        var secCy = (_h * 0.7334f + 0.5f).toNumber();
        var secX  = secCx - secW / 2;
        var secY  = secCy - secH / 2;
        var secCr = secH / 2;
        var bdr   = (_w >= 440) ? 3 : 2;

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
        isCookie7 as Boolean,
        isAod as Boolean
    ) as Void {
        if (!isAod) {
            if (isCookie7) {
                drawCookie7Shape(dc, cx, cy, bgColor);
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
    private function drawCookie7Shape(dc as Dc, cx as Float, cy as Float, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var cxi = (cx + 0.5f).toNumber();
        var cyi = (cy + 0.5f).toNumber();
        var r   = _cookie7R;

        dc.fillCircle(cxi, cyi, _cookie7CenterR);
        for (var k = 0; k < 7; k++) {
            dc.fillCircle(cxi + _cookie7Dx[k], cyi + _cookie7Dy[k], r);
        }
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
            var pillR     = _r * 0.847f;
            var pillThick = (_w * 0.126f + 0.5f).toNumber();
            drawRoundedArcCCW(dc, baseCx, baseCy, pillR, pillThick, 243.0f, 297.0f, _cStepBg);
        }

        // Full-span continuous sine-wave progress bar hugging the bottom bezel curve
        var progR     = _r * 0.909f;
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
            if (!isAod && _themeIndex == THEME_MOCHA_COCOA) {
                drawWavyArcCCWMochaGradient(dc, baseCx, baseCy, progR, progThick, progStart, activeEnd, progEnd, progStart, waveAmp, waveLenDeg);
            } else {
                drawWavyArcCCW(dc, baseCx, baseCy, progR, progThick, progStart, activeEnd, progStart, waveAmp, waveLenDeg, waveActCol);
            }
        }

        // Icon + value curved along concentric smile arc centered at 270 deg (Active & AOD synced)
        var txtCol = isAod ? _aodStepTxt : _cStepTxt;
        var bgCol  = isAod ? Graphics.COLOR_BLACK : _cStepBg;
        var iconSz = _w * 0.0320f;
        var fontBot = _fontUiBold;

        if (fontBot != null) {
            if (!valStr.equals(_botCacheStr) || _slotBottomWave != _botCacheSlot) {
                _botCacheStr = valStr;
                _botCacheSlot = _slotBottomWave;

                var fMeas = fontBot;
                var textW = dc.getTextWidthInPixels(valStr, fMeas).toFloat();
                var iconW = _w * 0.060f;
                var gapPx = _w * 0.018f;
                _botUseCompact = false;
                var fontBotSm = _fontUiBoldSm;
                if ((iconW + gapPx + textW) > (_w * 0.42f) && fontBotSm != null) {
                    _botUseCompact = true;
                    fMeas = fontBotSm;
                    textW = dc.getTextWidthInPixels(valStr, fMeas).toFloat();
                }

                var degPerPx = ((180.0 / Math.PI) / _stepTextR).toFloat();
                var iconSpanDeg = iconW * degPerPx;
                var gapDeg      = gapPx * degPerPx;
                var textSpanDeg = textW * degPerPx;
                var totalDeg    = iconSpanDeg + gapDeg + textSpanDeg;
                var leftEdgeDeg = 270.0f - (totalDeg * 0.5f);
                var iconAngleDeg = leftEdgeDeg + (iconSpanDeg * 0.5f);
                var textAngleDeg = leftEdgeDeg + iconSpanDeg + gapDeg + (textSpanDeg * 0.5f);

                _botTextAngleDeg = textAngleDeg;
                var iRad = Math.toRadians(iconAngleDeg);
                _botIconOffX = (_stepTextR * Math.cos(iRad)).toFloat();
                _botIconOffY = (-_stepTextR * Math.sin(iRad)).toFloat();
                _botIconRotRad = Math.toRadians(270.0f - iconAngleDeg).toFloat();
            }

            var ix = baseCx + _botIconOffX;
            var iy = baseCy + _botIconOffY;
            if (_slotBottomWave == DataFields.DATA_STEPS) {
                FieldIcons.drawRotatedFootprintsIcon(dc, ix, iy, iconSz, _botIconRotRad, txtCol, isAod);
            } else {
                FieldIcons.drawFieldIcon(dc, _slotBottomWave, ix, iy, iconSz, txtCol, bgCol, isAod, reading);
            }

            var useBotFont = (_botUseCompact && _fontUiBoldSm != null) ? (_fontUiBoldSm as WatchUi.FontResource) : fontBot;
            var useBotTag = _botUseCompact ? 1 : 0;
            _botArcCache.drawCached(
                dc,
                baseCx,
                baseCy,
                _stepTextR,
                _botTextAngleDeg,
                valStr,
                useBotFont,
                useBotTag,
                txtCol,
                true
            );
        } else {
            var textY   = (baseCy + _r * 0.771f + 0.5f).toNumber();
            var useFont = _fontSteps;
            var textW   = dc.getTextWidthInPixels(valStr, useFont);
            var iconW   = (_w * 0.060f + 0.5f).toNumber();
            var gap     = (_w * 0.018f + 0.5f).toNumber();
            if ((iconW + gap + textW) > (_w * 0.42f)) {
                useFont = _fontWidgetCompact;
                textW = dc.getTextWidthInPixels(valStr, useFont);
            }
            var totalW  = iconW + gap + textW;
            var startX  = (baseCx - totalW / 2.0f).toNumber();

            FieldIcons.drawFieldIcon(dc, _slotBottomWave, startX + iconW / 2.0f, textY.toFloat(), iconSz, txtCol, bgCol, isAod, reading);

            dc.setColor(txtCol, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                startX + iconW + gap,
                textY,
                useFont,
                valStr,
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }
    }

    // -------------------------------------------------------------------------
    // Arc Drawing Helpers
    // -------------------------------------------------------------------------
    private function sampleMochaGradient(t as Float) as Number {
        if (t <= 0.0f) {
            return MOCHA_GRAD_START;
        }
        if (t >= 1.0f) {
            return MOCHA_GRAD_END;
        }
        if (t < 0.5f) {
            return ColorUtils.mix(MOCHA_GRAD_START, MOCHA_GRAD_MID, t * 2.0f);
        }
        return ColorUtils.mix(MOCHA_GRAD_MID, MOCHA_GRAD_END, (t - 0.5f) * 2.0f);
    }

    // Fixed-track gradient for Mocha Cocoa (#14) top-right arc:
    // Left (t=0.0, _battArcStartInt) Soft Oat Cream -> Right (t=1.0, _battArcEndInt) Warm Dark Roast Cocoa
    private function drawTopArcMochaGradient(dc as Dc, progress as Float) as Void {
        var p = progress;
        if (p < 0.0f) { p = 0.0f; }
        if (p > 1.0f) { p = 1.0f; }

        var startDeg = _battArcStartInt.toFloat();
        var fullSpan = (_battArcStartInt - _battArcEndInt).toFloat();
        var activeSpan = fullSpan * p;

        dc.setColor(sampleMochaGradient(0.0f), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(_battCapSX, _battCapSY, _battCapR);
        if (activeSpan <= 0.1f) {
            return;
        }

        var steps = (activeSpan * 2.0f + 0.5f).toNumber();
        if (steps < 2) { steps = 2; }

        var cxF = _battCxInt.toFloat();
        var cyF = _battCyInt.toFloat();
        var rF  = _battArcRInt.toFloat();
        var prevX = _battCapSX;
        var prevY = _battCapSY;

        dc.setPenWidth(_battPenW);
        for (var i = 1; i <= steps; i++) {
            var frac = i.toFloat() / steps.toFloat();
            var deg = startDeg - activeSpan * frac;
            var rad = Math.toRadians(deg);
            var px = Math.round(cxF + rF * Math.cos(rad)).toNumber();
            var py = Math.round(cyF - rF * Math.sin(rad)).toNumber();

            var tSeg = ((i.toFloat() - 0.5f) / steps.toFloat()) * p;
            dc.setColor(sampleMochaGradient(tSeg), Graphics.COLOR_TRANSPARENT);
            dc.drawLine(prevX, prevY, px, py);

            prevX = px;
            prevY = py;
        }

        dc.setColor(sampleMochaGradient(p), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(prevX, prevY, _battCapR);
    }

    // Fixed-track gradient for Mocha Cocoa (#14) bottom wavy progress bar:
    // Left (t=0.0, phaseOriginDeg) Soft Oat Cream -> Right (t=1.0, fullEndDeg) Warm Dark Roast Cocoa
    private function drawWavyArcCCWMochaGradient(
        dc as Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        penWidth as Number,
        startDeg as Float,
        endDeg as Float,
        fullEndDeg as Float,
        phaseOriginDeg as Float,
        amp as Float,
        waveLenDeg as Float
    ) as Void {
        var span = endDeg - startDeg;
        if (span <= 0.1f) {
            return;
        }
        var fullSpan = fullEndDeg - phaseOriginDeg;
        if (fullSpan <= 0.1f) {
            fullSpan = 1.0f;
        }

        var capR = (penWidth / 2.0f + 0.35f).toNumber();
        if (capR < 1) { capR = 1; }

        var steps = (span * 2.2f).toNumber();
        if (steps < 6) { steps = 6; }

        var prevX = 0;
        var prevY = 0;
        var prevDeg = startDeg;
        dc.setPenWidth(penWidth);

        for (var i = 0; i <= steps; i++) {
            var deg = startDeg + (span * i.toFloat() / steps.toFloat());
            var phase = (2.0 * Math.PI * (deg - phaseOriginDeg)) / waveLenDeg;
            var r = radius + amp * Math.sin(phase);
            var rad = Math.toRadians(deg);
            var px = (cx + r * Math.cos(rad)).toNumber();
            var py = (cy - r * Math.sin(rad)).toNumber();

            if (i > 0) {
                var midDeg = (prevDeg + deg) * 0.5f;
                var tSeg = (midDeg - phaseOriginDeg) / fullSpan;
                dc.setColor(sampleMochaGradient(tSeg), Graphics.COLOR_TRANSPARENT);
                dc.drawLine(prevX, prevY, px, py);
            }
            if (penWidth >= 4 && (i == 0 || i == steps || (i % 2) == 0)) {
                var tPt = (deg - phaseOriginDeg) / fullSpan;
                dc.setColor(sampleMochaGradient(tPt), Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(px, py, capR);
            }
            prevX = px;
            prevY = py;
            prevDeg = deg;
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
