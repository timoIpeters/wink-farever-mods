package itemutilities;

/** Persistent skill IDs and ranks for the entire character build. */
class TalentPresetPlan {
    public static function decode(saved:Dynamic):Map<String, Int> {
        if (!Std.isOfType(saved, Array)) throw "This talent preset has invalid data. Save it again.";
        var ranks:Map<String, Int> = [];
        var seen:Map<String, Bool> = [];
        var entries:Array<Dynamic> = cast saved;
        for (entry in entries) {
            var skill:Dynamic = entry == null ? null : Reflect.field(entry, "skill");
            var rank:Dynamic = entry == null ? null : Reflect.field(entry, "rank");
            if (!Std.isOfType(skill, String) || skill == "" || !Std.isOfType(rank, Int)
                || rank < 0 || seen.exists(skill))
                throw "This talent preset has invalid data. Save it again.";
            seen.set(skill, true);
            if (rank > 0) ranks.set(skill, rank);
        }
        return ranks;
    }

    public static function encode(ranks:Map<String, Int>):Array<Dynamic> {
        var keys = [for (skill in ranks.keys()) skill];
        keys.sort(Reflect.compare);
        return [for (skill in keys) {skill: skill, rank: ranks[skill]}];
    }

    public static function same(a:Map<String, Int>, b:Map<String, Int>):Bool {
        if (a == null || b == null) return false;
        for (skill => rank in a) if (b.get(skill) != rank) return false;
        for (skill in b.keys()) if (!a.exists(skill)) return false;
        return true;
    }
}
