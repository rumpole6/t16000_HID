#
# rudder_control.nas (V66 - Direct Integer Tick Calibration)

var CENTER_INT         = 128;
var last_ticks         = 0;

# Deadband in integer ticks from 128 (1 = ignores 127..129, engages at 130 / 126)
var RIGHT_DEADBAND_TICKS = 1;
var LEFT_DEADBAND_TICKS  = 1;

# Number of ticks from center to reach RIGHT_LIMIT / LEFT_LIMIT
# (e.g., 20 ticks means Int 148 = full 0.40 right, Int 108 = full -0.45 left)
var MAX_TICKS_RIGHT    = 45;
var MAX_TICKS_LEFT     = 10;

var RIGHT_LIMIT        = 0.40;
var LEFT_LIMIT         = 0.45;
var LEFT_MAX_CEILING   = 0.45;
var RIGHT_CURVE        = 1.8;   # >1.0 softens initial twitch near center; 1.0 = linear
var BASELINE_STEP      = 0.06;  # Gentle initial left bite (reduced from 0.08 to prevent jump)

var update_rudder = func(raw_int) {
    if (raw_int == nil) return;

    var delta = raw_int - CENTER_INT;   # Positive = right, Negative = left
    var abs_ticks = math.abs(delta);

    var is_moving_inward = abs_ticks < math.abs(last_ticks);
    last_ticks = delta;

    # --- RIGHT TURN LOGIC ---
    if (delta >= 0) {
        if (abs_ticks <= RIGHT_DEADBAND_TICKS) {
            setprop("/controls/flight/rudder", 0.0);
            return;
        }
        var active_ticks = abs_ticks - RIGHT_DEADBAND_TICKS;
        var span_right = MAX_TICKS_RIGHT - RIGHT_DEADBAND_TICKS;
        var norm_right = active_ticks / span_right;
        if (norm_right > 1.0) norm_right = 1.0;

        var final_right = math.pow(norm_right, RIGHT_CURVE) * RIGHT_LIMIT;
        setprop("/controls/flight/rudder", final_right);

    # --- LEFT TURN LOGIC ---
    } else {
        if (abs_ticks <= LEFT_DEADBAND_TICKS) {
            setprop("/controls/flight/rudder", 0.0);
            return;
        }
        var active_ticks = abs_ticks - LEFT_DEADBAND_TICKS;
        var span_left = MAX_TICKS_LEFT - LEFT_DEADBAND_TICKS;
        var norm_left = active_ticks / span_left;
        if (norm_left > 1.0) norm_left = 1.0;

        var remaining_scale = LEFT_LIMIT - BASELINE_STEP;
        var final_val = -(BASELINE_STEP + (norm_left * remaining_scale));

        if (final_val < -LEFT_MAX_CEILING) final_val = -LEFT_MAX_CEILING;
        if (final_val > 0.0) final_val = 0.0;

        setprop("/controls/flight/rudder", final_val);
    }
};
var has_hat_xy = 0;
var stable_hat_armed = 0;
var update_hat = func(s) {
    # On next, abs-hat-x and abs-hat-y handle all panning
    # next uses Canvas UI (no /sim/gui/current-style) and handles hat via abs-hat-x / abs-hat-y
    if (getprop("/sim/gui/canvas/size-factor") != nil) return;


    # Centered on stable (15 or 8) -> arm stable hat & stop panning
    if (s == 15 or s == 8 or s > 7) {
        stable_hat_armed = 1;
        hat_x = 0;
        hat_y = 0;
        start_hat_timer();
        return;
    }

    # Block next's initial centered s=1.0 packet before abs-hat-x/y sets has_hat_xy=1
    if (s == 1 and !stable_hat_armed) return;
    stable_hat_armed = 1;

    hat_x = 0;
    hat_y = 0;

    if (s == 0 or s == 1 or s == 7) hat_y = 1;
    elsif (s == 3 or s == 4 or s == 5) hat_y = -1;

    if (s == 5 or s == 6 or s == 7) hat_x = 1;
    elsif (s == 1 or s == 2 or s == 3) hat_x = -1;

    start_hat_timer();
};


var hat_x = 0;
var hat_y = 0;
var hat_timer = nil;

var start_hat_timer = func {
    if (hat_timer == nil) {
        hat_timer = maketimer(0.04, func {
            var step = 2.0;
            if (hat_x != 0) {
                var h = getprop("/sim/current-view/goal-heading-offset-deg") or 0.0;
                setprop("/sim/current-view/goal-heading-offset-deg", h - (hat_x * step));
            }
            if (hat_y != 0) {
                var p = getprop("/sim/current-view/goal-pitch-offset-deg") or 0.0;
                setprop("/sim/current-view/goal-pitch-offset-deg", p + (hat_y * step));
            }
        });
    }

    if (hat_x != 0 or hat_y != 0) {
        if (!hat_timer.isRunning) hat_timer.start();
    } else {
        hat_timer.stop();
    }
};

var update_hat_x = func(s) {
    hat_x = (s > 0.5) ? 1 : ((s < -0.5) ? -1 : 0);
    start_hat_timer();
};

var update_hat_y = func(s) {
    hat_y = (s > 0.5) ? 1 : ((s < -0.5) ? -1 : 0);
    start_hat_timer();
};


