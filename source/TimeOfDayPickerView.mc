using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

// A two-column HH:MM picker for a time of day. onAccept in the delegate
// receives [hour, minute].
class TimeOfDayPickerView extends WatchUi.Picker {

    function initialize(title, initialSecOfDay) {
        var h = initialSecOfDay / 3600;
        var m = (initialSecOfDay % 3600) / 60;

        var hFactory = new NumberFactory(0, 23, 1, {:font => Graphics.FONT_NUMBER_MEDIUM});
        var mFactory = new NumberFactory(0, 59, 1, {:font => Graphics.FONT_NUMBER_MEDIUM});

        Picker.initialize({
            :title => new WatchUi.Text({
                :text => title + " (H:M)",
                :font => Graphics.FONT_XTINY,
                :color => Graphics.COLOR_WHITE,
                :locX => WatchUi.LAYOUT_HALIGN_CENTER,
                :locY => WatchUi.LAYOUT_VALIGN_TOP
            }),
            :pattern => [hFactory, mFactory],
            :defaults => [h, m]
        });
    }
}

// Step 1 of adding a window: pick the start time, then push the end
// picker on top.
class StartTimeDelegate extends WatchUi.PickerDelegate {

    var _dayIndex;

    function initialize(dayIndex) {
        PickerDelegate.initialize();
        _dayIndex = dayIndex;
    }

    function onAccept(values) {
        var startSec = (values[0] * 3600) + (values[1] * 60);
        var picker = new TimeOfDayPickerView("End", startSec + 3600);
        WatchUi.pushView(picker, new EndTimeDelegate(_dayIndex, startSec), WatchUi.SLIDE_LEFT);
        return true;
    }

    function onCancel() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}

// Step 2: pick the end time, save the window, and return to the day's
// list (popping both pickers).
class EndTimeDelegate extends WatchUi.PickerDelegate {

    var _dayIndex;
    var _startSec;

    function initialize(dayIndex, startSec) {
        PickerDelegate.initialize();
        _dayIndex = dayIndex;
        _startSec = startSec;
    }

    function onAccept(values) {
        var endSec = (values[0] * 3600) + (values[1] * 60);
        if (endSec > _startSec) {
            GlobalStore.addRange(_dayIndex, _startSec, endSec);
            GlobalStore.refreshBackground();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT); // end picker
        WatchUi.popView(WatchUi.SLIDE_RIGHT); // start picker -> back to day list
        return true;
    }

    function onCancel() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
