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

    class FieldReading {
        var fullStr as String = "--";
        var shortStr as String = "--";
        var progress as Float = 0.0f;
        var wxCat as Number = WX_CLEAR_DAY;
        var isNextSunrise as Boolean = true;
        var valid as Boolean = false;

        function initialize() {
        }
    }

    // Hardware & subscription state
    var _floorsSupported as Boolean or Null = null;
    var _subMask as Number = 0;

    // Complication caches
    var _lastBodyBattery as Number or Null = null;
    var _lastStress as Number or Null = null;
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

    // Daily sunrise / sunset cache (with 60s retry throttle if location unavailable)
    var _sunCacheDayKey as Number = -1;
    var _sunLastTrySec as Number = -1;
    var _sunriseSec as Number or Null = null;
    var _sunsetSec as Number or Null = null;
    var _tomorrowSunriseSec as Number or Null = null;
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
        }
        var apiOk = false;
        try {
            var info = ActivityMonitor.getInfo();
            if (info != null && (info has :floorsClimbed)) {
                apiOk = true;
            }
        } catch (ex2) {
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
        if (!(Toybox has :Complications)) {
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
        _subMask = needed;
    }

    function unsubscribeAll() as Void {
        _subMask = 0;
        try {
            if ((Toybox has :Complications) && (Complications has :unsubscribeFromAllUpdates)) {
                Complications.unsubscribeFromAllUpdates();
            }
        } catch (ex) {
        }
    }

    function subscribeOne(sym as Symbol, cType as Complications.Type) as Void {
        try {
            if (Complications has sym) {
                Complications.subscribeToUpdates(new Complications.Id(cType));
            }
        } catch (ex) {
        }
    }

    function beginFrame(clockTime as System.ClockTime) as Void {
        _frameNowMoment = Time.now();
        _frameActInfo = null;
        _frameActLoaded = false;
        _frameWx = null;
        _frameWxLoaded = false;
        _frameDevSettings = System.getDeviceSettings();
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
                _frameActInfo = null;
            }
        }
        return _frameActInfo;
    }

    function getWeather() as Weather.CurrentConditions or Null {
        if (!_frameWxLoaded) {
            _frameWxLoaded = true;
            try {
                if (Toybox has :Weather) {
                    _frameWx = Weather.getCurrentConditions();
                }
            } catch (ex) {
                _frameWx = null;
            }
        }
        return _frameWx;
    }

    function updateSunCacheAndNight(clockTime as System.ClockTime) as Boolean {
        try {
            var nowMoment = (_frameNowMoment != null) ? (_frameNowMoment as Time.Moment) : Time.now();
            var nowSec = nowMoment.value();
            var nowInfo = Gregorian.info(nowMoment, Time.FORMAT_SHORT);
            var dayKey = (nowInfo.year as Number) * 10000 + (nowInfo.month as Number) * 100 + (nowInfo.day as Number);

            var needRefresh = (dayKey != _sunCacheDayKey) || (_sunriseSec == null) || (_sunsetSec == null);
            if (needRefresh && (_sunLastTrySec < 0 || (nowSec - _sunLastTrySec) >= 60 || dayKey != _sunCacheDayKey)) {
                _sunLastTrySec = nowSec;
                if ((Toybox has :Weather) && (Weather has :getSunrise) && (Weather has :getSunset)) {
                    var cond = getWeather();
                    if (cond != null && (cond has :observationLocationPosition)) {
                        var pos = cond.observationLocationPosition;
                        if (pos != null) {
                            var sr = Weather.getSunrise(pos, nowMoment);
                            var ss = Weather.getSunset(pos, nowMoment);
                            if (sr != null && ss != null) {
                                _sunriseSec = sr.value();
                                _sunsetSec  = ss.value();
                                _sunCacheDayKey = dayKey;
                                var tmrMoment = nowMoment.add(new Time.Duration(86400));
                                var tmrSr = Weather.getSunrise(pos, tmrMoment);
                                _tomorrowSunriseSec = (tmrSr != null) ? tmrSr.value() : (_sunriseSec as Number) + 86400;
                            }
                        }
                    }
                }
            }

            var srSec = _sunriseSec;
            var ssSec = _sunsetSec;
            if (dayKey == _sunCacheDayKey && srSec != null && ssSec != null) {
                return (nowSec < srSec) || (nowSec >= ssSec);
            }
        } catch (ex) {
        }
        return (clockTime.hour >= 18) || (clockTime.hour < 6);
    }

    // -------------------------------------------------------------------------
    // Main Unified Data Field Reader
    // -------------------------------------------------------------------------
    function readField(
        fieldId as Number,
        clockTime as System.ClockTime,
        calGoal as Number,
        dualOffset as Number
    ) as FieldReading {
        var r = new FieldReading();

        if (fieldId == DATA_BATTERY) {
            var pct = getStats().battery;
            if (pct < 0.0f) { pct = 0.0f; }
            if (pct > 100.0f) { pct = 100.0f; }
            var s = (pct + 0.5f).toNumber().format("%d") + "%";
            r.fullStr = s;
            r.shortStr = s;
            r.progress = pct / 100.0f;
            r.valid = true;
            return r;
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
            return r;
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
            return r;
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
            return r;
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
            return r;
        }

        if (fieldId == DATA_PRECIP_CHANCE) {
            var cond = getWeather();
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
            return r;
        }

        if (fieldId == DATA_HUMIDITY) {
            var cond = getWeather();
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
            return r;
        }

        if (fieldId == DATA_UV_INDEX) {
            var cond = getWeather();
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
            return r;
        }

        if (fieldId == DATA_MOVE_BAR) {
            var info = getActInfo();
            if (info != null && info.moveBarLevel != null) {
                var lvl = info.moveBarLevel as Number;
                if (lvl < 0) { lvl = 0; }
                if (lvl > 5) { lvl = 5; }
                var s = lvl.format("%d") + "/5";
                r.fullStr = s;
                r.shortStr = s;
                r.progress = lvl.toFloat() / 5.0f;
                r.valid = true;
            } else {
                r.fullStr = "0/5";
                r.shortStr = "0/5";
            }
            return r;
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
            return r;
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
            return r;
        }

        if (fieldId == DATA_HEART_RATE) {
            var hr = readHeartRate();
            if (hr != null) {
                var s = hr.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return r;
        }

        if (fieldId == DATA_WEATHER) {
            var cond = getWeather();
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
            return r;
        }

        if (fieldId == DATA_FEELS_LIKE) {
            var cond = getWeather();
            r.fullStr = "--°";
            r.shortStr = "--°";
            if (cond != null && (cond has :feelsLikeTemperature) && cond.feelsLikeTemperature != null) {
                var tStr = formatTemperature((cond.feelsLikeTemperature as Numeric).toFloat());
                r.fullStr = tStr;
                r.shortStr = tStr;
                r.valid = true;
            }
            return r;
        }

        if (fieldId == DATA_DISTANCE) {
            var info = getActInfo();
            if (info != null && info.distance != null) {
                var cm = (info.distance as Number).toFloat();
                var ds = getDevSettings();
                var isStatute = (ds != null && ds.distanceUnits == System.UNIT_STATUTE);
                var val = isStatute ? (cm / 160934.4f) : (cm / 100000.0f);
                var unit = isStatute ? "m" : "k";
                var numStr = (val >= 100.0f) ? val.format("%.0f") : val.format("%.1f");
                r.fullStr = numStr + (isStatute ? "mi" : "km");
                r.shortStr = numStr + unit;
                r.valid = true;
            }
            return r;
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
            return r;
        }

        if (fieldId == DATA_SUN_EVENT) {
            var nowMoment = (_frameNowMoment != null) ? (_frameNowMoment as Time.Moment) : Time.now();
            var nowSec = nowMoment.value();
            var srSec = _sunriseSec;
            var ssSec = _sunsetSec;
            var tmrSrSec = _tomorrowSunriseSec;
            var targetSec = null;
            if (srSec != null && ssSec != null) {
                if (nowSec < srSec) {
                    targetSec = srSec;
                    r.isNextSunrise = true;
                } else if (nowSec < ssSec) {
                    targetSec = ssSec;
                    r.isNextSunrise = false;
                } else {
                    targetSec = (tmrSrSec != null) ? tmrSrSec : (srSec + 86400);
                    r.isNextSunrise = true;
                }
            }
            if (targetSec != null) {
                var evInfo = Gregorian.info(new Time.Moment(targetSec), Time.FORMAT_SHORT);
                var s = formatClockHM(evInfo.hour as Number, evInfo.min as Number);
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            } else {
                r.fullStr = "--:--";
                r.shortStr = "--:--";
                r.isNextSunrise = _isNight;
            }
            return r;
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
            return r;
        }

        if (fieldId == DATA_RECOVERY_TIME) {
            var hrs = readRecoveryHours();
            if (hrs != null) {
                var s = hrs.format("%d") + "h";
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return r;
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
            return r;
        }

        if (fieldId == DATA_DUAL_TIME) {
            var nowMoment = (_frameNowMoment != null) ? (_frameNowMoment as Time.Moment) : Time.now();
            var off = dualOffset;
            if (off < -12) { off = -12; }
            if (off > 14) { off = 14; }
            var dualMoment = nowMoment.add(new Time.Duration(off * 3600));
            var uInfo = Gregorian.utcInfo(dualMoment, Time.FORMAT_SHORT);
            var s = formatClockHM(uInfo.hour as Number, uInfo.min as Number);
            r.fullStr = s;
            r.shortStr = s;
            r.valid = true;
            return r;
        }

        if (fieldId == DATA_RESTING_HR) {
            var rhr = readRestingHr();
            if (rhr != null) {
                var s = rhr.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return r;
        }

        if (fieldId == DATA_VO2_MAX) {
            var vo2 = readVo2Max();
            if (vo2 != null) {
                var s = vo2.format("%d");
                r.fullStr = s;
                r.shortStr = s;
                r.valid = true;
            }
            return r;
        }

        // DATA_NONE or unknown
        r.fullStr = "";
        r.shortStr = "";
        return r;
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
                        return v;
                    }
                }
            }
        } catch (ex) {
        }
        try {
            if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
                var iter = SensorHistory.getBodyBatteryHistory({
                    :period => 12,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if (sample.data != null) {
                            var val = (sample.data as Numeric).toNumber();
                            _lastBodyBattery = val;
                            return val;
                        }
                        sample = iter.next();
                    }
                }
            }
        } catch (ex2) {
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
                        return v;
                    }
                }
            }
        } catch (ex) {
        }
        try {
            if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
                var iter = SensorHistory.getStressHistory({
                    :period => 12,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if (sample.data != null) {
                            var val = (sample.data as Numeric).toNumber();
                            if (val >= 0) {
                                _lastStress = val;
                                return val;
                            }
                        }
                        sample = iter.next();
                    }
                }
            }
        } catch (ex2) {
        }
        return _lastStress;
    }

    function readHeartRate() as Number or Null {
        try {
            var info = Activity.getActivityInfo();
            if (info != null && info.currentHeartRate != null) {
                return info.currentHeartRate;
            }
        } catch (ex) {
        }
        try {
            if (ActivityMonitor has :getHeartRateHistory) {
                var iter = ActivityMonitor.getHeartRateHistory(5, true);
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if (sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                            return sample.heartRate;
                        }
                        sample = iter.next();
                    }
                }
            }
        } catch (ex2) {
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
        }
        return _lastRecoveryHrs;
    }

    function readRestingHr() as Number or Null {
        try {
            if (Toybox has :UserProfile) {
                var prof = UserProfile.getProfile();
                if (prof != null) {
                    if ((prof has :restingHeartRate) && prof.restingHeartRate != null) {
                        return prof.restingHeartRate as Number;
                    }
                    if ((prof has :averageRestingHeartRate) && prof.averageRestingHeartRate != null) {
                        return prof.averageRestingHeartRate as Number;
                    }
                }
            }
        } catch (ex) {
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
            var k = val.toFloat() / 1000.0f;
            return k.format("%.0f") + "k";
        }
        if (val >= 1000) {
            var k1 = val.toFloat() / 1000.0f;
            return k1.format("%.1f") + "k";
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
        if (condition == Weather.CONDITION_CLEAR ||
            condition == Weather.CONDITION_FAIR ||
            condition == Weather.CONDITION_MOSTLY_CLEAR) {
            return night ? WX_CLEAR_NIGHT : WX_CLEAR_DAY;
        }
        if (condition == Weather.CONDITION_PARTLY_CLOUDY ||
            condition == Weather.CONDITION_PARTLY_CLEAR) {
            return night ? WX_PCLOUDY_NIGHT : WX_PCLOUDY_DAY;
        }
        if (condition == Weather.CONDITION_CLOUDY ||
            condition == Weather.CONDITION_MOSTLY_CLOUDY) {
            return WX_CLOUDY;
        }
        if (condition == Weather.CONDITION_LIGHT_RAIN ||
            condition == Weather.CONDITION_DRIZZLE ||
            condition == Weather.CONDITION_SHOWERS ||
            condition == Weather.CONDITION_SCATTERED_SHOWERS ||
            condition == Weather.CONDITION_CHANCE_OF_SHOWERS) {
            return WX_SHOWER;
        }
        if (condition == Weather.CONDITION_RAIN ||
            condition == Weather.CONDITION_HEAVY_RAIN ||
            condition == Weather.CONDITION_FREEZING_RAIN) {
            return WX_RAIN;
        }
        if (condition == Weather.CONDITION_THUNDERSTORMS ||
            condition == Weather.CONDITION_SCATTERED_THUNDERSTORMS ||
            condition == Weather.CONDITION_CHANCE_OF_THUNDERSTORMS) {
            return WX_TSTORM;
        }
        if (condition == Weather.CONDITION_SNOW ||
            condition == Weather.CONDITION_LIGHT_SNOW ||
            condition == Weather.CONDITION_HEAVY_SNOW ||
            condition == Weather.CONDITION_CHANCE_OF_SNOW ||
            condition == Weather.CONDITION_RAIN_SNOW ||
            condition == Weather.CONDITION_CHANCE_OF_RAIN_SNOW ||
            condition == Weather.CONDITION_SLEET ||
            condition == Weather.CONDITION_HAIL ||
            condition == Weather.CONDITION_WINTRY_MIX) {
            return WX_SNOW;
        }
        if (condition == Weather.CONDITION_FOG ||
            condition == Weather.CONDITION_MIST ||
            condition == Weather.CONDITION_HAZE ||
            condition == Weather.CONDITION_SMOKE ||
            condition == Weather.CONDITION_DUST ||
            condition == Weather.CONDITION_SAND) {
            return WX_FOG;
        }
        if (condition == Weather.CONDITION_WINDY ||
            condition == Weather.CONDITION_SQUALL ||
            condition == Weather.CONDITION_TORNADO ||
            condition == Weather.CONDITION_HURRICANE ||
            condition == Weather.CONDITION_TROPICAL_STORM) {
            return WX_WINDY;
        }
        return night ? WX_PCLOUDY_NIGHT : WX_PCLOUDY_DAY;
    }

}
