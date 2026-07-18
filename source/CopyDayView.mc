using Toybox.WatchUi;
using Toybox.Lang;

// "Copy to other days": a checklist of the other six days, plus an
// Apply item. Any day you check gets this day's windows copied onto
// it, replacing whatever that day already had - simplest possible
// mental model ("make Tuesday look like Monday"), and it reuses the
// same checkbox pattern already used in Settings, so it doesn't
// introduce a new interaction the user has to learn.
class CopyDayView extends WatchUi.Menu2 {

    var _sourceDayIndex;

    function initialize(sourceDayIndex) {
        _sourceDayIndex = sourceDayIndex;
        Menu2.initialize({:title => "Copy " + GlobalStore.DAY_NAMES[sourceDayIndex] + " to..."});
        for (var d = 0; d < 7; d++) {
            if (d == _sourceDayIndex) { continue; }
            Menu2.addItem(new WatchUi.ToggleMenuItem(GlobalStore.DAY_NAMES[d], null, d, false, {}));
        }
        Menu2.addItem(new WatchUi.MenuItem("Apply", "Replaces windows on checked days", :apply, {}));
    }

    function getSourceDayIndex() { return _sourceDayIndex; }
}

class CopyDayDelegate extends WatchUi.Menu2InputDelegate {

    var _view;
    var _daysListView; // the DayRangesView we return to once done

    function initialize(view, daysListView) {
        Menu2InputDelegate.initialize();
        _view = view;
        _daysListView = daysListView;
    }

    function onSelect(item) {
        var id = item.getId();

        if (id == :apply) {
            var source = _view.getSourceDayIndex();
            var copiedAny = false;
            var idx = 0;
            var menuItem = _view.getItem(idx);
            while (menuItem != null) {
                var itemId = menuItem.getId();
                if ((menuItem has :isEnabled) && menuItem.isEnabled()) {
                    GlobalStore.copyDayRanges(source, itemId);
                    copiedAny = true;
                }
                idx++;
                menuItem = _view.getItem(idx);
            }
            if (copiedAny) {
                GlobalStore.refreshBackground();
            }
            _daysListView.rebuild();
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        // Selecting one of the day checkboxes: nothing else to do -
        // the framework already flipped its checked state, and we
        // just read that state when Apply is pressed.
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
