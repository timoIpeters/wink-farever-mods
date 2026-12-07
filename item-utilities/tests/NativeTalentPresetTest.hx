import itemutilities.InspectAccess as G;
import itemutilities.NativeTalents;
import itemutilities.TalentPresetPlan;

class NativeTalentPresetTest {
    static function check(condition:Bool, message:String):Void {
        if (!condition) throw message;
    }

    public static function run(specialization:Dynamic):Void {
        var first = "Mage_Talent_Chaincast", second = "Mage_Talent_SparkGolem";
        var original = NativeTalents.current(specialization);
        check(TalentPresetPlan.same(original, [first => 1]), "Read game-owned ranks");
        var view:Dynamic = {pendingTalents:G.field(G.field(specialization, "talents"), "map")};
        var builds:Array<Map<String, Int>> = [[first => 1, second => 1], [second => 1], [], [first => 1]];
        for (target in builds) {
            var ranks = NativeTalents.prepare(specialization, target);
            var count = G.talentChangeCount;
            var accepted = false;
            NativeTalents.submit(specialization, ranks, ok -> accepted = ok, view);
            check(accepted, "Dropdown submits the whole preset before the editor closes");
            check(G.talentChangeCount == count + 1, "Refresh the native talent editor");
            var draft = NativeTalents.capture(specialization, view);
            var restored = TalentPresetPlan.decode(haxe.Json.parse(haxe.Json.stringify(TalentPresetPlan.encode(draft))));
            check(TalentPresetPlan.same(restored, target), "Set saves both trees exactly as displayed");
            check(G.field(view, "pendingTalents") != ranks, "Later editor changes cannot mutate the submitted map");
            check(TalentPresetPlan.same(NativeTalents.current(specialization), original), "Server replication owns live ranks");
        }
        var hotkeyAccepted = false;
        NativeTalents.submit(specialization, NativeTalents.prepare(specialization, [second => 1]), ok -> hotkeyAccepted = ok);
        check(hotkeyAccepted, "Hotkey submits without an open talent editor");
        for (bad in [[first => 2], ["DeletedTalent" => 1]]) {
            var rejected = false;
            try NativeTalents.prepare(specialization, bad) catch (_:Dynamic) rejected = true;
            check(rejected && TalentPresetPlan.same(NativeTalents.current(specialization), original),
                "Reject obsolete or invalid presets before touching the current build");
        }
    }
}
