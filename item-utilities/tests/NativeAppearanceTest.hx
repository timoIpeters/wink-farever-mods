import itemutilities.NativeAppearance;

class NativeAppearanceTest {
    static var checks = 0;
    static function check(value:Bool, message:String):Void {
        checks++;
        if (!value) throw message;
    }
    static function main():Void {
        var loadout:Dynamic = {owner:"test player"};
        var choices:Map<String, String> = ["Slot_Head" => "Hide_Gear", "Slot_Chest" => null];
        NativeAppearance.validate(loadout, choices);
        check(HlxRuntime.validations.length == 2, "validate each visible appearance slot");
        check(HlxRuntime.validations[0].loadout == loadout, "validate the intended loadout");
        check(HlxRuntime.validations[0].item == "Hide_Gear", "hidden gear remains a valid explicit choice");
        check(HlxRuntime.validations[1].item == null, "default appearance remains null");
        check(HlxRuntime.requests.length == 0, "validation never submits a change");

        HlxRuntime.allowed = false;
        var rejected = false;
        try NativeAppearance.validate(loadout, choices) catch (_:Dynamic) rejected = true;
        check(rejected, "native permission failure blocks the preset");
        check(HlxRuntime.requests.length == 0, "rejected validation never submits a change");

        var results:Array<Bool> = [];
        NativeAppearance.apply(loadout, "Slot_Head", "Hide_Gear", function(ok) results.push(ok));
        check(HlxRuntime.requests.length == 1, "apply submits exactly one request");
        var request = HlxRuntime.requests[0];
        check(request.loadout == loadout && request.slot == "Slot_Head" && request.item == "Hide_Gear",
            "apply preserves native receiver, slot, and choice");
        check(results.length == 0, "apply waits for the native acknowledgement");
        HlxRuntime.acknowledgement(true);
        check(results.length == 1 && results[0], "success reaches the preset transfer callback");

        NativeAppearance.apply(loadout, "Slot_Chest", null, function(ok) results.push(ok));
        check(HlxRuntime.requests[1].item == null, "apply can restore the equipped item's appearance");
        HlxRuntime.acknowledgement(false);
        check(results.length == 2 && !results[1], "server rejection reaches the preset transfer callback");
        trace('Native appearance tests passed ($checks checks).');
    }
}
