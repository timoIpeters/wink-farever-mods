import dpsmeter.Collector;
import dpsmeter.DisplayHit;
import dpsmeter.GameAccess as G;

/** Simulate separate native visual, amount and death observations. */
class DisplayFixture {
    public static function weak(unit:Dynamic):String {
        var id = G.uid(unit);
        if (id != "") G.globals["weak:" + id] = unit;
        return id;
    }
    public static function hit(data:Dynamic, damage:Bool = true):DisplayHit {
        var info = {source:weak(data.source), amount:data._amount, critical:data._critical == true,
            blocker:data.blocker, affinity:data.affinity, skill:null};
        var hit = new DisplayHit(info, damage);
        if (data.skill != null && data.skill.__type != null) hit.skill = data.skill;
        else hit.skillId = G.text(G.field(data.skill, "kind"));
        return hit;
    }
    public static function damage(c:Collector, target:Dynamic, data:Dynamic, time:Float):Void {
        if (data._kill == true) c.targetDeath(target, time);
        c.damage(target, hit(data), time);
    }
    public static function heal(c:Collector, receiver:Dynamic, data:Dynamic, time:Float):Void {
        if (receiver.simulatingServer != true)
            c.healing(DisplayHit.resolve(weak(data.target)), hit(data, false), time);
    }
}
