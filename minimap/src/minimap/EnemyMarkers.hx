package minimap;

import minimap.GameAccess as G;

/** Classification uses native unit metadata, independent of translated names. */
class EnemyMarkers {
    var codex = new CodexMarkers();
    var dummyGroup:Null<Int>;

    public function new() {}

    public static function highlighted(id:String, flags:Int):Bool {
        if ((flags & ((1 << 3) | (1 << 22))) != 0) return true; // Elite or Spark
        // These variants lack Spark. Unique alone also matches ordinary named enemies.
        return switch id {
            case "Elemental_Z3W_Earth_U",          // Sparkling Sparkle
                 "Bagon_Heavy_Lava_Z4W_Crescent_U", // Yet'Itus
                 "Bagon_Heavy_Lava_Z4W_Book_U",     // Yet'Ikal
                 "OgreBagon_Lava_Z4W_Claw_U":       // Yet'Yran
                true;
            default: false;
        };
    }

    public function kind(inf:Dynamic, kills:Int, hideCompleted:Bool, hideMastered:Bool, hideTargetDummies:Bool):String {
        if (inf == null) return "";
        // Resolve the native group value once; do not assume its numeric index.
        if (dummyGroup == null) {
            var value = G.current("_Data.Unit_group_Impl_", "Dummy");
            if (value != null) dummyGroup = G.integer(value);
        }
        var group = G.field(inf, "group");
        if (dummyGroup != null && group != null && G.integer(group) == dummyGroup)
            return hideTargetDummies ? "" : "targetDummy";
        if (codex.hidden(G.text(G.field(inf, "id")), inf, kills, hideCompleted, hideMastered)) return "";
        return (G.integer(G.field(inf, "flags")) & 0x38) != 0 ? "boss" : "enemy";
    }
}
