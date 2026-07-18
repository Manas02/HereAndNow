using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Timer;
using Toybox.System;
using Toybox.Math;
using Toybox.Attention;
using Toybox.Activity;
using Toybox.ActivityRecording;
using Toybox.Lang;

// The running screen for a manual session. Every interval it invites one
// guided breath: a soft glow that eases open and closed, with a gentle
// haptic at each phase so you can breathe with your eyes closed. Between
// breaths it rests. Runs reliably until BACK.
class SessionView extends WatchUi.View {

    const MODE_RESTING = 0;
    const MODE_BREATHING = 1;

    // Soft, low-saturation tones: cool blue for the in-breath side,
    // calm teal for the out-breath side.
    const COLOR_IN  = 0x4FC3F7;
    const COLOR_OUT = 0x4DB6AC;

    var _intervalSeconds;
    var _mode;
    var _started;

    var _reminderTimer;
    var _animTimer;
    var _animStartMs;

    var _phases;        // current pattern's phase list
    var _cycleMs;       // total duration of one breath

    var _session;       // ActivityRecording session, if logging
    var _sessionStart;  // System.getTimer() ms when logging began

    function initialize(intervalSeconds) {
        View.initialize();
        _intervalSeconds = intervalSeconds;
        _mode = MODE_RESTING;
        _started = false;
        _reminderTimer = new Timer.Timer();
        _animTimer = new Timer.Timer();
        _session = null;
        _sessionStart = 0;
        loadPattern();
    }

    function loadPattern() {
        _phases = BreathPatterns.phases(GlobalStore.getPatternIndex());
        _cycleMs = 0;
        for (var i = 0; i < _phases.size(); i++) {
            _cycleMs += _phases[i][1];
        }
    }

    function onShow() {
        if (!_started) {
            _started = true;
            startLogging();
            _reminderTimer.start(method(:onReminderTick), _intervalSeconds * 1000, true);
        }
    }

    function onHide() {
        // onHide only fires when we actually leave the view (BACK), which
        // already routes through stopSession(); nothing to do here.
    }

    // ---------------- reminders ----------------

    function onReminderTick() {
        // One breath per reminder. If a breath is still playing (interval
        // shorter than a full cycle), don't restart it - let it finish so
        // every phase is shown. This is a session the user opened on
        // purpose, so it always runs regardless of the workout setting.
        if (_mode == MODE_RESTING) {
            startBreath();
        }
    }

    function startBreath() {
        loadPattern(); // pick up any pattern change for the next breath
        _mode = MODE_BREATHING;
        _animStartMs = System.getTimer();
        // A single gentle tap marks the start of the breath.
        Utils.gentleTap();
        _animTimer.stop();
        _animTimer.start(method(:onAnimTick), 33, true);
    }

    function onAnimTick() {
        var elapsed = System.getTimer() - _animStartMs;
        if (elapsed >= _cycleMs) {
            _animTimer.stop();
            _mode = MODE_RESTING;
        }
        WatchUi.requestUpdate();
    }

    function phaseIndexAt(elapsed) {
        var acc = 0;
        for (var i = 0; i < _phases.size(); i++) {
            acc += _phases[i][1];
            if (elapsed < acc) { return i; }
        }
        return _phases.size() - 1;
    }

    // ---------------- logging (Being Present) ----------------

    function startLogging() {
        if (!GlobalStore.isLoggingEnabled() || !(Toybox has :ActivityRecording)) { return; }
        try {
            _session = ActivityRecording.createSession({
                :name => "Being Present",
                :sport => Activity.SPORT_MEDITATION,
                :subSport => Activity.SUB_SPORT_BREATHING
            });
            _session.start();
            _sessionStart = System.getTimer();
        } catch (e) {
            _session = null;
        }
    }

    function finishLogging() {
        if (_session == null) { return; }
        try {
            _session.stop();
            // Keep it out of Garmin Connect if it was only a few seconds.
            var lasted = System.getTimer() - _sessionStart;
            if (lasted >= 20000) {
                _session.save();
            } else {
                _session.discard();
            }
        } catch (e) {
            // ignore
        }
        _session = null;
    }

    // Called from the delegate on BACK.
    function stopSession() {
        _reminderTimer.stop();
        _animTimer.stop();
        finishLogging();
    }

    // ---------------- drawing ----------------

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (_mode == MODE_BREATHING) {
            drawBreathing(dc);
        } else {
            drawResting(dc);
        }
    }

    function drawResting(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h / 2, Graphics.FONT_MEDIUM, "Here and Now",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.85, Graphics.FONT_XTINY, "BACK to stop",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawBreathing(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        var elapsed = System.getTimer() - _animStartMs;
        var idx = phaseIndexAt(elapsed);
        var kind = _phases[idx][0];

        // Fraction through the current phase.
        var acc = 0;
        for (var i = 0; i < idx; i++) { acc += _phases[i][1]; }
        var frac = (elapsed - acc).toFloat() / _phases[idx][1].toFloat();

        // Contained glow: rest small, open to ~80% of the radius.
        var minR = (cx < cy ? cx : cy) * 0.14;
        var maxR = (cx < cy ? cx : cy) * 0.80;

        var openness; // 0 = empty, 1 = full
        if (kind == BreathPatterns.KIND_IN) {
            openness = ease(frac);
        } else if (kind == BreathPatterns.KIND_OUT) {
            openness = 1.0 - ease(frac);
        } else if (kind == BreathPatterns.KIND_HOLD_HI) {
            openness = 1.0;
        } else {
            openness = 0.0;
        }
        var radius = minR + (maxR - minR) * openness;

        var base = (kind == BreathPatterns.KIND_OUT || kind == BreathPatterns.KIND_HOLD_LO)
            ? COLOR_OUT : COLOR_IN;

        drawGlow(dc, cx, cy, radius, base);

        // Phase label sits at the bottom, on black, always readable.
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.86, Graphics.FONT_SMALL, BreathPatterns.label(kind),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Soft radial glow: concentric fills that fade from the base colour
    // at the centre toward black at the edge - no hard rim.
    function drawGlow(dc, cx, cy, radius, base) {
        if (radius < 1) { radius = 1; }
        var steps = 7;
        for (var i = steps; i >= 1; i--) {
            var rr = radius * i / steps;
            var t = (i - 1).toFloat() / (steps - 1).toFloat(); // 0 centre .. 1 edge
            var col = blend(base, 0x000000, t * 0.85);
            dc.setColor(col, Graphics.COLOR_BLACK);
            dc.fillCircle(cx, cy, rr);
        }
    }

    // Sine ease-in-out.
    function ease(f) {
        if (f < 0.0) { f = 0.0; }
        if (f > 1.0) { f = 1.0; }
        return 0.5 - (0.5 * Math.cos(f * Math.PI));
    }

    // Linear blend from c1 to c2 by t (0..1), 24-bit RGB.
    function blend(c1, c2, t) {
        var r1 = (c1 >> 16) & 0xFF;
        var g1 = (c1 >> 8) & 0xFF;
        var b1 = c1 & 0xFF;
        var r2 = (c2 >> 16) & 0xFF;
        var g2 = (c2 >> 8) & 0xFF;
        var b2 = c2 & 0xFF;
        var r = (r1 + ((r2 - r1) * t)).toNumber();
        var g = (g1 + ((g2 - g1) * t)).toNumber();
        var b = (b1 + ((b2 - b1) * t)).toNumber();
        return (r << 16) | (g << 8) | b;
    }
}
