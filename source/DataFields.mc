import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.WatchUi;
import Toybox.Weather;

module DataFields {

    // -------------------------------------------------------------------------
    // Unified Data Field Enum IDs (must stay in exact sync with settings.xml)
    // Group A (0..10): Progress-capable fields (Top Arc, Bottom Wave, & Chips)
    // -------------------------------------------------------------------------
    const DATA_BATTERY       = 0;
    const DATA_STEPS         = 1;
    const DATA_BODY_BATTERY  = 2;
    const DATA_STRESS        = 3;
    const DATA_INTENSITY_MIN = 4;
    const DATA_PRECIP_CHANCE = 5;
    const DATA_HUMIDITY      = 6;
    const DATA_UV_INDEX      = 7;
    const DATA_MOVE_BAR      = 8;
    const DATA_CALORIES      = 9;
    const DATA_FLOORS        = 10; // Barometer devices only (e.g. Venu 3, Forerunner 265)

    // Group B (11..23): Single-value fields (Right 3 Chips only)
    const DATA_HEART_RATE    = 11;
    const DATA_WEATHER       = 12;
    const DATA_FEELS_LIKE    = 13;
    const DATA_DISTANCE      = 14;
    const DATA_NOTIFICATIONS = 15;
    const DATA_SUN_EVENT     = 16;
    const DATA_RESPIRATION   = 17;
    const DATA_RECOVERY_TIME = 18;
    const DATA_BATTERY_DAYS  = 19;
    const DATA_DUAL_TIME     = 20;
    const DATA_RESTING_HR    = 21;
    const DATA_VO2_MAX       = 22;
    const DATA_NONE          = 23;

    const MAX_PROGRESS_ID    = 10;
    const MAX_FIELD_ID       = 23;

    // Dual-time UTC offset bounds in minutes (-12:00 .. +14:00)
    const DUAL_TZ_MIN_OFFSET_MIN = -720;
    const DUAL_TZ_MAX_OFFSET_MIN = 840;

    // Normalize DualTimeOffset property value to total offset minutes [-720..+840].
    // Legacy values stored whole hours in [-12..-1] or [1..14], which are strictly
    // disjoint from valid non-zero minute offsets (|offset| >= 30), enabling lossless migration.
    function normalizeDualTimeOffsetMinutes(rawVal as Number) as Number {
        var mins = rawVal;
        if (mins != 0 && mins >= -12 && mins <= 14) {
            mins = mins * 60;
        }
        if (mins < DUAL_TZ_MIN_OFFSET_MIN) {
            mins = DUAL_TZ_MIN_OFFSET_MIN;
        } else if (mins > DUAL_TZ_MAX_OFFSET_MIN) {
            mins = DUAL_TZ_MAX_OFFSET_MIN;
        }
        return mins;
    }

    // Weather icon categories (11 monochrome geometric styles)
    const WX_CLEAR_DAY     = 0;
    const WX_CLEAR_NIGHT   = 1;
    const WX_PCLOUDY_DAY   = 2;
    const WX_PCLOUDY_NIGHT = 3;
    const WX_CLOUDY        = 4;
    const WX_SHOWER        = 5;
    const WX_RAIN          = 6;
    const WX_TSTORM        = 7;
    const WX_SNOW          = 8;
    const WX_FOG           = 9;
    const WX_WINDY         = 10;

    // Complication subscription bitmask
    const SUB_BB       = 1;
    const SUB_STRESS   = 2;
    const SUB_RECOVERY = 4;
    const SUB_VO2      = 8;
    const SUB_SUN      = 16;

    // Stale data timeout thresholds (seconds)
    const MAX_AGE_HR_SEC           = 600;   // 10 minutes
    const MAX_AGE_BODY_BATTERY_SEC = 1800;  // 30 minutes
    const MAX_AGE_STRESS_SEC       = 1800;  // 30 minutes
    const MAX_AGE_WEATHER_SEC      = 10800; // 3 hours

    class FieldReading {
        var fullStr as String = "--";
        var shortStr as String = "--";
        var progress as Float = 0.0f;
        var wxCat as Number = WX_CLEAR_DAY;
        var isNextSunrise as Boolean = true;
        var valid as Boolean = false;

        function initialize() {
        }

        function reset() as Void {
            fullStr = "--";
            shortStr = "--";
            progress = 0.0f;
            wxCat = WX_CLEAR_DAY;
            isNextSunrise = true;
            valid = false;
        }
    }

    // Hardware & subscription state
    var _floorsSupported as Boolean or Null = null;
    var _subMask as Number = 0;
    var _editorPreview as Boolean = false;

    function setEditorPreview(enabled as Boolean) as Void {
        _editorPreview = enabled;
    }

    // Complication & sensor caches (with timestamps for stale expiration)
    var _lastBodyBattery as Number or Null = null;
    var _lastBodyBatterySec as Number or Null = null;
    var _lastStress as Number or Null = null;
    var _lastStressSec as Number or Null = null;
    var _lastRecoveryHrs as Number or Null = null;
    var _lastVo2Max as Number or Null = null;

    // Per-frame caches (avoid redundant API calls across 5 slots in the same onUpdate)
    var _frameNowMoment as Time.Moment or Null = null;
    var _frameActInfo as ActivityMonitor.Info or Null = null;
    var _frameActLoaded as Boolean = false;
    var _frameWx as Weather.CurrentConditions or Null = null;
    var _frameWxLoaded as Boolean = false;
    var _frameDevSettings as System.DeviceSettings or Null = null;
    var _frameStats as System.Stats or Null = null;

    // Daily sunrise / sunset cache in local seconds since midnight [0..86399]
    // (60s retry throttle if unavailable; cached Complication Ids avoid per-frame allocations)
    var _sunCacheDayKey as Number = -1;
    var _sunLastTrySec as Number = -1;
    var _sunriseSec as Number or Null = null;
    var _sunsetSec as Number or Null = null;
    var _sunriseCompId as Complications.Id or Null = null;
    var _sunsetCompId as Complications.Id or Null = null;
    var _isNight as Boolean = false;

    function supportsFloors() as Boolean {
        var cached = _floorsSupported;
        if (cached != null) {
            return cached;
        }
        var resOk = false;
        try {
            var caps = WatchUi.loadResource(Rez.JsonData.DeviceCaps);
            if (caps instanceof Dictionary) {
                var b = (caps as Dictionary)["barometer"];
                if ((b instanceof Boolean) && (b as Boolean)) {
                    resOk = true;
                }
            }
        } catch (ex) {
            DebugLog.logCatch("cap", ex);
        }
        var apiOk = false;
        try {
            var info = ActivityMonitor.getInfo();
            if (info != null && (info has :floorsClimbed)) {
                apiOk = true;
            }
        } catch (ex2) {
            DebugLog.logCatch("act", ex2);
        }
        var supported = resOk && apiOk;
        _floorsSupported = supported;
        return supported;
    }

    function sanitizeProgressField(id as Number, fallback as Number) as Number {
        if (id < 0 || id > MAX_PROGRESS_ID) {
            return fallback;
        }
        if (id == DATA_FLOORS && !supportsFloors()) {
            return fallback;
        }
        return id;
    }

    function sanitizeChipField(id as Number, fallback as Number) as Number {
        if (id < 0 || id > MAX_FIELD_ID) {
            return fallback;
        }
        if (id == DATA_FLOORS && !supportsFloors()) {
            return fallback;
        }
        return id;
    }

    function syncSubscriptions(slots as Array<Number>) as Void {
        if (_editorPreview || !(Toybox has :Complications)) {
            return;
        }
        var needed = 0;
        var n = slots.size();
        for (var i = 0; i < n; i++) {
            var fid = slots[i];
            if (fid == DATA_BODY_BATTERY) {
                needed |= SUB_BB;
            } else if (fid == DATA_STRESS) {
                needed |= SUB_STRESS;
            } else if (fid == DATA_RECOVERY_TIME) {
                needed |= SUB_RECOVERY;
            } else if (fid == DATA_VO2_MAX) {
                needed |= SUB_VO2;
            } else if (fid == DATA_SUN_EVENT || fid == DATA_WEATHER) {
                needed |= SUB_SUN;
            }
        }
        if (needed == _subMask) {
            return;
        }
        unsubscribeAll();
        if ((needed & SUB_BB) != 0) {
            subscribeOne(:COMPLICATION_TYPE_BODY_BATTERY, Complications.COMPLICATION_TYPE_BODY_BATTERY);
        }
        if ((needed & SUB_STRESS) != 0 && (Complications has :COMPLICATION_TYPE_STRESS)) {
            subscribeOne(:COMPLICATION_TYPE_STRESS, Complications.COMPLICATION_TYPE_STRESS);
        }
        if ((needed & SUB_RECOVERY) != 0 && (Complications has :COMPLICATION_TYPE_RECOVERY_TIME)) {
            subscribeOne(:COMPLICATION_TYPE_RECOVERY_TIME, Complications.COMPLICATION_TYPE_RECOVERY_TIME);
        }
        if ((needed & SUB_VO2) != 0) {
            if (Complications has :COMPLICATION_TYPE_VO2MAX_RUN) {
                subscribeOne(:COMPLICATION_TYPE_VO2MAX_RUN, Complications.COMPLICATION_TYPE_VO2MAX_RUN);
            }
            if (Complications has :COMPLICATION_TYPE_VO2MAX_BIKE) {
                subscribeOne(:COMPLICATION_TYPE_VO2MAX_BIKE, Complications.COMPLICATION_TYPE_VO2MAX_BIKE);
            }
        }
        if ((needed & SUB_SUN) != 0) {
            if (Complications has :COMPLICATION_TYPE_SUNRISE) {
                subscribeOne(:COMPLICATION_TYPE_SUNRISE, Complications.COMPLICATION_TYPE_SUNRISE);
            }
            if (Complications has :COMPLICATION_TYPE_SUNSET) {
                subscribeOne(:COMPLICATION_TYPE_SUNSET, Complications.COMPLICATION_TYPE_SUNSET);
            }
        }
        _subMask = needed;
    }

    function unsubscribeAll() as Void {
        _subMask = 0;
        try {
            if ((Toybox has :Complications) && (Complications has :unsubscribeFromAllUpdates)) {
                Complications.unsubscribeFromAllUpdates();
            }
        } catch (ex) {
            DebugLog.logCatch("comp", ex);
        }
    }

    function subscribeOne(sym as Symbol, cType as Complications.Type) as Void {
        try {
            if (Complications has sym) {
                Complications.subscribeToUpdates(new Complications.Id(cType));
            }
        } catch (ex) {
            DebugLog.logCatch("comp", ex);
        }
    }

    function beginFrame(clockTime as System.ClockTime) as Void {
        _frameNowMoment = Time.now();
        _frameActInfo = null;
        _frameActLoaded = false;
        _frameWx = null;
        _frameWxLoaded = false;
        _frameDevSettings = System.getDeviceSettings();
        if (_editorPreview) {
            _frameStats = null;
            _isNight = false;
            return;
        }
        _frameStats = System.getSystemStats();
        _isNight = updateSunCacheAndNight(clockTime);
    }

    function isNight() as Boolean {
        return _isNight;
    }

    function getDevSettings() as System.DeviceSettings or Null {
        if (_frameDevSettings == null) {
            _frameDevSettings = System.getDeviceSettings();
        }
        return _frameDevSettings;
    }

    function getStats() as System.Stats {
        var s = _frameStats;
        if (s == null) {
            s = System.getSystemStats();
            _frameStats = s;
        }
        return s;
    }

    function getActInfo() as ActivityMonitor.Info or Null {
        if (!_frameActLoaded) {
            _frameActLoaded = true;
            try {
                _frameActInfo = ActivityMonitor.getInfo();
            } catch (ex) {
                DebugLog.logCatch("act", ex);
                _frameActInfo = null;
            }
        }
        return _frameActInfo;
    }

    function getNowSec() as Number {
        var nowMoment = (_frameNowMoment != null) ? (_frameNowMoment as Time.Moment) : Time.now();
        return nowMoment.value();
    }

    function isStaleMoment(moment as Time.Moment or Null, maxAgeSec as Number) as Boolean {
        if (moment == null) {
            return false;
        }
        var age = getNowSec() - moment.value();
        if (age < 0) {
            return false;
        }
        return age > maxAgeSec;
    }

    function isStaleSec(tsSec as Number or Null, maxAgeSec as Number) as Boolean {
        if (tsSec == null) {
            return true;
        }
        var age = getNowSec() - tsSec;
        if (age < 0) {
            return false;
        }
        return age > maxAgeSec;
    }

    function getWeather() as Weather.CurrentConditions or Null {
        if (!_frameWxLoaded) {
            _frameWxLoaded = true;
            try {
                if (Toybox has :Weather) {
                    _frameWx = Weather.getCurrentConditions();
                }
            } catch (ex) {
                DebugLog.logCatch("wx", ex);
                _frameWx = null;
            }
        }
        return _frameWx;
    }

    function getFreshWeatherConditions() as Weather.CurrentConditions or Null {
        var cc = getWeather();
        if (cc == null) {
            return null;
        }
        if ((cc has :observationTime) && isStaleMoment(cc.observationTime, MAX_AGE_WEATHER_SEC)) {
            return null;
        }
        return cc;
    }

    function readSunComplicationLocalSec(sym as Symbol, cType as Complications.Type, isSunrise as Boolean) as Number or Null {
        try {
            if ((Toybox has :Complications) && (Complications has :getComplication) && (Complications has sym)) {
                var cid = isSunrise ? _sunriseCompId : _sunsetCompId;
                if (cid == null) {
                    cid = new Complications.Id(cType);
                    if (isSunrise) {
                        _sunriseCompId = cid;
                    } else {
                        _sunsetCompId = cid;
                    }
                }
                var c = Complications.getComplication(cid);
                if (c != null) {
                    var sec = toNumberOrNull(c.value);
                    if (sec != null && sec >= 0 && sec < 86400) {
                        return sec;
                    }
                }
            }
        } catch (ex) {
            DebugLog.logCatch("sun", ex);
        }
        return null;
    }

    function momentToLocalSec(m as Time.Moment) as Number or Null {
        var info = Gregorian.info(m, Time.FORMAT_SHORT);
        var sec = (info.hour as Number) * 3600 + (info.min as Number) * 60 + (info.sec as Number);
        if (sec >= 0 && sec < 86400) {
            return sec;
        }
        return null;
    }

    function updateSunCacheAndNight(clockTime as System.ClockTime) as Boolean {
        var nowMoment = (_frameNowMoment != null) ? (_frameNowMoment as Time.Moment) : Time.now();
        var nowEpochSec = nowMoment.value();
        var nowLocalSec = clockTime.hour * 3600 + clockTime.min * 60 + clockTime.sec;
        var nowInfo = Gregorian.info(nowMoment, Time.FORMAT_SHORT);
        var dayKey = (nowInfo.year as Number) * 10000 + (nowInfo.month as Number) * 100 + (nowInfo.day as Number);

        if (dayKey != _sunCacheDayKey) {
            _sunriseSec = null;
            _sunsetSec = null;
        }

        var needRefresh = (dayKey != _sunCacheDayKey) || (_sunriseSec == null) || (_sunsetSec == null);
        if (needRefresh && (_sunLastTrySec < 0 || (nowEpochSec - _sunLastTrySec) >= 60 || dayKey != _sunCacheDayKey)) {
            _sunLastTrySec = nowEpochSec;

            // Priority 1: Toybox.Complications (no Positioning permission required; local seconds since midnight)
            var srLocal = readSunComplicationLocalSec(:COMPLICATION_TYPE_SUNRISE, Complications.COMPLICATION_TYPE_SUNRISE, true);
            var ssLocal = readSunComplicationLocalSec(:COMPLICATION_TYPE_SUNSET, Complications.COMPLICATION_TYPE_SUNSET, false);

            // Priority 2 fallback: Weather observationLocationPosition -> Weather.getSunrise / getSunset
            if ((srLocal == null || ssLocal == null || srLocal >= ssLocal) &&
                (Toybox has :Weather) && (Weather has :getSunrise) && (Weather has :getSunset)) {
                var cond = getWeather();
                if (cond != null && (cond has :observationLocationPosition)) {
                    var pos = cond.observationLocationPosition;
                    if (pos != null) {
                        try {
                            var srMom = Weather.getSunrise(pos, nowMoment);
                            var ssMom = Weather.getSunset(pos, nowMoment);
                            if (srMom != null && ssMom != null) {
                                srLocal = momentToLocalSec(srMom);
                                ssLocal = momentToLocalSec(ssMom);
                            }
                        } catch (ex) {
                            DebugLog.logCatch("sun", ex);
                        }
                    }
                }
            }

            if (srLocal != null && ssLocal != null && srLocal < ssLocal) {
                _sunriseSec = srLocal;
                _sunsetSec = ssLocal;
                _sunCacheDayKey = dayKey;
            }
        }

        var srSec = _sunriseSec;
        var ssSec = _sunsetSec;
        if (dayKey == _sunCacheDayKey && srSec != null && ssSec != null && srSec < ssSec) {
            return (nowLocalSec < srSec) || (nowLocalSec >= ssSec);
        }
        return (clockTime.hour >= 18) || (clockTime.hour < 6);
    }

    // -------------------------------------------------------------------------
    // Main Unified Data Field Reader (in-place into pre-allocated FieldReading)
    // -------------------------------------------------------------------------
    function readFieldInto(
        fieldId as Number,
        out as FieldReading,
        clockTime as System.ClockTime,
        calGoal as Number,
        dualOffset as Number
    ) as Void {
        out.reset();
        var r = out;
        if (_editorPreview) {
            readPreviewField(fieldId, r, calGoal);
            return;
        }

        if (fieldId == DATA_BATTERY) {
            var pct = getStats().battery;
            if (pct < 0.0f) { pct = 0.0f; }
            if (pct > 100.0f) { pct = 100.0f; }
            var s = (pct + 0.5f).toNumber().format("%d") + "%";
            r.fullStr = s;
            r.shortStr = s;
            r.progress = pct / 100.0f;
            r.valid = true;
            return;
        }

        if (fieldId == DATA_STEPS) {
            var info = getActInfo();
            var steps = 0;
            var goal = 10000;
            if (info != null) {
                if (info.steps != null) { steps = info.steps as Number; }
                if (info.stepGoal != null && (info.stepGoal as Number) > 0) { goal = info.stepGoal as Number; }
            }
            r.fullStr = formatWithCommas(steps);
            r.shortStr = formatCompactCount(steps);
            r.progress = clamp01(steps.toFloat() / goal.toFloat());
            r.valid = true;
            return;
        }

        if (fieldId == DATA_BODY_BATTERY) {
            var bb = readBodyBattery();
            if (bb != null) {
                var s = bb.format("%d");
                r.fullStr = s + "%";
                r.shortStr = s;
                r.progress = clamp01(bb.toFloat() / 100.0f);
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_STRESS) {
            var st = readStress();
            if (st != null) {
                var s = st.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.progress = clamp01(st.toFloat() / 100.0f);
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_INTENSITY_MIN) {
            var info = getActInfo();
            var total = 0;
            var goal = 150;
            var ok = false;
            if (info != null) {
                if (info.activeMinutesWeek != null) {
                    var amw = info.activeMinutesWeek as ActivityMonitor.ActiveMinutes;
                    total = amw.total;
                    ok = true;
                }
                if (info.activeMinutesWeekGoal != null && (info.activeMinutesWeekGoal as Number) > 0) {
                    goal = info.activeMinutesWeekGoal as Number;
                }
            }
            if (ok) {
                r.fullStr = total.format("%d") + "/" + goal.format("%d");
                r.shortStr = total.format("%d") + "m";
                r.progress = clamp01(total.toFloat() / goal.toFloat());
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_PRECIP_CHANCE) {
            var cond = getFreshWeatherConditions();
            if (cond != null && cond.precipitationChance != null) {
                var pc = cond.precipitationChance as Number;
                if (pc < 0) { pc = 0; }
                if (pc > 100) { pc = 100; }
                var s = pc.format("%d") + "%";
                r.fullStr = s;
                r.shortStr = s;
                r.progress = pc.toFloat() / 100.0f;
                r.valid = true;
            } else {
                r.fullStr = "--%";
                r.shortStr = "--%";
            }
            return;
        }

        if (fieldId == DATA_HUMIDITY) {
            var cond = getFreshWeatherConditions();
            if (cond != null && cond.relativeHumidity != null) {
                var hu = cond.relativeHumidity as Number;
                if (hu < 0) { hu = 0; }
                if (hu > 100) { hu = 100; }
                var s = hu.format("%d") + "%";
                r.fullStr = s;
                r.shortStr = s;
                r.progress = hu.toFloat() / 100.0f;
                r.valid = true;
            } else {
                r.fullStr = "--%";
                r.shortStr = "--%";
            }
            return;
        }

        if (fieldId == DATA_UV_INDEX) {
            var cond = getFreshWeatherConditions();
            if (cond != null && (cond has :uvIndex) && cond.uvIndex != null) {
                var uv = Math.round((cond.uvIndex as Numeric).toFloat()).toNumber();
                if (uv < 0) { uv = 0; }
                r.fullStr = "UV " + uv.format("%d");
                r.shortStr = "UV" + uv.format("%d");
                r.progress = clamp01(uv.toFloat() / 11.0f);
                r.valid = true;
            } else {
                r.fullStr = "UV --";
                r.shortStr = "UV-";
            }
            return;
        }

        if (fieldId == DATA_MOVE_BAR) {
            var info = getActInfo();
            if (info != null && (info has :moveBarLevel) && info.moveBarLevel != null) {
                var lvl = info.moveBarLevel as Number;
                if (lvl < 0) { lvl = 0; }
                if (lvl > 5) { lvl = 5; }
                var s = lvl.format("%d") + "/5";
                r.fullStr = s;
                r.shortStr = s;
                r.progress = lvl.toFloat() / 5.0f;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_CALORIES) {
            var info = getActInfo();
            var cals = 0;
            var ok = false;
            if (info != null && info.calories != null) {
                cals = info.calories as Number;
                ok = true;
            }
            var g = (calGoal > 0) ? calGoal : 2000;
            if (ok) {
                r.fullStr = formatWithCommas(cals);
                r.shortStr = formatCompactCount(cals);
                r.progress = clamp01(cals.toFloat() / g.toFloat());
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_FLOORS) {
            var info = getActInfo();
            if (info != null && (info has :floorsClimbed) && info.floorsClimbed != null) {
                var fl = info.floorsClimbed as Number;
                var fg = 10;
                if ((info has :floorsClimbedGoal) && info.floorsClimbedGoal != null && (info.floorsClimbedGoal as Number) > 0) {
                    fg = info.floorsClimbedGoal as Number;
                }
                var ratioStr = fl.format("%d") + "/" + fg.format("%d");
                r.fullStr = ratioStr;
                r.shortStr = (ratioStr.length() <= 5) ? ratioStr : fl.format("%d");
                r.progress = clamp01(fl.toFloat() / fg.toFloat());
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_HEART_RATE) {
            var hr = readHeartRate();
            if (hr != null) {
                var s = hr.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_WEATHER) {
            var cond = getFreshWeatherConditions();
            r.wxCat = _isNight ? WX_CLEAR_NIGHT : WX_CLEAR_DAY;
            r.fullStr = "--°";
            r.shortStr = "--°";
            if (cond != null) {
                if (cond.temperature != null) {
                    var tStr = formatTemperature((cond.temperature as Numeric).toFloat());
                    r.fullStr = tStr;
                    r.shortStr = tStr;
                    r.valid = true;
                }
                if (cond.condition != null) {
                    r.wxCat = mapWeatherCategory(cond.condition as Weather.Condition, _isNight);
                }
            }
            return;
        }

        if (fieldId == DATA_FEELS_LIKE) {
            var cond = getFreshWeatherConditions();
            r.fullStr = "--°";
            r.shortStr = "--°";
            if (cond != null && (cond has :feelsLikeTemperature) && cond.feelsLikeTemperature != null) {
                var tStr = formatTemperature((cond.feelsLikeTemperature as Numeric).toFloat());
                r.fullStr = tStr;
                r.shortStr = tStr;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_DISTANCE) {
            var info = getActInfo();
            if (info != null && info.distance != null) {
                var cm = (info.distance as Number).toFloat();
                var ds = getDevSettings();
                var isStatute = (ds != null && ds.distanceUnits == System.UNIT_STATUTE);
                var val = isStatute ? (cm / 160934.4f) : (cm / 100000.0f);
                var numStr = (val >= 100.0f) ? val.format("%.0f") : val.format("%.1f");
                if (isStatute) {
                    var shortNumStr = (val >= 9.95f) ? val.format("%.0f") : val.format("%.1f");
                    r.fullStr = numStr + "mi";
                    r.shortStr = shortNumStr + "mi";
                } else {
                    r.fullStr = numStr + "km";
                    r.shortStr = numStr + "k";
                }
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_NOTIFICATIONS) {
            var ds = getDevSettings();
            var cnt = 0;
            if (ds != null && (ds has :notificationCount) && ds.notificationCount != null) {
                cnt = ds.notificationCount as Number;
            }
            var s = cnt.format("%d");
            r.fullStr = s;
            r.shortStr = s;
            r.valid = true;
            return;
        }

        if (fieldId == DATA_SUN_EVENT) {
            var nowLocalSec = clockTime.hour * 3600 + clockTime.min * 60 + clockTime.sec;
            var srSec = _sunriseSec;
            var ssSec = _sunsetSec;
            if (srSec != null && ssSec != null && srSec < ssSec) {
                var targetSec = srSec;
                var daySpan = ssSec - srSec;
                var nightSpan = 86400 - daySpan;
                if (nowLocalSec < srSec) {
                    targetSec = srSec;
                    r.isNextSunrise = true;
                    if (nightSpan > 0) {
                        var elapsedPre = (86400 - ssSec) + nowLocalSec;
                        r.progress = clamp01(elapsedPre.toFloat() / nightSpan.toFloat());
                    }
                } else if (nowLocalSec < ssSec) {
                    targetSec = ssSec;
                    r.isNextSunrise = false;
                    if (daySpan > 0) {
                        r.progress = clamp01((nowLocalSec - srSec).toFloat() / daySpan.toFloat());
                    }
                } else {
                    targetSec = srSec;
                    r.isNextSunrise = true;
                    if (nightSpan > 0) {
                        r.progress = clamp01((nowLocalSec - ssSec).toFloat() / nightSpan.toFloat());
                    }
                }
                var evHour = (targetSec / 3600) % 24;
                var evMin = (targetSec % 3600) / 60;
                var s = formatClockHM(evHour, evMin);
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            } else {
                r.fullStr = "--:--";
                r.shortStr = "--:--";
                r.progress = 0.0f;
                r.isNextSunrise = _isNight;
            }
            return;
        }

        if (fieldId == DATA_RESPIRATION) {
            var info = getActInfo();
            if (info != null && (info has :respirationRate) && info.respirationRate != null) {
                var rr = info.respirationRate as Number;
                var s = rr.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_RECOVERY_TIME) {
            var hrs = readRecoveryHours();
            if (hrs != null) {
                var s = hrs.format("%d") + "h";
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_BATTERY_DAYS) {
            var st = getStats();
            if ((st has :batteryInDays) && st.batteryInDays != null) {
                var days = Math.round((st.batteryInDays as Numeric).toFloat()).toNumber();
                if (days < 0) { days = 0; }
                var s = days.format("%d") + "d";
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_DUAL_TIME) {
            var nowMoment = (_frameNowMoment != null) ? (_frameNowMoment as Time.Moment) : Time.now();
            var offMin = normalizeDualTimeOffsetMinutes(dualOffset);
            var uInfo = Gregorian.utcInfo(nowMoment, Time.FORMAT_SHORT);
            var utcTotalMin = (uInfo.hour as Number) * 60 + (uInfo.min as Number);
            var dualTotalMin = (utcTotalMin + offMin) % 1440;
            if (dualTotalMin < 0) {
                dualTotalMin += 1440;
            }
            var s = formatClockHM(dualTotalMin / 60, dualTotalMin % 60);
            r.fullStr = s;
            r.shortStr = s;
            r.valid = true;
            return;
        }

        if (fieldId == DATA_RESTING_HR) {
            var rhr = readRestingHr();
            if (rhr != null) {
                var s = rhr.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return;
        }

        if (fieldId == DATA_VO2_MAX) {
            var vo2 = readVo2Max();
            if (vo2 != null) {
                var s = vo2.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return;
        }

        // DATA_NONE or unknown
        r.fullStr = "";
        r.shortStr = "";
    }

    function readPreviewField(fieldId as Number, r as FieldReading, calGoal as Number) as Void {
        var s = "";
        r.valid = true;
        switch (fieldId) {
            case DATA_BATTERY:
                r.fullStr = "66%";
                r.shortStr = "66%";
                r.progress = 0.66f;
                return;
            case DATA_STEPS:
                r.fullStr = "3,469";
                r.shortStr = "3.4k";
                r.progress = 3469.0f / 8000.0f;
                return;
            case DATA_BODY_BATTERY:
                r.fullStr = "82%";
                r.shortStr = "82";
                r.progress = 0.82f;
                return;
            case DATA_STRESS:
                r.fullStr = "28";
                r.shortStr = "28";
                r.progress = 0.28f;
                return;
            case DATA_INTENSITY_MIN:
                r.fullStr = "95/150";
                r.shortStr = "95m";
                r.progress = 95.0f / 150.0f;
                return;
            case DATA_PRECIP_CHANCE:
                r.fullStr = "10%";
                r.shortStr = "10%";
                r.progress = 0.10f;
                return;
            case DATA_HUMIDITY:
                r.fullStr = "52%";
                r.shortStr = "52%";
                r.progress = 0.52f;
                return;
            case DATA_UV_INDEX:
                r.fullStr = "UV 4";
                r.shortStr = "UV4";
                r.progress = 4.0f / 11.0f;
                return;
            case DATA_MOVE_BAR:
                r.fullStr = "1/5";
                r.shortStr = "1/5";
                r.progress = 0.2f;
                return;
            case DATA_CALORIES:
                r.fullStr = "1,240";
                r.shortStr = "1.2k";
                r.progress = clamp01(1240.0f / ((calGoal > 0) ? calGoal : 2000).toFloat());
                return;
            case DATA_FLOORS:
                r.fullStr = "6/10";
                r.shortStr = "6/10";
                r.progress = 0.6f;
                return;
            case DATA_HEART_RATE:
                r.fullStr = "72";
                r.shortStr = "72";
                r.progress = 0.72f;
                return;
            case DATA_WEATHER:
                r.wxCat = WX_CLEAR_DAY;
                s = formatTemperature(24.0f);
                r.fullStr = s;
                r.shortStr = s;
                return;
            case DATA_FEELS_LIKE:
                s = formatTemperature(24.0f);
                r.fullStr = s;
                r.shortStr = s;
                return;
            case DATA_DISTANCE:
                var ds = getDevSettings();
                if (ds != null && ds.distanceUnits == System.UNIT_STATUTE) {
                    r.fullStr = "2.6mi";
                    r.shortStr = "2.6mi";
                } else {
                    r.fullStr = "4.2km";
                    r.shortStr = "4.2k";
                }
                return;
            case DATA_NOTIFICATIONS:
                r.fullStr = "2";
                r.shortStr = "2";
                return;
            case DATA_SUN_EVENT:
                r.isNextSunrise = false;
                s = formatClockHM(18, 15);
                r.fullStr = s;
                r.shortStr = s;
                r.progress = 0.65f;
                return;
            case DATA_RESPIRATION:
                r.fullStr = "14";
                r.shortStr = "14";
                return;
            case DATA_RECOVERY_TIME:
                r.fullStr = "12h";
                r.shortStr = "12h";
                return;
            case DATA_BATTERY_DAYS:
                r.fullStr = "7d";
                r.shortStr = "7d";
                return;
            case DATA_DUAL_TIME:
                s = formatClockHM(2, 8);
                r.fullStr = s;
                r.shortStr = s;
                return;
            case DATA_RESTING_HR:
                r.fullStr = "56";
                r.shortStr = "56";
                return;
            case DATA_VO2_MAX:
                r.fullStr = "48";
                r.shortStr = "48";
                return;
            default:
                r.fullStr = "";
                r.shortStr = "";
                r.valid = false;
                return;
        }
    }

    // -------------------------------------------------------------------------
    // Individual Sensor & Complication Helpers
    // -------------------------------------------------------------------------
    function toNumberOrNull(v as Object or Null) as Number or Null {
        if (v instanceof Number) {
            return v as Number;
        }
        if (v instanceof Float || v instanceof Double || v instanceof Long) {
            return (v as Numeric).toNumber();
        }
        return null;
    }

    function readBodyBattery() as Number or Null {
        try {
            if ((Toybox has :Complications) && (Complications has :COMPLICATION_TYPE_BODY_BATTERY)) {
                var c = Complications.getComplication(new Complications.Id(Complications.COMPLICATION_TYPE_BODY_BATTERY));
                if (c != null) {
                    var v = toNumberOrNull(c.value);
                    if (v != null) {
                        _lastBodyBattery = v;
                        _lastBodyBatterySec = getNowSec();
                        return v;
                    }
                }
            }
        } catch (ex) {
            DebugLog.logCatch("bb", ex);
        }
        var sawStale = false;
        try {
            if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
                var iter = SensorHistory.getBodyBatteryHistory({
                    :period => 12,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if ((sample has :when) && isStaleMoment(sample.when, MAX_AGE_BODY_BATTERY_SEC)) {
                            sawStale = true;
                            break;
                        }
                        if (sample.data != null) {
                            var val = (sample.data as Numeric).toNumber();
                            _lastBodyBattery = val;
                            _lastBodyBatterySec = ((sample has :when) && sample.when != null) ? sample.when.value() : getNowSec();
                            return val;
                        }
                        sample = iter.next();
                    }
                }
            }
        } catch (ex2) {
            DebugLog.logCatch("bb", ex2);
        }
        if (sawStale || isStaleSec(_lastBodyBatterySec, MAX_AGE_BODY_BATTERY_SEC)) {
            _lastBodyBattery = null;
            _lastBodyBatterySec = null;
            return null;
        }
        return _lastBodyBattery;
    }

    function readStress() as Number or Null {
        try {
            if ((Toybox has :Complications) && (Complications has :COMPLICATION_TYPE_STRESS)) {
                var c = Complications.getComplication(new Complications.Id(Complications.COMPLICATION_TYPE_STRESS));
                if (c != null) {
                    var v = toNumberOrNull(c.value);
                    if (v != null && v >= 0) {
                        _lastStress = v;
                        _lastStressSec = getNowSec();
                        return v;
                    }
                }
            }
        } catch (ex) {
            DebugLog.logCatch("str", ex);
        }
        var sawStale = false;
        try {
            if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
                var iter = SensorHistory.getStressHistory({
                    :period => 12,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if ((sample has :when) && isStaleMoment(sample.when, MAX_AGE_STRESS_SEC)) {
                            sawStale = true;
                            break;
                        }
                        if (sample.data != null) {
                            var val = (sample.data as Numeric).toNumber();
                            if (val >= 0) {
                                _lastStress = val;
                                _lastStressSec = ((sample has :when) && sample.when != null) ? sample.when.value() : getNowSec();
                                return val;
                            }
                        }
                        sample = iter.next();
                    }
                }
            }
        } catch (ex2) {
            DebugLog.logCatch("str", ex2);
        }
        if (sawStale || isStaleSec(_lastStressSec, MAX_AGE_STRESS_SEC)) {
            _lastStress = null;
            _lastStressSec = null;
            return null;
        }
        return _lastStress;
    }

    function readHeartRate() as Number or Null {
        try {
            var info = Activity.getActivityInfo();
            if (info != null && info.currentHeartRate != null) {
                var hr = info.currentHeartRate as Number;
                if (hr > 0) {
                    return hr;
                }
            }
        } catch (ex) {
            DebugLog.logCatch("hr", ex);
        }
        try {
            if (ActivityMonitor has :getHeartRateHistory) {
                var iter = ActivityMonitor.getHeartRateHistory(5, true);
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if ((sample has :when) && isStaleMoment(sample.when, MAX_AGE_HR_SEC)) {
                            break;
                        }
                        if (sample.heartRate != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                            var hrSample = sample.heartRate as Number;
                            if (hrSample > 0) {
                                return hrSample;
                            }
                        }
                        sample = iter.next();
                    }
                }
            }
        } catch (ex2) {
            DebugLog.logCatch("hr", ex2);
        }
        return null;
    }

    function readRecoveryHours() as Number or Null {
        try {
            if ((Toybox has :Complications) && (Complications has :COMPLICATION_TYPE_RECOVERY_TIME)) {
                var c = Complications.getComplication(new Complications.Id(Complications.COMPLICATION_TYPE_RECOVERY_TIME));
                if (c != null) {
                    // Connect IQ 4.2+ returns recovery time in minutes
                    var mins = toNumberOrNull(c.value);
                    if (mins != null) {
                        if (mins < 0) { mins = 0; }
                        var hrs = (mins + 30) / 60;
                        if (mins > 0 && hrs == 0) {
                            hrs = 1;
                        }
                        _lastRecoveryHrs = hrs;
                        return hrs;
                    }
                }
            }
        } catch (ex) {
            DebugLog.logCatch("rec", ex);
        }
        return _lastRecoveryHrs;
    }

    // Prefer watch-calculated averageRestingHeartRate; fall back to user-configured restingHeartRate
    function readRestingHr() as Number or Null {
        try {
            if (Toybox has :UserProfile) {
                var prof = UserProfile.getProfile();
                if (prof != null) {
                    if ((prof has :averageRestingHeartRate) && prof.averageRestingHeartRate != null) {
                        var avgRhr = prof.averageRestingHeartRate as Number;
                        if (avgRhr > 0) {
                            return avgRhr;
                        }
                    }
                    if ((prof has :restingHeartRate) && prof.restingHeartRate != null) {
                        var cfgRhr = prof.restingHeartRate as Number;
                        if (cfgRhr > 0) {
                            return cfgRhr;
                        }
                    }
                }
            }
        } catch (ex) {
            DebugLog.logCatch("rhr", ex);
        }
        return null;
    }

    function readVo2Max() as Number or Null {
        try {
            if (Toybox has :Complications) {
                if (Complications has :COMPLICATION_TYPE_VO2MAX_RUN) {
                    var cRun = Complications.getComplication(new Complications.Id(Complications.COMPLICATION_TYPE_VO2MAX_RUN));
                    if (cRun != null) {
                        var vr = toNumberOrNull(cRun.value);
                        if (vr != null && vr > 0) {
                            _lastVo2Max = vr;
                            return vr;
                        }
                    }
                }
                if (Complications has :COMPLICATION_TYPE_VO2MAX_BIKE) {
                    var cBike = Complications.getComplication(new Complications.Id(Complications.COMPLICATION_TYPE_VO2MAX_BIKE));
                    if (cBike != null) {
                        var vb = toNumberOrNull(cBike.value);
                        if (vb != null && vb > 0) {
                            _lastVo2Max = vb;
                            return vb;
                        }
                    }
                }
            }
        } catch (ex) {
            DebugLog.logCatch("vo2", ex);
        }
        try {
            if (Toybox has :UserProfile) {
                var prof = UserProfile.getProfile();
                if (prof != null) {
                    if ((prof has :vo2maxRunning) && prof.vo2maxRunning != null) {
                        var pr = prof.vo2maxRunning as Number;
                        if (pr > 0) {
                            _lastVo2Max = pr;
                            return pr;
                        }
                    }
                    if ((prof has :vo2maxCycling) && prof.vo2maxCycling != null) {
                        var pc = prof.vo2maxCycling as Number;
                        if (pc > 0) {
                            _lastVo2Max = pc;
                            return pc;
                        }
                    }
                }
            }
        } catch (ex2) {
            DebugLog.logCatch("vo2", ex2);
        }
        return _lastVo2Max;
    }

    // -------------------------------------------------------------------------
    // Formatting & Mapping Helpers
    // -------------------------------------------------------------------------
    function clamp01(v as Float) as Float {
        if (v < 0.0f) { return 0.0f; }
        if (v > 1.0f) { return 1.0f; }
        return v;
    }

    function formatTemperature(tempC as Float) as String {
        var val = tempC;
        var ds = getDevSettings();
        if (ds != null && ds.temperatureUnits == System.UNIT_STATUTE) {
            val = val * 9.0f / 5.0f + 32.0f;
        }
        return Math.round(val).toNumber().format("%d") + "°";
    }

    function formatClockHM(hour24 as Number, min as Number) as String {
        var ds = getDevSettings();
        var is24 = (ds == null) ? true : ds.is24Hour;
        var h = hour24;
        if (!is24) {
            h = hour24 % 12;
            if (h == 0) { h = 12; }
        }
        return h.format("%02d") + ":" + min.format("%02d");
    }

    function formatCompactCount(val as Number) as String {
        if (val >= 10000) {
            return (val / 1000).format("%d") + "k";
        }
        if (val >= 1000) {
            var tenths = val / 100;
            return (tenths / 10).format("%d") + "." + (tenths % 10).format("%d") + "k";
        }
        return val.format("%d");
    }

    function formatWithCommas(val as Number) as String {
        var neg = (val < 0);
        var absVal = neg ? -val : val;
        var s = absVal.format("%d");
        var len = s.length();
        if (len <= 3) {
            return neg ? ("-" + s) : s;
        }
        var result = "";
        var count = 0;
        for (var i = len - 1; i >= 0; i--) {
            if (count > 0 && (count % 3) == 0) {
                result = "," + result;
            }
            result = s.substring(i, i + 1) + result;
            count++;
        }
        return neg ? ("-" + result) : result;
    }

    function mapWeatherCategory(condition as Weather.Condition, night as Boolean) as Number {
        switch (condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_FAIR:
            case Weather.CONDITION_MOSTLY_CLEAR:
                return night ? WX_CLEAR_NIGHT : WX_CLEAR_DAY;

            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                return night ? WX_PCLOUDY_NIGHT : WX_PCLOUDY_DAY;

            case Weather.CONDITION_CLOUDY:
            case Weather.CONDITION_MOSTLY_CLOUDY:
                return WX_CLOUDY;

            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
                return WX_SHOWER;

            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_FREEZING_RAIN:
                return WX_RAIN;

            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
                return WX_TSTORM;

            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_HAIL:
            case Weather.CONDITION_ICE:
            case Weather.CONDITION_ICE_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
                return WX_SNOW;

            case Weather.CONDITION_FOG:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_HAZE:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_SMOKE:
            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SAND:
            case Weather.CONDITION_SANDSTORM:
            case Weather.CONDITION_VOLCANIC_ASH:
                return WX_FOG;

            case Weather.CONDITION_WINDY:
            case Weather.CONDITION_SQUALL:
            case Weather.CONDITION_TORNADO:
            case Weather.CONDITION_HURRICANE:
            case Weather.CONDITION_TROPICAL_STORM:
                return WX_WINDY;

            default:
                // Includes Weather.CONDITION_UNKNOWN
                return night ? WX_PCLOUDY_NIGHT : WX_PCLOUDY_DAY;
        }
    }

}
