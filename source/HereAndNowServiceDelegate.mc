using Toybox.Background;
using Toybox.System;
using Toybox.Lang;

// ---------------------------------------------------------------------
// The background process. It runs briefly, on the schedule the platform
// wakes it, entirely separate from the foreground app's memory. Keep it
// fast: check whether now is inside a scheduled window, buzz if so, then
// register the next wake-up and exit.
// ---------------------------------------------------------------------
(:background)
class HereAndNowServiceDelegate extends System.ServiceDelegate {

    function initialize() {
        System.ServiceDelegate.initialize();
    }

    function onTemporalEvent() {
        if (GlobalStore.isAutoEnabled() && GlobalStore.isInWindowNow()) {
            // Stay silent if an intentional workout is being recorded.
            if (!(GlobalStore.isSkipWorkoutEnabled() && GlobalStore.isRecordingActivity())) {
                Utils.gentleTap();
                GlobalStore.recordTap();
            }
        }

        // Schedule the next wake-up (next tap within the window, or the
        // start of the next window) before handing control back.
        GlobalStore.refreshBackground();
        Background.exit(null);
    }
}
