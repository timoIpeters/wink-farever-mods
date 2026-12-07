package itemutilities;

/** Wait for acknowledgement and replication of a dropdown or hotkey request. */
class TalentPresetTransfer {
    public var active(default, null):Bool = false;
    public var acknowledged(default, null):Bool = false;
    public var error(default, null):String = "";
    public var before(default, null):Map<String, Int>;
    public var target(default, null):Map<String, Int>;
    var requestId:Int = 0;
    var deadline:Float;

    public function new() {}

    public function start(current:Map<String, Int>, target:Map<String, Int>, now:Float):Int {
        if (active) throw "A talent preset is already being applied.";
        this.before = current;
        this.target = target;
        deadline = now + 5;
        error = "";
        acknowledged = false;
        active = true;
        return ++requestId;
    }

    public function acknowledge(id:Int, success:Bool):Void {
        if (!active || id != requestId) return;
        if (success) acknowledged = true;
        else cancel("The game rejected the talent preset.");
    }

    public function observe(now:Float, ranks:Map<String, Int>):Void {
        if (!active) return;
        if (acknowledged && TalentPresetPlan.same(ranks, target)) active = false;
        else if (now >= deadline) cancel("Timed out waiting for the server to confirm the talent preset.");
    }

    public function cancel(message:String = ""):Void {
        active = false;
        error = message;
    }
}
