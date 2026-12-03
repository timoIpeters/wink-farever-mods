import dpsmeter.*;
import dpsmeter.GameAccess as G;

@:access(dpsmeter.Collector)
class DecemberCombatTest {
    static var checks = 0;
    static function check(ok:Bool, why:String):Void { checks++; if (!ok) throw why; }
    static function main():Void {
        var settings = MeterConfig.defaults(); settings.debug = true;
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
        c.frames.visual(boss, {skill:a}, 2.01);
        c.frames.visual(boss, {skill:b}, 2.02);
        c.frames.packet(boss, packet(ally, 60), 2.03);
        c.frames.flush(2.04);
        var mine = c.model.current.players[G.uid(me)], theirs = c.model.current.players[G.uid(ally)];
        check(mine.damage == 25 && theirs.damage == 60, "Adjacent large weak IDs do not merge two players");
        check(mine.skills["First skill"].hits == 1 && theirs.skills["Second skill"].hits == 1,
            "Either same-frame arrival order supplies a skill without counting FX as damage");
        check(mine.crits == 1 && mine.damageBreakdown.distribution(25).magical == 1,
            "Exact packet supplies critical and native affinity data");
        c.frames.visual(boss, {skill:a}, 3); c.frames.visual(boss, {skill:ability("Overlap", me)}, 3);
        c.frames.packet(boss, packet(me, 12), 3); c.frames.flush(3.01, true);
        c.frames.visual(boss, {skill:a}, 4); c.frames.flush(4.4);
        c.frames.packet(boss, packet(me, 9), 4.5); c.frames.flush(4.5);
        check(mine.skills["Unknown damage"].hits == 2 && mine.damage == 46,
            "Ambiguous or expired FX leave the exact amount unattributed to a skill");
        var previousDamage = theirs.damage, previousVisuals = c.allyVisuals;
        c.frames.visual(boss, {skill:b}, 4.8); c.frames.flush(4.95);
        check(c.allyVisuals == previousVisuals + 1 && c.allyPackets == 1 && c.selfPackets == 3
            && theirs.damage == previousDamage, "Trace distinguishes a remote effect from an exact packet; FX never invents damage");
        var before = mine.hits;
        var dodge = packet(me, 150); dodge.blocker = "DamageDodge";
        c.frames.packet(boss, dodge, 5); c.frames.flush(5);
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
        c.frames.packet(boss, packet(me, 4), 10.1); c.frames.flush(10.2); c.model.update(11, false);
        check(c.model.history.length == 1 && c.model.history[0].outcome == "Victory"
            && c.model.history[0].players[G.uid(me)].damage == 50 && mine.kills == 0,
            "Death before the last amount keeps one fight, without assigning a killer");
        // Observe a separate, ally-only burst without calling combatEnter/Exit.
        c.flushDamageTransport(12, true);
        var messages:Array<String> = [], previousTrace = haxe.Log.trace;
        haxe.Log.trace = function(v:Dynamic, ?info:haxe.PosInfos):Void { messages.push(Std.string(v)); };
        c.frames.visual(boss, {skill:b}, 15.); c.frames.visual(boss, {skill:b}, 16.);
        c.update({hero:me}, 18.8);
        check(messages.length == 0, "Idle timer starts at the last counted observation");
        c.update({hero:me}, 19.2);
        c.update({hero:me}, 23.); c.flushDamageTransport(24., true);
        haxe.Log.trace = previousTrace;
        check(messages.length == 1 && messages[0].indexOf("ally hit effects=2, exact ally packets=0, exact self packets=0") >= 0,
            "Ally-only diagnostics print once, with no personal combat exit or invented amount");
        var r:Dynamic = {gameVersion:"0.4.0.34420", gameBranch:"MAIN", dpsMeterVersion:"dev+abc",
            recordingComplete:true, outcome:"Victory", id:"x", category:"Boss Dungeons", bossKind:"Boss"};
        check(!FareverlyContract.candidate(r), "This client compatibility build cannot upload test captures");
        r.gameVersion = "0.3.1.32082";
        check(FareverlyContract.candidate(r), "Previously eligible reports keep their eligibility");
        Sys.println('December combat transport: $checks checks passed');
    }
}
