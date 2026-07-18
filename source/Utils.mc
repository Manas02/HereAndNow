using Toybox.Lang;
using Toybox.Attention;

class Utils {

    // seconds -> "hh:mm:ss"
    static function formatHMS(totalSeconds) {
        var h = totalSeconds / 3600;
        var m = (totalSeconds % 3600) / 60;
        var s = totalSeconds % 60;
        return pad2(h) + ":" + pad2(m) + ":" + pad2(s);
    }

    // seconds-since-midnight -> "hh:mm"
    static function formatHM(secOfDay) {
        var h = secOfDay / 3600;
        var m = (secOfDay % 3600) / 60;
        return pad2(h) + ":" + pad2(m);
    }

    static function pad2(n) {
        if (n < 10) { return "0" + n.toString(); }
        return n.toString();
    }

    // The one gentle "tap on the wrist" - a single soft pulse. Used from
    // both the foreground session and the background service so it always
    // feels the same.
    static function gentleTap() {
        if (Toybox has :Attention && (Attention has :vibrate)) {
            Attention.vibrate([new Attention.VibeProfile(45, 260)]);
        }
    }
}
