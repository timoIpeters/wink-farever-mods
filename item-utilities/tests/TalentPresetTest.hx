import itemutilities.PresetSlots;
import itemutilities.OverlayRect;
import itemutilities.TalentPresetLayout;
import itemutilities.TalentPresetPlan;
import itemutilities.TalentPresetTransfer;
import itemutilities.UiOverlayGeometry;

class TalentPresetTest {
    static var checks = 0;

    static function check(value:Bool, message:String):Void {
        checks++;
        if (!value) throw message;
    }

    static function near(value:Float, expected:Float, message:String):Void {
        check(Math.abs(value - expected) < 0.00001, message + ': expected $expected, got $value');
    }

    static function rejects(action:Void->Void, message:String):Void {
        var rejected = false;
        try action() catch (_:Dynamic) rejected = true;
        check(rejected, message);
    }

    static function main():Void {
        var first = ["Mage_Talent_Chaincast" => 1];
        var second = ["Mage_Talent_SparkGolem" => 1];
        var both = first.copy();
        both.set("Mage_Talent_SparkGolem", 1);
        for (build in [first, second, both, new Map()]) {
            var saved = TalentPresetPlan.encode(build);
            check(TalentPresetPlan.same(build, TalentPresetPlan.decode(saved)), "Immediate restore");
            check(TalentPresetPlan.same(build, TalentPresetPlan.decode(haxe.Json.parse(haxe.Json.stringify(saved)))),
                "Old and new presets use the same JSON format");
        }
        rejects(() -> TalentPresetPlan.decode(null), "Missing preset is distinct from an empty build");
        rejects(() -> TalentPresetPlan.decode([{skill:"root", rank:1}, {skill:"root", rank:1}]), "Duplicate talents");
        for (invalid in ([0.5, -1, "1"]:Array<Dynamic>))
            rejects(() -> TalentPresetPlan.decode([{skill:"root", rank:invalid}]), "Invalid saved rank");

        var transfer = new TalentPresetTransfer();
        var id = transfer.start(first, both, 0);
        transfer.observe(0.1, both);
        check(transfer.active, "Replication alone cannot confirm a preset");
        rejects(() -> transfer.start(both, second, 0.2), "No concurrent hotkey requests");
        transfer.acknowledge(id, true);
        transfer.observe(0.3, first);
        check(transfer.active, "Acknowledgement alone cannot confirm a preset");
        transfer.observe(0.4, both);
        check(!transfer.active && transfer.error == "", "Acknowledged and replicated mixed build");
        var next = transfer.start(both, second, 1);
        transfer.acknowledge(id, false);
        check(transfer.active && !transfer.acknowledged, "Stale callbacks are ignored");
        transfer.acknowledge(next, false);
        check(!transfer.active && transfer.error != "", "Server rejection");
        transfer.start(second, first, 1);
        transfer.observe(6.1, null);
        check(!transfer.active && transfer.error != "", "Missing callback times out");
        next = transfer.start(second, first, 0);
        transfer.acknowledge(next, true);
        transfer.observe(5.1, second);
        check(!transfer.active && transfer.error != "", "Missing replication times out");
        next = transfer.start(second, both, 0);
        transfer.cancel("Session changed");
        transfer.acknowledge(next, true);
        check(!transfer.active && transfer.error == "Session changed", "Session changes discard pending work");

        // Measured two-tree screenshot, with a moving/scaling game viewport.
        for (scale in [0.625, 0.75, 1.0, 1.5, 2.0]) {
            var projection = new UiOverlayGeometry(scale, 0, 0, scale, 100, 50);
            var points = projection.rect(47, 46, 163, 39);
            var controls = projection.rect(0, 0, PresetSlots.CONTROLS_WIDTH, 36);
            var placed = TalentPresetLayout.place(points, controls);
            near(placed.left, points.left, "Left aligned with Talent Points");
            near(placed.bottom, points.top - 6 * scale, "Gap above Talent Points");
            near(placed.width, controls.width, "Both controls retain their width");
            near(placed.height, controls.height, "Native control height");
            for (rootX in [359, 478])
                check(!placed.intersects(projection.rect(rootX, 18, 106, 107)), "Tree root remains clickable");
        }
        check(TalentPresetLayout.place(null, null) == null, "Missing points panel does not draw detached controls");
        trace('Talent presets: $checks checks passed');
    }
}
