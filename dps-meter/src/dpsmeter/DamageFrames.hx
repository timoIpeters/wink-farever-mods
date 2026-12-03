package dpsmeter;

import dpsmeter.GameAccess as G;

private typedef Amount = {time:Float, target:Dynamic, hit:DisplayHit};
private typedef Visual = {time:Float, target:Dynamic, source:String, id:String, skill:Dynamic};

/** FX can identify a hit but never prove an amount. Collect the two streams in either
    order within a frame and finish amounts in wire order before any encounter boundary. */
class DamageFrames {
    static inline var LIMIT = 128;
    static inline var WINDOW = .12;
    var amounts:Array<Amount> = [];
    var visuals:Array<Visual> = [];
    var record:(Dynamic, DisplayHit, Float)->Void;
    /** Optional development diagnostic. Never turns a visual into a damage event. */
    public var observe:(Bool, Dynamic, String, Dynamic, Float)->Void;
    public function new(record:(Dynamic, DisplayHit, Float)->Void) this.record = record;
    public function clear():Void {
        amounts.resize(0); visuals.resize(0);
    }
    public function packet(target:Dynamic, hit:DisplayHit, now:Float):Void {
        if (amounts.length >= LIMIT) flush(now);
        amounts.push({time:now, target:target, hit:hit});
        if (observe != null) try observe(true, hit.source, hit.sourceId, hit.skill, now) catch (_:Dynamic) {}
    }
    public function visual(target:Dynamic, data:Dynamic, now:Float):Void {
        var skill = G.field(data, "skill");
        if (skill == null) return;
        var unit = G.call("st.skill.ScriptHitData", "get_source", data);
        var source = G.uid(unit);
        if (observe != null) try observe(false, unit, source, skill, now) catch (_:Dynamic) {}
        if (source == "" || source == "0") return;
        if (visuals.length >= LIMIT) visuals.shift();
        visuals.push({time:now, target:target, source:source, id:G.text(G.field(skill, "kind")), skill:skill});
    }
    public function flush(now:Float, boundary:Bool = false):Void {
        for (amount in amounts) {
            var hit = amount.hit;
            var chosen:Visual = null, ambiguous = false;
            for (v in visuals) if (v.target == amount.target && v.source == hit.sourceId
                && Math.abs(v.time - amount.time) <= WINDOW
                && (hit.skillId == "" || hit.skillId == v.id)) {
                if (chosen == null) chosen = v;
                else if (v.skill != chosen.skill) ambiguous = true;
            }
            if (chosen != null && !ambiguous) {
                hit.skill = chosen.skill;
                visuals.remove(chosen);
            }
            record(amount.target, hit, amount.time);
        }
        if (amounts.length > 0) amounts.resize(0);
        if (boundary) visuals.resize(0);
        else while (visuals.length > 0 && now - visuals[0].time > WINDOW) visuals.shift();
    }
}
