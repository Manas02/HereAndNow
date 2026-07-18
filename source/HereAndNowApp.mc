using Toybox.Application;
using Toybox.WatchUi;
using Toybox.Lang;

class HereAndNowApp extends Application.AppBase {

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
    // Re-arm the next wake-up here too, and refresh any open screen.
    function onBackgroundData(data) {
        GlobalStore.refreshBackground();
        WatchUi.requestUpdate();
    }

    function getInitialView() {
        var view = new HomeView();
        return [view, new HomeDelegate(view)];
    }

    function getServiceDelegate() {
        return [new HereAndNowServiceDelegate()];
    }
}

function getGlobalApp() {
    return Application.getApp();
}
