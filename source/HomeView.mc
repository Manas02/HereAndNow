using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

// The home screen. Calm and legible: a title, the one interval as the
// hero, and a single primary action. Secondary hints stay quiet.
//   START -> begin a session now
//   UP / tap -> settings
class HomeView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onShow() {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        // Title.
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.17, Graphics.FONT_MEDIUM, "Here and Now", center);

        // Hero: "every" + the interval.
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.37, Graphics.FONT_XTINY, "REMIND ME EVERY", center);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.51, Graphics.FONT_NUMBER_MILD,
            Utils.formatHMS(GlobalStore.getIntervalSeconds()), center);

        // Quiet status: only shown when auto reminders are actually armed.
        if (GlobalStore.isAutoEnabled() && GlobalStore.scheduleHasAnyRanges()) {
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h * 0.67, Graphics.FONT_XTINY, "auto schedule on", center);
        }

        // Primary + secondary hints, comfortably clear of the number.
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.81, Graphics.FONT_XTINY, "START  to begin", center);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.90, Graphics.FONT_XTINY, "UP  for settings", center);
    }
}

class HomeDelegate extends WatchUi.BehaviorDelegate {

    var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // START begins a session now.
    function onSelect() {
        var view = new SessionView(GlobalStore.getIntervalSeconds());
        WatchUi.pushView(view, new SessionDelegate(view), WatchUi.SLIDE_LEFT);
        return true;
    }

    // UP opens settings (also the menu button and a screen tap).
    function onNextPage() {
        openSettings();
        return true;
    }

    function onMenu() {
        openSettings();
        return true;
    }

    function onTap(clickEvent) {
        openSettings();
        return true;
    }

    function openSettings() {
        var menu = new SettingsMenu();
        WatchUi.pushView(menu, new SettingsMenuDelegate(menu), WatchUi.SLIDE_LEFT);
    }
}
