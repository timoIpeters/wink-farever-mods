package moresettings;

class CameraSmoothing {
    // Const.Camera.LookResponsiveness
    public static inline var NATIVE_SPEED = 20;
    // Const.Camera.AimResponsiveness: 1 - e^(-10000 * dt) is 1 at any frame rate.
    public static inline var INSTANT = 10000.0;
    // 600 ms glide, 4x the native one and already very floaty.
    public static inline var MIN_SPEED = 5;
    // 30 ms glide. Higher values barely differ.
    public static inline var MAX_SPEED = 100;
    public static inline var SPEED_STEP = 5;

    /** Look responsiveness for mouse play, or null to keep the native value. */
    public static function responsiveness(smoothing:Bool, speed:Int):Null<Float> {
        if (!smoothing) return INSTANT;
        return speed == NATIVE_SPEED ? null : speed;
    }

    /** Clamps to the slider (MIN_SPEED–MAX_SPEED, steps of SPEED_STEP). Invalid values fall back to the native speed. */
    public static function normalizeSpeed(value:Dynamic):Int {
        var parsed = value == null ? Math.NaN : Std.parseFloat(Std.string(value));
        if (!Math.isFinite(parsed)) return NATIVE_SPEED;
        return Std.int(Math.max(MIN_SPEED, Math.min(MAX_SPEED, Math.round(parsed / SPEED_STEP) * SPEED_STEP)));
    }
}
