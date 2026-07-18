using Toybox.WatchUi;
using Toybox.Lang;

class SessionDelegate extends WatchUi.BehaviorDelegate {

    var _sessionView;

    function initialize(sessionView) {
        BehaviorDelegate.initialize();
        _sessionView = sessionView;
    }

    // Pressing Back (or the physical Back/Light button, depending on
    // device) is the "Stop" action, per spec: once pressed, no more
    // vibrations happen, immediately.
    function onBack() {
        _sessionView.stopSession();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    // Some devices route the same physical stop gesture through
    // onKey for KEY_ESC; handle it identically as a safety net.
    function onKey(keyEvent) {
        if (keyEvent.getKey() == WatchUi.KEY_ESC) {
            return onBack();
        }
        return false;
    }
}
