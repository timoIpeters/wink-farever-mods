package fixtargetlock;

import fixtargetlock.GameAccess as G;

/** Adapt the native tap/swap/hold input branches without replaying the binding. */
class NativeLock {
    public static function current(controller:Dynamic):Dynamic {
        var camera = G.call("client.UnitController", "get_gameCamera", controller);
        return camera == null ? null : G.call("client.GameCamera", "getLockedTarget", camera);
    }

    public static function eligible(target:Dynamic):Bool
        return target != null && G.field(target, "removed") != true
            && G.callInstance(target, "canBeLocked") == true
            && G.call("ent.GameObject", "isDead", target) != true;

    public static function skillTarget(controller:Dynamic, skill:Dynamic, result:Dynamic):Dynamic {
        if (result == null || G.field(controller, "inLock") != true) return result;
        if (result == current(controller) && !eligible(result))
            return G.call("client.UnitController", "getSkillTarget", controller, [skill]);
        return result;
    }

    public static function prepareTap(controller:Dynamic, quickSwap:Bool):Void {
        // updatePicked runs later in the frame. For toggle-only mode a null
        // candidate tells the native short-press branch to release an active lock.
        var candidate:Dynamic = null;
        if (quickSwap || current(controller) == null) {
            var enemies = true;
            #if hl
            var filter:hl.Ref<Bool> = enemies;
            #else
            var filter = enemies;
            #end
            candidate = G.call("client.UnitController", "getAutoTarget", controller, [filter]);
        }
        G.set(controller, "autoTarget", candidate);
    }

    public static function select(controller:Dynamic, target:Dynamic):Void {
        var hero = G.field(controller, "unit");
        if (hero == null) return;
        var id = eligible(target) ? G.field(target, "__uid") : null;
        if (id == null) {
            G.call("client.PlayerController", "leaveLock", controller);
            return;
        }
        // Pass the game's I64 untouched. Read the resolved lock back, so a
        // setter that declines a change cannot leave the controller out of sync.
        G.call("ent.Hero", "set_lockedTarget", hero, [id]);
        G.set(controller, "inLock", current(controller) != null);
    }

    public static function releaseDefeated(controller:Dynamic):Void {
        if (G.field(controller, "inLock") != true) return;
        var target = current(controller);
        if (target == null || G.field(target, "removed") == true || G.call("ent.GameObject", "isDead", target) == true)
            G.call("client.PlayerController", "leaveLock", controller);
    }
}
