using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Timer;
using Toybox.System;
using Toybox.Math;
using Toybox.Lang;

// The home screen. Calm and legible: a title, the one interval as the
// hero, and a single primary action. Secondary hints stay quiet.
//   START -> begin a session now
//   UP / tap -> settings
//
// It also doubles as the landing spot for scheduled reminders: if a
// background tap fired recently enough that opening the watch counts
// as "looking because of it," this shows the breath once instead of
// the plain home content. If not - most of the time, since the watch
// is normally just showing its own watch face - there's nothing to
// do here at all; this view only exists while the user has actually
// opened the app.
class HomeView extends WatchUi.View {

    const MODE_RESTING = 0;
    const MODE_BREATHING = 1;

    const COLOR_IN  = 0x4FC3F7;
    const COLOR_OUT = 0x4DB6AC;

    var _mode;
    var _isVisible;
    var _animTimer;
    var _animStartMs;
    var _phases;
    var _cycleMs;

    function initialize() {
        View.initialize();
        _mode = MODE_RESTING;
        _isVisible = false;
        _animTimer = new Timer.Timer();
    }

    function onShow() {
        _isVisible = true;
        checkForPendingBreath();
        WatchUi.requestUpdate();
    }

    function onHide() {
        _isVisible = false;
        _animTimer.stop();
        _mode = MODE_RESTING;
    }

    // Called on becoming visible, and also right after a background
    // reminder hands control back to the foreground app (see
    // HereAndNowApp.onBackgroundData). If a scheduled tap fired
    // recently enough that this counts as "the user looked because
    // of it," play one breath; otherwise leave the ordinary home
    // screen showing - never a blank state.
    function checkForPendingBreath() {
        if (!_isVisible) { return; }
        if (_mode == MODE_BREATHING) { return; } // already playing one
        if (GlobalStore.hasRecentUnseenTap()) {
            GlobalStore.consumeTap();
            startBreath();
        }
    }

    function startBreath() {
        _phases = BreathPatterns.phases(GlobalStore.getPatternIndex());
        _cycleMs = 0;
        for (var i = 0; i < _phases.size(); i++) {
            _cycleMs += _phases[i][1];
        }
        _mode = MODE_BREATHING;
        _animStartMs = System.getTimer();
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

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        if (_mode == MODE_BREATHING) {
            drawBreathing(dc);
        } else {
            drawHome(dc);
        }
    }

    function drawHome(dc) {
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

    // Same soft-glow breathing visual as the manual session, so a
    // scheduled reminder feels identical to one you started yourself.
    function drawBreathing(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        var elapsed = System.getTimer() - _animStartMs;
        var idx = phaseIndexAt(elapsed);
        var kind = _phases[idx][0];

        var acc = 0;
        for (var i = 0; i < idx; i++) { acc += _phases[i][1]; }
        var frac = (elapsed - acc).toFloat() / _phases[idx][1].toFloat();

        var minR = (cx < cy ? cx : cy) * 0.14;
        var maxR = (cx < cy ? cx : cy) * 0.80;

        var openness;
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

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.86, Graphics.FONT_SMALL, BreathPatterns.label(kind),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawGlow(dc, cx, cy, radius, base) {
        if (radius < 1) { radius = 1; }
        var steps = 7;
        for (var i = steps; i >= 1; i--) {
            var rr = radius * i / steps;
            var t = (i - 1).toFloat() / (steps - 1).toFloat();
            var col = blend(base, 0x000000, t * 0.85);
            dc.setColor(col, Graphics.COLOR_BLACK);
            dc.fillCircle(cx, cy, rr);
        }
    }

    function ease(f) {
        if (f < 0.0) { f = 0.0; }
        if (f > 1.0) { f = 1.0; }
        return 0.5 - (0.5 * Math.cos(f * Math.PI));
    }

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
