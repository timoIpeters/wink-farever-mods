import dpsmeter.*;
import dpsmeter.GameAccess as G;

@:access(dpsmeter.Collector)
class DecemberCombatTest {
    static var checks = 0;
    static function check(ok:Bool, why:String):Void { checks++; if (!ok) throw why; }
    static function damageWindow():Void {
        var me = {__uid:"local-hero"}, target = {__uid:"target"};
        var swing = {kind:"Sword swing", owner:me, inf:{baseAttack:true}};
        var ability = {kind:"Fire spell", owner:me, inf:{baseAttack:false}};
        var hits:Array<DisplayHit> = [], times:Array<Float> = [];
        var frames = new DamageFrames((_, hit, time) -> { hits.push(hit); times.push(time); });
        function packet(time:Float, attack:Null<Bool>):Void {
            frames.packet(target, new DisplayHit({source:DisplayFixture.weak(me), amount:100., attack:attack}, true), time);
        }

        packet(1., true);
        frames.flush(1.015);
        packet(1.02, false);
        frames.visual(target, {skill:ability}, 1.05);
        frames.flush(1.119);
        check(hits.length == 0, "Unexpired amounts survive multiple updates");
        frames.visual(target, {skill:swing}, 1.12);
        frames.flush(1.12);
        check(hits.length == 1 && hits[0].skill == swing && times[0] == 1.,
            "A weapon swing can match at the 120 ms deadline with its original timestamp");
        frames.flush(1.15);
        check(hits.length == 2 && hits[1].skill == ability && times[1] == 1.02,
            "Overlapping ability and swing resolve in packet order using the attack flag");

        frames.visual(target, {skill:swing}, 2.);
        packet(2.11, true);
        frames.flush(2.14);
        frames.flush(2.24);
        check(hits.length == 3 && hits[2].skill == swing, "Early FX survives until its pending amount matures");
        packet(3., false);
        frames.visual(target, {skill:ability}, 3.121);
        frames.flush(3.13);
        check(hits[3].skill == null, "A late update does not extend the matching window");
        packet(4., null);
        frames.visual(target, {skill:swing}, 4.01);
        frames.flush(4.13);
        check(hits[4].skill == swing, "An absent packet flag permits a single unambiguous match");

        for (i in 0...150) packet(5., true);
        for (i in 0...150) frames.visual(target, {skill:swing}, 5.10);
        frames.flush(5.11);
        check(hits.length == 5, "A burst does not force early recording");
        frames.flush(5.13);
        check(hits.length == 155 && hits.slice(5).filter(h -> h.skill == swing).length == 150,
            "Every amount in a burst can consume its own FX");
        packet(6., true);
        frames.flush(6.01, true);
        frames.flush(6.2);
        check(hits.length == 156 && hits[155].skill == null, "Encounter boundary drains pending hits exactly once");
        packet(7., false);
        frames.visual(target, {skill:swing}, 7.01);
        frames.flush(7.13);
        check(hits[156].skill == null, "A known ability cannot use even a lone weapon swing effect");
    }
    static function main():Void {
        damageWindow();
        var settings = MeterConfig.defaults();
        var c = new Collector(settings), layer:Dynamic = {isRift:false};
        var me:Dynamic = {__uid:"9007199254740993", name:"First", player:{isMe:true}, layer:layer};
        var ally:Dynamic = {__uid:"9007199254740992", name:"Second", player:{isMe:false}, layer:layer};
        var boss:Dynamic = {__uid:"boss", kind:"Boss", inf:{flags:16}};
        for (u in [me, ally]) { DisplayFixture.weak(u); c.profile(u); c.model.party[G.uid(u)] = true; }
        me.player.group = {players:{array:[me.player, ally.player]}};
        // The native party knows the ally before the collector's next 250 ms roster poll.
        c.model.party.remove(G.uid(ally));
        c.hero = me; c.layer = layer; c.model.me = G.uid(me); c.combatEnter(G.uid(me), 1);
        var ability = (id:String, owner:Dynamic) -> ({__type:"st.skill.Skill", kind:id, owner:owner}:Dynamic);
        var a = ability("First skill", me), b = ability("Second skill", ally);
        // Match the serialized fields: no target, skill, hit count, or killing-blow bit.
        var packet = (u:Dynamic, n:Float) -> new DisplayHit({source:G.uid(u), amount:n,
            critical:true, affinity:"Fire", blocker:null}, true);
        c.frames.packet(boss, packet(me, 25), 2);
        c.combatEnter(G.uid(ally), 2.005);
        c.combatExit(G.uid(ally), 2.006);
        c.dungeonVictory(null, 2.007);
        c.frames.visual(boss, {skill:a}, 2.01);
        c.frames.visual(boss, {skill:b}, 2.02);
        c.frames.packet(boss, packet(ally, 60), 2.03);
        c.frames.flush(2.16);
        var mine = c.model.current.players[G.uid(me)], theirs = c.model.current.players[G.uid(ally)];
        check(mine.damage == 25 && theirs.damage == 60, "Adjacent large weak IDs do not merge two players");
        check(mine.skills["First skill"].hits == 1 && theirs.skills["Second skill"].hits == 1,
            "Either same-frame arrival order supplies a skill without counting FX as damage");
        check(mine.crits == 1 && mine.damageBreakdown.distribution(25).magical == 1,
            "Exact packet supplies critical and native affinity data");
        c.frames.visual(boss, {skill:a}, 3); c.frames.visual(boss, {skill:ability("Overlap", me)}, 3);
        c.frames.packet(boss, packet(me, 12), 3); c.frames.flush(3.01, true);
        c.frames.visual(boss, {skill:a}, 4); c.frames.flush(4.4);
        c.frames.packet(boss, packet(me, 9), 4.5); c.frames.flush(4.63);
        check(mine.skills["Unknown damage"].hits == 2 && mine.damage == 46,
            "Ambiguous or expired FX leave the exact amount unattributed to a skill");
        var previousDamage = theirs.damage;
        c.frames.visual(boss, {skill:b}, 4.8); c.frames.flush(4.95);
        check(theirs.damage == previousDamage, "An ally hit effect alone never adds damage");
        var before = mine.hits;
        var dodge = packet(me, 150); dodge.blocker = "DamageDodge";
        c.frames.packet(boss, dodge, 5); c.frames.flush(5.13);
        check(mine.hits == before, "Avoided amount never inflates totals");
        var heal:Dynamic = {skill:b, ctx:{skill:b}, step:{index:0, baseSkill:b, inf:{effects:[]}}};
        var healPacket = () -> new DisplayHit({source:G.uid(ally), amount:45., critical:true}, false);
        for (exactFirst in [false, true]) {
            var t = exactFirst ? 8. : 7.;
            if (exactFirst) c.healing(me, healPacket(), t);
            c.healingFX(me, heal, t);
            if (!exactFirst) c.healing(me, healPacket(), t);
            c.healingCapture.flush(t + .2, true);
        }
        check(theirs.healingSkills["Second skill"].hits == 2 && theirs.heal == 90
            && theirs.healingSkills["Second skill"].crits == 2 && mine.heal == 0,
            "Recipient differs from sender; paired heal FX adds skill, never additional healing");
        c.targetDeath(boss, 10); c.combatExit(G.uid(me), 10);
        c.frames.packet(boss, packet(me, 4), 10.1); c.frames.flush(10.23); c.model.update(11, false);
        check(c.model.history.length == 1 && c.model.history[0].outcome == "Victory"
            && c.model.history[0].players[G.uid(me)].damage == 50 && mine.kills == 0,
            "Death before the last amount keeps one fight, without assigning a killer");
        var r:Dynamic = {gameVersion:"0.4.0.34420", gameBranch:"MAIN", dpsMeterVersion:"dev+abc",
            recordingComplete:true, outcome:"Victory", id:"x", category:"Boss Dungeons", bossKind:"Boss"};
        check(!FareverlyContract.candidate(r), "This client compatibility build cannot upload test captures");
        r.gameVersion = "0.3.1.32082";
        check(FareverlyContract.candidate(r), "Previously eligible reports keep their eligibility");
        Sys.println('December combat transport: $checks checks passed');
    }
}
