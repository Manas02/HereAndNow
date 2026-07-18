using Toybox.WatchUi;
using Toybox.Lang;

// Settings. Rebuilt on each show so values stay current.
class SettingsMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => "Settings"});
        rebuild();
    }

    function onShow() {
        rebuild();
        Menu2.onShow();
    }

    function rebuild() {
        while (Menu2.getItem(0) != null) {
            Menu2.deleteItem(0);
        }

        Menu2.addItem(new WatchUi.MenuItem(
            "Interval", Utils.formatHMS(GlobalStore.getIntervalSeconds()), :interval, {}));

        Menu2.addItem(new WatchUi.MenuItem(
            "Breath pattern", BreathPatterns.name(GlobalStore.getPatternIndex()), :pattern, {}));

        Menu2.addItem(new WatchUi.ToggleMenuItem(
            "Auto schedule", "Buzz on schedule", :auto, GlobalStore.isAutoEnabled(), {}));

        Menu2.addItem(new WatchUi.MenuItem(
            "Edit schedule", null, :schedule, {}));

        Menu2.addItem(new WatchUi.ToggleMenuItem(
            "Silent in workouts", null, :skipWorkout, GlobalStore.isSkipWorkoutEnabled(), {}));

        Menu2.addItem(new WatchUi.ToggleMenuItem(
            "Log to Connect", "As \"Being Present\"", :log, GlobalStore.isLoggingEnabled(), {}));
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    var _menu;

    function initialize(menu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item) {
        var id = item.getId();

        if (id == :interval) {
            var picker = new DurationPickerView("Every", GlobalStore.getIntervalSeconds());
            WatchUi.pushView(picker, new IntervalPickerDelegate(), WatchUi.SLIDE_LEFT);

        } else if (id == :pattern) {
            var menu = new BreathPatternMenu();
            WatchUi.pushView(menu, new BreathPatternDelegate(), WatchUi.SLIDE_LEFT);

        } else if (id == :auto) {
            GlobalStore.setAutoEnabled((item as WatchUi.ToggleMenuItem).isEnabled());
            GlobalStore.refreshBackground();

        } else if (id == :schedule) {
            var view = new ScheduleDaysView();
            WatchUi.pushView(view, new ScheduleDaysDelegate(view), WatchUi.SLIDE_LEFT);

        } else if (id == :skipWorkout) {
            GlobalStore.setSkipWorkout((item as WatchUi.ToggleMenuItem).isEnabled());

        } else if (id == :log) {
            GlobalStore.setLogging((item as WatchUi.ToggleMenuItem).isEnabled());
        }
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// ---- breath pattern chooser ----

class BreathPatternMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => "Breath pattern"});
        var current = GlobalStore.getPatternIndex();
        for (var i = 0; i < BreathPatterns.count(); i++) {
            var mark = (i == current) ? "selected" : null;
            Menu2.addItem(new WatchUi.MenuItem(BreathPatterns.name(i), mark, i, {}));
        }
    }
}

class BreathPatternDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }
    function onSelect(item) {
        GlobalStore.setPatternIndex(item.getId());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
