import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;

module SettingsMenu {

    const CAL_GOAL_PRESETS as Array<Number> = [1200, 1500, 1800, 2000, 2200, 2500, 3000, 3500, 4000, 5000];

    // Standard global UTC offsets in total minutes (-12:00 .. +14:00, including :30 and :45 zones)
    const DUAL_TIME_OFFSETS as Array<Number> = [
        -720, -660, -600, -570, -540, -480, -420, -360, -300, -240, -210, -180, -120, -60,
        0,
        60, 120, 180, 210, 240, 270, 300, 330, 345, 360, 390, 420, 480, 525,
        540, 570, 600, 630, 660, 720, 765, 780, 825, 840
    ];

    function loadStr(resId as ResourceId) as String {
        return WatchUi.loadResource(resId) as String;
    }

    function getThemeLabel(idx as Number) as String {
        if (idx == 0) { return loadStr(Rez.Strings.Theme0); }
        if (idx == 1) { return loadStr(Rez.Strings.Theme1); }
        if (idx == 2) { return loadStr(Rez.Strings.Theme2); }
        if (idx == 3) { return loadStr(Rez.Strings.Theme3); }
        if (idx == 4) { return loadStr(Rez.Strings.Theme4); }
        if (idx == 5) { return loadStr(Rez.Strings.Theme5); }
        if (idx == 6) { return loadStr(Rez.Strings.Theme6); }
        if (idx == 7) { return loadStr(Rez.Strings.Theme7); }
        if (idx == 8) { return loadStr(Rez.Strings.Theme8); }
        if (idx == 9) { return loadStr(Rez.Strings.Theme9); }
        if (idx == 10) { return loadStr(Rez.Strings.Theme10); }
        if (idx == 11) { return loadStr(Rez.Strings.Theme11); }
        if (idx == 12) { return loadStr(Rez.Strings.Theme12); }
        if (idx == 13) { return loadStr(Rez.Strings.ThemeVioletGold); }
        if (idx == 14) { return loadStr(Rez.Strings.ThemeMochaCocoa); }
        return loadStr(Rez.Strings.Theme0);
    }

    function getFieldLabel(fid as Number) as String {
        if (fid == DataFields.DATA_BATTERY)       { return loadStr(Rez.Strings.DataBattery); }
        if (fid == DataFields.DATA_STEPS)         { return loadStr(Rez.Strings.DataSteps); }
        if (fid == DataFields.DATA_BODY_BATTERY)  { return loadStr(Rez.Strings.DataBodyBattery); }
        if (fid == DataFields.DATA_STRESS)        { return loadStr(Rez.Strings.DataStress); }
        if (fid == DataFields.DATA_INTENSITY_MIN) { return loadStr(Rez.Strings.DataIntensityMin); }
        if (fid == DataFields.DATA_PRECIP_CHANCE) { return loadStr(Rez.Strings.DataPrecipChance); }
        if (fid == DataFields.DATA_HUMIDITY)      { return loadStr(Rez.Strings.DataHumidity); }
        if (fid == DataFields.DATA_UV_INDEX)      { return loadStr(Rez.Strings.DataUvIndex); }
        if (fid == DataFields.DATA_MOVE_BAR)      { return loadStr(Rez.Strings.DataMoveBar); }
        if (fid == DataFields.DATA_CALORIES)      { return loadStr(Rez.Strings.DataCalories); }
        if (fid == DataFields.DATA_FLOORS)        { return loadStr(Rez.Strings.DataFloors); }
        if (fid == DataFields.DATA_HEART_RATE)    { return loadStr(Rez.Strings.DataHeartRate); }
        if (fid == DataFields.DATA_WEATHER)       { return loadStr(Rez.Strings.DataWeather); }
        if (fid == DataFields.DATA_FEELS_LIKE)    { return loadStr(Rez.Strings.DataFeelsLike); }
        if (fid == DataFields.DATA_DISTANCE)      { return loadStr(Rez.Strings.DataDistance); }
        if (fid == DataFields.DATA_NOTIFICATIONS) { return loadStr(Rez.Strings.DataNotifications); }
        if (fid == DataFields.DATA_SUN_EVENT)     { return loadStr(Rez.Strings.DataSunEvent); }
        if (fid == DataFields.DATA_RESPIRATION)   { return loadStr(Rez.Strings.DataRespiration); }
        if (fid == DataFields.DATA_RECOVERY_TIME) { return loadStr(Rez.Strings.DataRecoveryTime); }
        if (fid == DataFields.DATA_BATTERY_DAYS)  { return loadStr(Rez.Strings.DataBatteryDays); }
        if (fid == DataFields.DATA_DUAL_TIME)     { return loadStr(Rez.Strings.DataDualTime); }
        if (fid == DataFields.DATA_RESTING_HR)    { return loadStr(Rez.Strings.DataRestingHr); }
        if (fid == DataFields.DATA_VO2_MAX)       { return loadStr(Rez.Strings.DataVo2Max); }
        if (fid == DataFields.DATA_NONE)          { return loadStr(Rez.Strings.DataNone); }
        return loadStr(Rez.Strings.DataNone);
    }

    function formatUtcOffset(offsetMin as Number) as String {
        var mins = DataFields.normalizeDualTimeOffsetMinutes(offsetMin);
        var sign = "+";
        var absMin = mins;
        if (mins < 0) {
            sign = "-";
            absMin = -mins;
        }
        var hrs = absMin / 60;
        var rem = absMin % 60;
        return "UTC" + sign + hrs.format("%d") + ":" + rem.format("%02d");
    }

    function readDualTimeOffsetMinutes() as Number {
        var raw = readNumProp("DualTimeOffset", 0);
        var normalized = DataFields.normalizeDualTimeOffsetMinutes(raw);
        if (normalized != raw) {
            writeProp("DualTimeOffset", normalized);
        }
        return normalized;
    }

    function readNumProp(key as String, fallback as Number) as Number {
        try {
            if (Application has :Properties) {
                var v = Properties.getValue(key);
                if (v instanceof Number) {
                    return v as Number;
                } else if (v instanceof Float || v instanceof Double || v instanceof Long) {
                    return (v as Numeric).toNumber();
                }
            }
        } catch (ex) {
            DebugLog.logCatch("prop", ex);
        }
        return fallback;
    }

    function readBoolProp(key as String, fallback as Boolean) as Boolean {
        try {
            if (Application has :Properties) {
                var v = Properties.getValue(key);
                if (v instanceof Boolean) {
                    return v as Boolean;
                } else if (v instanceof Number) {
                    return (v as Number) != 0;
                }
            }
        } catch (ex) {
            DebugLog.logCatch("prop", ex);
        }
        return fallback;
    }

    function writeProp(key as String, val as Application.Properties.ValueType) as Void {
        try {
            if (Application has :Properties) {
                Properties.setValue(key, val);
            }
        } catch (ex) {
            DebugLog.logCatch("prop", ex);
        }
    }

    function buildRootMenu() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => Rez.Strings.MenuTitle });

        var themeIdx = readNumProp("ThemePreset", 0);
        var topArc   = DataFields.sanitizeProgressField(readNumProp("SlotTopArc", DataFields.DATA_BATTERY), DataFields.DATA_BATTERY);
        var botWave  = DataFields.sanitizeProgressField(readNumProp("SlotBottomWave", DataFields.DATA_STEPS), DataFields.DATA_STEPS);
        var chipTop  = DataFields.sanitizeChipField(readNumProp("SlotChipTop", DataFields.DATA_BODY_BATTERY), DataFields.DATA_BODY_BATTERY);
        var chipMid  = DataFields.sanitizeChipField(readNumProp("SlotChipMid", DataFields.DATA_HEART_RATE), DataFields.DATA_HEART_RATE);
        var chipBot  = DataFields.sanitizeChipField(readNumProp("SlotChipBot", DataFields.DATA_WEATHER), DataFields.DATA_WEATHER);
        var eggsOn   = readBoolProp("HolidayEggs", true);
        var calGoal  = readNumProp("CalorieGoal", 2000);
        var dualOff  = readDualTimeOffsetMinutes();

        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingThemePreset, getThemeLabel(themeIdx), :theme, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingSlotTopArc, getFieldLabel(topArc), :slotTopArc, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingSlotBottomWave, getFieldLabel(botWave), :slotBottomWave, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingSlotChipTop, getFieldLabel(chipTop), :slotChipTop, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingSlotChipMid, getFieldLabel(chipMid), :slotChipMid, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingSlotChipBot, getFieldLabel(chipBot), :slotChipBot, null));
        menu.addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SettingHolidayEggs, { :enabled => Rez.Strings.On, :disabled => Rez.Strings.Off }, :holidayEggs, eggsOn, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingCalorieGoal, calGoal.format("%d") + " kcal", :calGoal, null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SettingDualTimeOffset, formatUtcOffset(dualOff), :dualOffset, null));

        return menu;
    }

    function buildChoiceMenu(
        titleRes as ResourceId,
        kind as Symbol,
        currentVal as Number
    ) as WatchUi.Menu2 {
        var sub = new WatchUi.Menu2({ :title => titleRes });
        var hasFloors = DataFields.supportsFloors();
        var focusIdx = 0;
        var itemIdx = 0;
        var activeMark = loadStr(Rez.Strings.On);

        if (kind == :theme) {
            for (var t = 0; t < 15; t++) {
                var mark = (t == currentVal) ? activeMark : null;
                sub.addItem(new WatchUi.MenuItem(getThemeLabel(t), mark, t, null));
                if (t == currentVal) { focusIdx = itemIdx; }
                itemIdx++;
            }
        } else if (kind == :progress) {
            for (var p = 0; p <= DataFields.MAX_PROGRESS_ID; p++) {
                if (p == DataFields.DATA_FLOORS && !hasFloors) {
                    continue;
                }
                var markP = (p == currentVal) ? activeMark : null;
                sub.addItem(new WatchUi.MenuItem(getFieldLabel(p), markP, p, null));
                if (p == currentVal) { focusIdx = itemIdx; }
                itemIdx++;
            }
        } else if (kind == :chip) {
            for (var c = 0; c <= DataFields.MAX_FIELD_ID; c++) {
                if (c == DataFields.DATA_FLOORS && !hasFloors) {
                    continue;
                }
                var markC = (c == currentVal) ? activeMark : null;
                sub.addItem(new WatchUi.MenuItem(getFieldLabel(c), markC, c, null));
                if (c == currentVal) { focusIdx = itemIdx; }
                itemIdx++;
            }
        } else if (kind == :calGoal) {
            var n = CAL_GOAL_PRESETS.size();
            for (var i = 0; i < n; i++) {
                var g = CAL_GOAL_PRESETS[i];
                var markG = (g == currentVal) ? activeMark : null;
                sub.addItem(new WatchUi.MenuItem(g.format("%d") + " kcal", markG, g, null));
                if (g == currentVal) { focusIdx = itemIdx; }
                itemIdx++;
            }
        } else if (kind == :dualOffset) {
            var nTz = DUAL_TIME_OFFSETS.size();
            var curNorm = DataFields.normalizeDualTimeOffsetMinutes(currentVal);
            for (var j = 0; j < nTz; j++) {
                var offMin = DUAL_TIME_OFFSETS[j];
                var markO = (offMin == curNorm) ? activeMark : null;
                sub.addItem(new WatchUi.MenuItem(formatUtcOffset(offMin), markO, offMin, null));
                if (offMin == curNorm) { focusIdx = itemIdx; }
                itemIdx++;
            }
        }

        if (focusIdx > 0) {
            sub.setFocus(focusIdx);
        }
        return sub;
    }

}

class SettingsRootDelegate extends WatchUi.Menu2InputDelegate {
    private var _view as MaterialUi3View or Null;

    function initialize(view as MaterialUi3View or Null) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :holidayEggs && (item instanceof WatchUi.ToggleMenuItem)) {
            var enabled = (item as WatchUi.ToggleMenuItem).isEnabled();
            SettingsMenu.writeProp("HolidayEggs", enabled);
            if (_view != null) {
                _view.onAppSettingsChanged();
            }
            return;
        }

        if (id == :theme) {
            pushChoice(Rez.Strings.SettingThemePreset, "ThemePreset", :theme, SettingsMenu.readNumProp("ThemePreset", 0), item);
        } else if (id == :slotTopArc) {
            pushChoice(Rez.Strings.SettingSlotTopArc, "SlotTopArc", :progress, SettingsMenu.readNumProp("SlotTopArc", DataFields.DATA_BATTERY), item);
        } else if (id == :slotBottomWave) {
            pushChoice(Rez.Strings.SettingSlotBottomWave, "SlotBottomWave", :progress, SettingsMenu.readNumProp("SlotBottomWave", DataFields.DATA_STEPS), item);
        } else if (id == :slotChipTop) {
            pushChoice(Rez.Strings.SettingSlotChipTop, "SlotChipTop", :chip, SettingsMenu.readNumProp("SlotChipTop", DataFields.DATA_BODY_BATTERY), item);
        } else if (id == :slotChipMid) {
            pushChoice(Rez.Strings.SettingSlotChipMid, "SlotChipMid", :chip, SettingsMenu.readNumProp("SlotChipMid", DataFields.DATA_HEART_RATE), item);
        } else if (id == :slotChipBot) {
            pushChoice(Rez.Strings.SettingSlotChipBot, "SlotChipBot", :chip, SettingsMenu.readNumProp("SlotChipBot", DataFields.DATA_WEATHER), item);
        } else if (id == :calGoal) {
            pushChoice(Rez.Strings.SettingCalorieGoal, "CalorieGoal", :calGoal, SettingsMenu.readNumProp("CalorieGoal", 2000), item);
        } else if (id == :dualOffset) {
            pushChoice(Rez.Strings.SettingDualTimeOffset, "DualTimeOffset", :dualOffset, SettingsMenu.readDualTimeOffsetMinutes(), item);
        }
    }

    private function pushChoice(
        titleRes as ResourceId,
        propKey as String,
        kind as Symbol,
        curVal as Number,
        parentItem as WatchUi.MenuItem
    ) as Void {
        var sub = SettingsMenu.buildChoiceMenu(titleRes, kind, curVal);
        WatchUi.pushView(sub, new SettingsChoiceDelegate(_view, propKey, kind, parentItem), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class SettingsChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var _view as MaterialUi3View or Null;
    private var _propKey as String;
    private var _kind as Symbol;
    private var _parentItem as WatchUi.MenuItem;

    function initialize(
        view as MaterialUi3View or Null,
        propKey as String,
        kind as Symbol,
        parentItem as WatchUi.MenuItem
    ) {
        Menu2InputDelegate.initialize();
        _view = view;
        _propKey = propKey;
        _kind = kind;
        _parentItem = parentItem;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id instanceof Number) {
            var val = id as Number;
            SettingsMenu.writeProp(_propKey, val);

            if (_kind == :theme) {
                _parentItem.setSubLabel(SettingsMenu.getThemeLabel(val));
            } else if (_kind == :progress || _kind == :chip) {
                _parentItem.setSubLabel(SettingsMenu.getFieldLabel(val));
            } else if (_kind == :calGoal) {
                _parentItem.setSubLabel(val.format("%d") + " kcal");
            } else if (_kind == :dualOffset) {
                _parentItem.setSubLabel(SettingsMenu.formatUtcOffset(val));
            }

            if (_view != null) {
                _view.onAppSettingsChanged();
            }
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
