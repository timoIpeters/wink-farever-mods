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
            NativeTalents.stage(view, ranks);
            check(G.talentChangeCount == count + 1, "Refresh the native talent editor");
            var draft = NativeTalents.capture(specialization, view);
            var restored = TalentPresetPlan.decode(haxe.Json.parse(haxe.Json.stringify(TalentPresetPlan.encode(draft))));
            check(TalentPresetPlan.same(restored, target), "Set saves both trees exactly as displayed");
            check(TalentPresetPlan.same(NativeTalents.current(specialization), original), "Staging leaves live ranks intact");
            var accepted = false;
            NativeTalents.submit(specialization, ranks, ok -> accepted = ok);
            check(accepted, "Whole-build game request receives acknowledgement");
        }
        for (bad in [[first => 2], ["DeletedTalent" => 1]]) {
            var rejected = false;
            try NativeTalents.prepare(specialization, bad) catch (_:Dynamic) rejected = true;
            check(rejected && TalentPresetPlan.same(NativeTalents.current(specialization), original),
                "Reject obsolete or invalid presets before touching the current build");
        }
    }
}
