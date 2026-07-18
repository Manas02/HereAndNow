using Toybox.Application;
using Toybox.WatchUi;
using Toybox.Lang;

class HereAndNowApp extends Application.AppBase {

    var _homeView;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
        // Re-arm the background schedule every time the app opens, as a
        // safety net in case the chain was ever broken.
        GlobalStore.refreshBackground();
    }

    function onStop(state) {
        // Leave the background wake-up registered so scheduled reminders
        // keep working while the app is closed.
    }

    // Runs in the foreground app after the background service exits.
    // Re-arm the next wake-up here too. Also: if the home screen
    // happens to already be open right now, show the breath
    // immediately instead of waiting for the user to reopen the app -
    // checkForPendingBreath() only actually starts it if that view is
    // currently the visible one.
    function onBackgroundData(data) {
        GlobalStore.refreshBackground();
        if (_homeView != null) {
            _homeView.checkForPendingBreath();
        }
        WatchUi.requestUpdate();
    }

    function getInitialView() {
        _homeView = new HomeView();
        return [_homeView, new HomeDelegate(_homeView)];
    }

    function getServiceDelegate() {
        return [new HereAndNowServiceDelegate()];
    }
}

function getGlobalApp() {
    return Application.getApp();
}
