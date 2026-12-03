package dpsmeter;

import dpsmeter.GameAccess as G;

/** Exact values from the client display RPC. Target and skill instance are
    not serialized in DamageInfo; the RPC receiver/argument supplies the target. */
class DisplayHit {
    public var source:Dynamic;
    public var sourceId:String;
    public var skill:Dynamic;
    public var skillId:String;
    public var amount:Float;
    public var critical:Bool;
    public var blocker:String;
    public var affinity:String;
    public var damageType:String;
    public function new(info:Dynamic, damage:Bool) {
        var weak = G.field(info, "source");
        sourceId = G.text(weak);
        source = resolve(weak);
        amount = G.number(G.field(info, "amount"));
        critical = G.field(info, "critical") == true;
        blocker = G.text(G.field(info, "blocker"));
        skillId = G.text(G.field(info, "skill")); // May be present on a local call only.
        if (!damage) return;
        damageType = "unclassified";
        try {
            var id = G.call("st.skill.DamageInfo", "get_affinity", info);
            affinity = G.text(id);
            if (affinity == "Raw") damageType = "raw";
            else if (id != null) damageType = DamageBreakdown.classify(
                G.staticCall("HSkill", "isPhysical", [id]), G.staticCall("HSkill", "isMagic", [id]));
        } catch (_:Dynamic) {} // Losing a label must never lose the amount.
    }
    public static function resolve(weak:Dynamic):Dynamic {
        // The native resolver takes a boxed I64. Never round-trip through a number/string.
        return weak == null ? null : G.staticCall("hxbit._Weak.Weak_Impl_", "resolve", [weak]);
    }
}
