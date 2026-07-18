using Toybox.Lang;

// The breathing patterns the user can choose from. A pattern is an
// ordered list of phases; each phase is [kind, milliseconds].
//   kind 0 = inhale (expand)
//   kind 1 = hold full
//   kind 2 = exhale (contract)
//   kind 3 = hold empty
class BreathPatterns {

    static const KIND_IN = 0;
    static const KIND_HOLD_HI = 1;
    static const KIND_OUT = 2;
    static const KIND_HOLD_LO = 3;

    static const NAMES = ["Box  4-4-4-4", "4-7-8  relax", "Coherent  5-5"];

    static function count() { return 3; }

    static function name(i) {
        if (i < 0 || i >= NAMES.size()) { i = 0; }
        return NAMES[i];
    }

    static function phases(i) {
        if (i == 1) {
            // 4-7-8: calming wind-down.
            return [[KIND_IN, 4000], [KIND_HOLD_HI, 7000], [KIND_OUT, 8000]];
        } else if (i == 2) {
            // Coherent breathing, ~6 breaths/min.
            return [[KIND_IN, 5000], [KIND_OUT, 5000]];
        }
        // Box breathing (default).
        return [[KIND_IN, 4000], [KIND_HOLD_HI, 4000], [KIND_OUT, 4000], [KIND_HOLD_LO, 4000]];
    }

    static function label(kind) {
        if (kind == KIND_IN) { return "Breathe in"; }
        if (kind == KIND_OUT) { return "Breathe out"; }
        return "Hold";
    }
}
