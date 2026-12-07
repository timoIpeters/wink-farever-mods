package dpsmeter;

import dpsmeter.MeterConfig.MeterSettings;

class MeterVisibility {
    static inline var FADE_SECONDS = 0.4;
    var pinned = false;
    var hiding = false;
    var outOfCombatSince:Float = -1;

    public function new() {}

    public function toggle(config:MeterSettings):Void {
        // A faded HUD still has visible=true in settings. One press brings it back.
        var show = !config.visible || (config.hideOutOfCombat && hiding && !pinned);
        config.visible = show;
        pinned = show && config.hideOutOfCombat;
        resetFade();
    }

    public function resetFade():Void {
        hiding = false;
        outOfCombatSince = -1;
    }

    public function opacity(config:MeterSettings, hasFight:Bool, ongoing:Bool, changedFight:Bool, now:Float):Float {
        if (!config.visible || !config.hideOutOfCombat) pinned = false;
        if (!config.visible || !config.enabled) { resetFade(); return 0; }
        if (!config.hideOutOfCombat || pinned || ongoing) { resetFade(); return 1; }
        if (!hasFight) { resetFade(); hiding = true; return 0; }
        if (changedFight || outOfCombatSince < 0) outOfCombatSince = now;
        var progress = Math.max(0, Math.min(1, (now - outOfCombatSince - config.hideDelay) / FADE_SECONDS));
        hiding = progress > 0;
        return 1 - progress * progress * (3 - 2 * progress);
    }
}
