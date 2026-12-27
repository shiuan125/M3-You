import Toybox.Lang;
import Toybox.System;

module DebugLog {
    (:debug)
    const THROTTLE_MS as Number = 60000;

    (:debug)
    var _lastLogMs as Dictionary<String, Number> or Null = null;

    (:debug)
    function logCatch(tag as String, ex as Object or Null) as Void {
        var now = System.getTimer();
        var map = _lastLogMs;
        if (map == null) {
            map = {} as Dictionary<String, Number>;
            _lastLogMs = map;
        } else {
            var prev = map.get(tag);
            if (prev != null && now >= prev && (now - prev) < THROTTLE_MS) {
                return;
            }
        }
        map.put(tag, now);

        var msg = "err";
        if (ex instanceof Lang.Exception) {
            var em = (ex as Lang.Exception).getErrorMessage();
            if (em != null && em.length() > 0) {
                msg = em;
            }
        }
        System.println("[M3:" + tag + "] " + msg);
    }

    (:release)
    function logCatch(tag as String, ex as Object or Null) as Void {
    }
}
