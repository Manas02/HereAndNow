using Toybox.Application.Storage;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Lang;
using Toybox.Background;
using Toybox.System;
using Toybox.Activity;

// ---------------------------------------------------------------------
// GlobalStore
//
// All persisted state plus the pure logic for the weekly schedule and
// for deciding when the background service should next wake up. No UI
// here, so it is safe to call from both the foreground app and the
// background service.
//
// Schedule shape (Storage key "schedule"):
//   { 0 => [ [startSec, endSec], ... ],   // 0 = Sunday
//     ...                                  // 6 = Saturday
//   }
// start/end are seconds since local midnight (0..86399).
// ---------------------------------------------------------------------
class GlobalStore {

    static const KEY_INTERVAL = "intervalSec";
    static const KEY_SCHEDULE = "schedule";
    static const KEY_AUTO     = "autoEnabled";
    static const KEY_PATTERN  = "breathPattern";
    static const KEY_SKIP_WORKOUT = "skipWorkout";
    static const KEY_LOG      = "logSessions";

    static const DEFAULT_INTERVAL_SECONDS = 300;    // 5 minutes
    static const MIN_BACKGROUND_SECONDS   = 300;    // platform floor for background wake-ups

    static const DAY_NAMES = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

    // ---------------- interval ----------------

    static function getIntervalSeconds() {
        var v = Storage.getValue(KEY_INTERVAL);
        if (v == null) { return DEFAULT_INTERVAL_SECONDS; }
        return v;
    }

    static function setIntervalSeconds(sec) {
        if (sec < 1) { sec = 1; }
        Storage.setValue(KEY_INTERVAL, sec);
    }

    // ---------------- auto (background) reminders ----------------

    static function isAutoEnabled() {
        var v = Storage.getValue(KEY_AUTO);
        return (v != null) && v;
    }

    static function setAutoEnabled(on) {
        Storage.setValue(KEY_AUTO, on);
    }

    // ---------------- breath pattern ----------------

    static function getPatternIndex() {
        var v = Storage.getValue(KEY_PATTERN);
        if (v == null) { return 0; } // Box breathing
        return v;
    }

    static function setPatternIndex(i) {
        Storage.setValue(KEY_PATTERN, i);
    }

    // ---------------- misc toggles (default on) ----------------

    static function isSkipWorkoutEnabled() {
        var v = Storage.getValue(KEY_SKIP_WORKOUT);
        return (v == null) ? true : v;
    }

    static function setSkipWorkout(on) {
        Storage.setValue(KEY_SKIP_WORKOUT, on);
    }

    static function isLoggingEnabled() {
        var v = Storage.getValue(KEY_LOG);
        return (v == null) ? true : v;
    }

    static function setLogging(on) {
        Storage.setValue(KEY_LOG, on);
    }

    // ---------------- "did a reminder just tap the wrist?" ----------------
    //
    // The background process can't show anything - it has no UI. So when
    // it decides to buzz, it just records *when*. The foreground app then
    // checks this the moment it becomes visible: if the buzz was recent
    // enough that this counts as "the user looked because of it," it
    // plays the breath once; otherwise it's just the ordinary home
    // screen. This is the closest honest equivalent to "only animate if
    // they're looking" that a closed-app background tap can offer.

    static const KEY_LAST_TAP_EPOCH = "lastTapEpoch";
    static const GLANCE_WINDOW_SECONDS = 20;

    static function recordTap() {
        Storage.setValue(KEY_LAST_TAP_EPOCH, Time.now().value());
    }

    // True if a tap happened recently enough to still count, and it
    // hasn't been shown yet. Does not consume it - call consumeTap()
    // once you've actually started the animation for it.
    static function hasRecentUnseenTap() {
        var v = Storage.getValue(KEY_LAST_TAP_EPOCH);
        if (v == null) { return false; }
        var age = Time.now().value() - v;
        return (age >= 0) && (age <= GLANCE_WINDOW_SECONDS);
    }

    static function consumeTap() {
        Storage.setValue(KEY_LAST_TAP_EPOCH, null);
    }

    // True only when the device is actively recording an activity (a run,
    // ride, etc.). Unlike a bare getActivityInfo() null-check, this looks
    // at the activity timer so it isn't fooled by the always-present
    // sensor object.
    static function isRecordingActivity() {
        var info = Activity.getActivityInfo();
        if (info == null) { return false; }
        if ((info has :elapsedTime) && info.elapsedTime != null && info.elapsedTime > 0) {
            return true;
        }
        return false;
    }

    // ---------------- schedule CRUD ----------------

    static function loadSchedule() {
        var raw = Storage.getValue(KEY_SCHEDULE) as Lang.Dictionary?;
        var out = {} as Lang.Dictionary;
        for (var d = 0; d < 7; d++) {
            if (raw != null && raw.get(d) != null) {
                out[d] = raw.get(d);
            } else {
                out[d] = [];
            }
        }
        return out;
    }

    static function saveSchedule(schedule) {
        Storage.setValue(KEY_SCHEDULE, schedule);
    }

    static function getRanges(dayIndex) {
        return loadSchedule().get(dayIndex);
    }

    // Replaces one day's windows wholesale with a copy of another
    // day's windows. Used by "Copy to other days" in the schedule
    // editor - a deliberate overwrite, not a merge, so the result is
    // always exactly what you'd expect from "make Tuesday look like
    // Monday" rather than some accumulated mix of old and new.
    static function copyDayRanges(sourceDayIndex, targetDayIndex) {
        if (targetDayIndex == sourceDayIndex) { return; }
        var schedule = loadSchedule();
        var sourceRanges = schedule.get(sourceDayIndex);
        var copy = [];
        for (var i = 0; i < sourceRanges.size(); i++) {
            var r = sourceRanges[i];
            copy.add([r[0], r[1]]);
        }
        schedule[targetDayIndex] = copy;
        saveSchedule(schedule);
    }

    // Add a [startSec, endSec] range to a day, kept sorted by start.
    static function addRange(dayIndex, startSec, endSec) {
        if (endSec <= startSec) { return; }
        var schedule = loadSchedule();
        var ranges = schedule.get(dayIndex);
        ranges.add([startSec, endSec]);
        // simple insertion sort by start time
        for (var i = 1; i < ranges.size(); i++) {
            var j = i;
            while (j > 0 && ranges[j - 1][0] > ranges[j][0]) {
                var tmp = ranges[j - 1];
                ranges[j - 1] = ranges[j];
                ranges[j] = tmp;
                j--;
            }
        }
        schedule[dayIndex] = ranges;
        saveSchedule(schedule);
    }

    static function deleteRange(dayIndex, rangeIndex) {
        var schedule = loadSchedule();
        var ranges = schedule.get(dayIndex);
        if (rangeIndex >= 0 && rangeIndex < ranges.size()) {
            var newRanges = [];
            for (var i = 0; i < ranges.size(); i++) {
                if (i != rangeIndex) { newRanges.add(ranges[i]); }
            }
            schedule[dayIndex] = newRanges;
            saveSchedule(schedule);
        }
    }

    static function scheduleHasAnyRanges() {
        var schedule = loadSchedule();
        for (var d = 0; d < 7; d++) {
            if (schedule.get(d).size() > 0) { return true; }
        }
        return false;
    }

    // ---------------- "are we in a window right now?" ----------------

    // Returns true if the current local time falls inside a scheduled
    // window on the current day.
    static function isInWindowNow() {
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dayIndex = info.day_of_week - 1; // 1=Sun..7=Sat
        var secOfDay = (info.hour * 3600) + (info.min * 60) + info.sec;
        var ranges = loadSchedule().get(dayIndex);
        for (var i = 0; i < ranges.size(); i++) {
            if (secOfDay >= ranges[i][0] && secOfDay < ranges[i][1]) {
                return true;
            }
        }
        return false;
    }

    // ---------------- background scheduling ----------------

    // The heart of the "correct" background design: instead of blindly
    // polling every 5 minutes forever, we compute the *next* moment we
    // actually need to wake:
    //   - if we're inside a window and another tap fits before it ends,
    //     wake one interval later (clamped to the 5-min platform floor);
    //   - otherwise wake at the start of the next window (today or a
    //     later day), so the watch sleeps between windows.
    // Returns a Time.Moment, or null if there is nothing to schedule.
    static function computeNextWake() {
        if (!isAutoEnabled() || !scheduleHasAnyRanges()) { return null; }

        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var todayIndex = info.day_of_week - 1;
        var nowSec = (info.hour * 3600) + (info.min * 60) + info.sec;

        var interval = getIntervalSeconds();
        var step = (interval < MIN_BACKGROUND_SECONDS) ? MIN_BACKGROUND_SECONDS : interval;

        var schedule = loadSchedule();

        // 1) Inside a window now with room for another tap?
        var todays = schedule.get(todayIndex);
        for (var i = 0; i < todays.size(); i++) {
            var r = todays[i];
            if (nowSec >= r[0] && nowSec < r[1]) {
                var nextSec = nowSec + step;
                if (nextSec < r[1]) {
                    return clampToFloor(momentFromMidnight(nextSec), now);
                }
            }
        }

        // 2) Otherwise: the earliest *reachable* window start strictly
        //    after now, scanning today through the next 7 days.
        //    "Reachable" matters: the platform won't wake us sooner
        //    than the 5-minute floor, so a window that starts very
        //    soon (or that is itself shorter than 5 minutes) can have
        //    its wake-up pushed past the window's own end by the
        //    floor. If we registered that anyway, the background
        //    process would wake up after the window already closed,
        //    buzz zero times, and silently move on to the next one -
        //    the whole window would be missed with no visible sign
        //    anything went wrong. So: collect every upcoming window,
        //    earliest first, and pick the first one the floor doesn't
        //    push us past.
        var candidates = [];
        for (var d = 0; d <= 7; d++) {
            var dayIndex = (todayIndex + d) % 7;
            var ranges = schedule.get(dayIndex);
            for (var k = 0; k < ranges.size(); k++) {
                var startSec = ranges[k][0];
                if (d == 0 && startSec <= nowSec) { continue; }
                candidates.add([(d * 86400) + startSec, (d * 86400) + ranges[k][1]]);
            }
        }
        // Insertion sort by absolute start - at most a handful of
        // windows across a week, so this is plenty fast.
        for (var i = 1; i < candidates.size(); i++) {
            var j = i;
            while (j > 0 && candidates[j - 1][0] > candidates[j][0]) {
                var tmp = candidates[j - 1];
                candidates[j - 1] = candidates[j];
                candidates[j] = tmp;
                j--;
            }
        }
        for (var c = 0; c < candidates.size(); c++) {
            var absStart = candidates[c][0];
            var absEnd = candidates[c][1];
            var wake = clampToFloor(momentFromMidnight(absStart), now);
            if (wake.compare(momentFromMidnight(absEnd)) < 0) {
                return wake;
            }
            // else: the floor would land us after this window has
            // already ended - skip it, try the next candidate.
        }

        return null;
    }

    // Seconds since local midnight today -> absolute Moment.
    static function momentFromMidnight(sec) {
        return Time.today().add(new Time.Duration(sec));
    }

    // The platform won't schedule a wake-up less than 5 minutes out;
    // push anything sooner to exactly the floor.
    static function clampToFloor(moment, now) {
        var earliest = now.add(new Time.Duration(MIN_BACKGROUND_SECONDS));
        if (moment.compare(earliest) < 0) { return earliest; }
        return moment;
    }

    // Registers (or cancels) the next background wake based on the
    // current schedule + auto setting. Safe to call from anywhere.
    static function refreshBackground() {
        var next = computeNextWake();
        if (next == null) {
            cancelBackground();
            return;
        }
        try {
            Background.registerForTemporalEvent(next);
        } catch (e) {
            System.println("Here and Now: could not register background event: " + e.getErrorMessage());
        }
    }

    static function cancelBackground() {
        try {
            Background.deleteTemporalEvent();
        } catch (e) {
            // ignore - nothing was registered
        }
    }
}
