using Toybox.WatchUi;
using Toybox.Lang;

// The time windows for one day. Each existing window is an item you can
// select to delete; a final "+ Add window" item starts the add flow.
class DayRangesView extends WatchUi.Menu2 {

    var _dayIndex;

    function initialize(dayIndex) {
        _dayIndex = dayIndex;
        Menu2.initialize({:title => GlobalStore.DAY_NAMES[dayIndex]});
        rebuild();
    }

    function onShow() {
        rebuild();
        Menu2.onShow();
    }

    function getDayIndex() { return _dayIndex; }

    function rebuild() {
        while (Menu2.getItem(0) != null) {
            Menu2.deleteItem(0);
        }
        var ranges = GlobalStore.getRanges(_dayIndex);
        for (var i = 0; i < ranges.size(); i++) {
            var label = Utils.formatHM(ranges[i][0]) + " - " + Utils.formatHM(ranges[i][1]);
            Menu2.addItem(new WatchUi.MenuItem(label, "select to remove", i, {}));
        }
        Menu2.addItem(new WatchUi.MenuItem("+ Add window", null, :add, {}));
        if (ranges.size() > 0) {
            Menu2.addItem(new WatchUi.MenuItem("Copy to other days...", null, :copy, {}));
        }
    }
}

class DayRangesDelegate extends WatchUi.Menu2InputDelegate {

    var _view;

    function initialize(view) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item) {
        var id = item.getId();
        if (id == :add) {
            var picker = new TimeOfDayPickerView("Start", 9 * 3600);
            WatchUi.pushView(picker, new StartTimeDelegate(_view.getDayIndex()), WatchUi.SLIDE_LEFT);
        } else if (id == :copy) {
            var copyView = new CopyDayView(_view.getDayIndex());
            WatchUi.pushView(copyView, new CopyDayDelegate(copyView, _view), WatchUi.SLIDE_LEFT);
        } else {
            // id is the range index -> confirm delete.
            var conf = new WatchUi.Confirmation("Remove this window?");
            WatchUi.pushView(conf, new DeleteRangeConfirmDelegate(_view, id), WatchUi.SLIDE_LEFT);
        }
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class DeleteRangeConfirmDelegate extends WatchUi.ConfirmationDelegate {

    var _view;
    var _rangeIndex;

    function initialize(view, rangeIndex) {
        ConfirmationDelegate.initialize();
        _view = view;
        _rangeIndex = rangeIndex;
    }

    function onResponse(response) {
        if (response == WatchUi.CONFIRM_YES) {
            GlobalStore.deleteRange(_view.getDayIndex(), _rangeIndex);
            _view.rebuild();
            GlobalStore.refreshBackground();
        }
        return true; // confirmation pops itself
    }
}
