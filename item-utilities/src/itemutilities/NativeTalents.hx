package itemutilities;

import itemutilities.InspectAccess as G;

/** Use game-owned rank maps for the talent editor and the whole-build request. */
class NativeTalents {
    static inline var SPEC = "st.player.HeroSpecialization";
    static inline var MAP = "haxe.ds.StringMap";

    static function rankMap(specialization:Dynamic, view:Dynamic):Dynamic {
        var map = view == null ? G.field(G.field(specialization, "talents"), "map") : G.field(view, "pendingTalents");
        if (map == null) throw "Talents are not ready yet.";
        return map;
    }

    public static function capture(specialization:Dynamic, view:Dynamic):Map<String, Int> {
        var map = rankMap(specialization, view);
        if (G.call(SPEC, "checkTalentsValidity", specialization, [map, null]) != true)
            throw "The current allocation is invalid. Adjust the talents before saving.";
        return readRanks(map);
    }

    public static function current(specialization:Dynamic, ?view:Dynamic):Map<String, Int>
        return readRanks(rankMap(specialization, view));

    static function readRanks(map:Dynamic):Map<String, Int> {
        var keys:Iterator<Dynamic> = G.call(MAP, "keys", map);
        var ranks:Map<String, Int> = [];
        for (key in keys) {
            var rank:Int = G.call(MAP, "get", map, [key]);
            if (rank > 0) ranks.set(Std.string(key), rank);
        }
        return ranks;
    }

    public static function prepare(specialization:Dynamic, target:Map<String, Int>):Dynamic {
        var result = G.call(MAP, "copy", rankMap(specialization, null));
        G.call(MAP, "clear", result);
        // Use the class's own game-module strings as map keys and reject removed IDs
        // before the game's validator dereferences their skill definitions.
        var trees = G.field(G.field(G.field(specialization, "hero"), "inf"), "talentTrees");
        if (trees == null) throw "The talent trees are not ready yet.";
        var available:Map<String, Dynamic> = [];
        for (tree in G.array(trees)) for (entry in G.array(G.field(tree, "talents"))) {
            var id = G.field(entry, "skill");
            if (id != null) available.set(Std.string(id), id);
        }
        for (skill => rank in target) {
            var nativeId = available.get(skill);
            if (nativeId == null) throw "A saved talent is no longer in this class's trees. Save this preset again.";
            G.call(MAP, "set", result, [nativeId, rank]);
        }
        // Includes the game's combat, class, root, branch, tier and shared point-budget checks.
        if (G.call(SPEC, "canSetTalents", specialization, [result, null]) != true)
            throw "The game cannot apply this talent build right now.";
        return result;
    }

    public static function stage(view:Dynamic, ranks:Dynamic):Void {
        // TalentView's bindings refresh when this counter changes, just as for a manual edit.
        var count:Null<Int> = G.current("ui.win.TalentView", "talentChangeCount");
        if (count == null) throw "The talent editor is not ready yet.";
        G.set(view, "pendingTalents", ranks);
        G.setStatic("ui.win.TalentView", "talentChangeCount", count + 1);
    }

    public static function submit(specialization:Dynamic, ranks:Dynamic, callback:Bool->Void, ?view:Dynamic):Void {
        // The player can keep editing while the request is in flight.
        if (view != null) stage(view, G.call(MAP, "copy", ranks));
        G.call(SPEC, "setTalents", specialization, [ranks, null, callback]);
    }
}
