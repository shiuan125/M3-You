import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Lang;
import Toybox.WatchUi;

class MaterialUi3App extends Application.AppBase {
    private var _view as MaterialUi3View or Null = null;
    private var _isEditorPreview as Boolean = false;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null && state.hasKey(:launchedFromWatchFaceSettingsEditor) && state.get(:launchedFromWatchFaceSettingsEditor) == true) {
            _isEditorPreview = true;
        }
        // Auto-migrate legacy whole-hour DualTimeOffset (-12..+14) to minutes (-720..+840)
        SettingsMenu.readDualTimeOffsetMinutes();
    }

    function onStop(state as Dictionary?) as Void {
        DataFields.unsubscribeAll();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var v = new MaterialUi3View(_isEditorPreview);
        _view = v;
        if (_isEditorPreview) {
            return [v, new MaterialEditDelegate(v)];
        }
        return [v];
    }

    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var menu = SettingsMenu.buildRootMenu();
        return [menu, new SettingsRootDelegate(_view)];
    }

    function onWatchFaceConfigEdited(options as { :configId as WatchFaceConfig.Id, :committed as Boolean }) as Void {
        if (_view == null) {
            return;
        }
        var cfgId = options[:configId];
        if (cfgId != null && (Application has :WatchFaceConfig) && (Application.WatchFaceConfig has :getSettings)) {
            var settings = Application.WatchFaceConfig.getSettings(cfgId);
            if (settings != null) {
                _view.applyConfig(settings);
            }
        }
        WatchUi.requestUpdate();
    }

    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.onAppSettingsChanged();
        }
        WatchUi.requestUpdate();
    }
}

class MaterialEditDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as MaterialUi3View;

    function initialize(view as MaterialUi3View) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onWatchFaceConfigEdited(options as { :configId as WatchFaceConfig.Id, :type as WatchUi.WatchFaceConfigType or Null, :committed as Boolean }) as Void {
        var id = options[:configId] as WatchFaceConfig.Id?;
        if (id != null && (Application has :WatchFaceConfig) && (Application.WatchFaceConfig has :getSettings)) {
            var s = Application.WatchFaceConfig.getSettings(id);
            if (s != null) {
                _view.applyConfig(s);
                WatchUi.requestUpdate();
            }
        }
    }
}

function getApp() as MaterialUi3App {
    return Application.getApp() as MaterialUi3App;
}
