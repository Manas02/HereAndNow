using Toybox.WatchUi;
using Toybox.Lang;

// Lists the seven days with a summary of each day's windows. Selecting a
// day opens its list of time ranges.
class ScheduleDaysView extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => "Schedule"});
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
        for (var d = 0; d < 7; d++) {
            Menu2.addItem(new WatchUi.MenuItem(
                GlobalStore.DAY_NAMES[d], summarize(d), d, {}));
        }
    }

    function summarize(dayIndex) {
        var ranges = GlobalStore.getRanges(dayIndex);
        if (ranges.size() == 0) { return "off"; }
        var s = "";
        for (var i = 0; i < ranges.size(); i++) {
            if (i > 0) { s += ", "; }
            s += Utils.formatHM(ranges[i][0]) + "-" + Utils.formatHM(ranges[i][1]);
        }
        return s;
    }
}

class ScheduleDaysDelegate extends WatchUi.Menu2InputDelegate {

    var _view;

    function initialize(view) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item) {
        var dayIndex = item.getId();
        var view = new DayRangesView(dayIndex);
        WatchUi.pushView(view, new DayRangesDelegate(view), WatchUi.SLIDE_LEFT);
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
