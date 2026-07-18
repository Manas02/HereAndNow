using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

// A single scrollable numeric column for WatchUi.Picker, e.g. hours
// 0..23 or minutes/seconds 0..59, always shown zero-padded to two
// digits. increment is normally 1 for this app.
class NumberFactory extends WatchUi.PickerFactory {

    var _start;
    var _end;
    var _increment;
    var _font;

    function initialize(start, end, increment, options) {
        PickerFactory.initialize();
        _start = start;
        _end = end;
        _increment = increment;
        _font = (options != null && options.hasKey(:font)) ? options.get(:font) : Graphics.FONT_NUMBER_MEDIUM;
    }

    function getSize() {
        return ((_end - _start) / _increment) + 1;
    }

    function getValue(index) {
        return _start + (index * _increment);
    }

    function getIndex(value) {
        return (value - _start) / _increment;
    }

    function getDrawable(index, selected) {
        var value = getValue(index);
        var text = Utils.pad2(value);
        var color = selected ? Graphics.COLOR_WHITE : Graphics.COLOR_DK_GRAY;
        return new WatchUi.Text({
            :text => text,
            :font => _font,
            :color => color,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_CENTER
        });
    }
}
