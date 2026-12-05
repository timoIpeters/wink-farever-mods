package dpsmeter;

import dpsmeter.GameAccess as G;

private typedef Amount = {time:Float, target:Dynamic, hit:DisplayHit};
private typedef Visual = {time:Float, target:Dynamic, source:String, id:String, skill:Dynamic, attack:Null<Bool>};

/** Match hit effects on either side of each amount's timestamp. Record amounts
    in arrival order and finish pending hits before crossing an encounter boundary. */
class DamageFrames {
    #if farever_perf static final matchSample=new modperf.WorkSample("DPS: nonempty damage flush"); #end
    static inline var WINDOW = .12;
    var amounts:Array<Amount> = [];
    var visuals:Array<Visual> = [];
    var baseAttacks:Map<String, Bool> = [];
    var record:(Dynamic, DisplayHit, Float)->Void;
    public function new(record:(Dynamic, DisplayHit, Float)->Void) this.record = record;
    public function clear():Void {
        amounts.resize(0); visuals.resize(0);
    }
    public function packet(target:Dynamic, hit:DisplayHit, now:Float):Void {
        amounts.push({time:now, target:target, hit:hit});
    }
    function baseAttack(skill:Dynamic, id:String):Null<Bool> {
        if (id == "") return null;
        var attack = baseAttacks.get(id);
        if (attack != null) return attack;
        var inf = G.field(skill, "inf");
        if (inf == null) return null;
        // DamageResult.toInfo classifies the immediate skill, before tracing its origin.
        try attack = G.staticCall("HSkill", "isBaseAttack", [inf]) catch (_:Dynamic) return null;
        if (attack != null) baseAttacks.set(id, attack);
        return attack;
    }
    public function visual(target:Dynamic, data:Dynamic, now:Float):Void {
        var skill = G.field(data, "skill");
        if (skill == null) return;
        var unit = G.call("st.skill.ScriptHitData", "get_source", data);
        var source = G.uid(unit);
        if (source == "" || source == "0") return;
        var id = G.text(G.field(skill, "kind"));
        visuals.push({time:now, target:target, source:source, id:id, skill:skill, attack:baseAttack(skill, id)});
    }
    public function flush(now:Float, boundary:Bool = false):Void {
        if (amounts.length == 0 && visuals.length == 0) return;
        #if farever_perf var start=amounts.length==0?-1.:haxe.Timer.stamp(), comparisons=0; #end
        var recorded = 0;
        for (amount in amounts) {
            if (!boundary && now < amount.time + WINDOW) break;
            var hit = amount.hit;
            var chosen:Visual = null, ambiguous = false;
            #if farever_perf comparisons+=visuals.length; #end
            for (v in visuals) if (v.target == amount.target && v.source == hit.sourceId
                && v.time <= amount.time + WINDOW && amount.time <= v.time + WINDOW
                && (hit.attack == null || v.attack == null || hit.attack == v.attack)
                && (hit.skillId == "" || hit.skillId == v.id)) {
                if (chosen == null) chosen = v;
                else if (v.skill != chosen.skill) ambiguous = true;
            }
            if (chosen != null && !ambiguous) {
                hit.skill = chosen.skill;
                visuals.remove(chosen);
            }
            record(amount.target, hit, amount.time);
            recorded++;
        }
        if (recorded == amounts.length) amounts.resize(0);
        else if (recorded > 0) amounts.splice(0, recorded);
        if (boundary) visuals.resize(0);
        else {
            // An early effect may still match the oldest amount waiting for its deadline.
            var oldest = amounts.length == 0 ? now : amounts[0].time;
            while (visuals.length > 0 && visuals[0].time + WINDOW < oldest) visuals.shift();
        }
        #if farever_perf if(start>=0)matchSample.end(start,comparisons); #end
    }
}
