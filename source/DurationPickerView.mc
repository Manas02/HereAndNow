using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

// A single Picker with three numeric columns (hours, minutes,
// seconds) - the one HH:MM:SS setting in the app.
class DurationPickerView extends WatchUi.Picker {

    function initialize(title, initialSeconds) {
        var h = initialSeconds / 3600;
        var m = (initialSeconds % 3600) / 60;
        var s = initialSeconds % 60;

        var hFactory = new NumberFactory(0, 23, 1, {:font => Graphics.FONT_NUMBER_MEDIUM});
        var mFactory = new NumberFactory(0, 59, 1, {:font => Graphics.FONT_NUMBER_MEDIUM});
        var sFactory = new NumberFactory(0, 59, 1, {:font => Graphics.FONT_NUMBER_MEDIUM});

        Picker.initialize({
            :title => new WatchUi.Text({
                :text => title + " (H:M:S)",
                :font => Graphics.FONT_XTINY,
                :color => Graphics.COLOR_WHITE,
                :locX => WatchUi.LAYOUT_HALIGN_CENTER,
                :locY => WatchUi.LAYOUT_VALIGN_TOP
            }),
            :pattern => [hFactory, mFactory, sFactory],
            :defaults => [h, m, s]
        });
    }
}

// Saves the chosen interval and returns to the home screen.
class IntervalPickerDelegate extends WatchUi.PickerDelegate {

    function initialize() {
        PickerDelegate.initialize();
    }

    function onAccept(values) {
        var totalSeconds = (values[0] * 3600) + (values[1] * 60) + values[2];
        if (totalSeconds >= 1) {
            GlobalStore.setIntervalSeconds(totalSeconds);
            GlobalStore.refreshBackground();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onCancel() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
