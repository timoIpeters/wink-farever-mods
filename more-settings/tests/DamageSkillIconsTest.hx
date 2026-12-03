import moresettings.DamageSkillIcons;
import moresettings.HealingFeed;
import moresettings.SettingsData;
import moresettings.GameAccess as G;

class DamageSkillIconsTest {
    static var checks = 0;
    static function eq(actual:Dynamic, expected:Dynamic, message:String):Void {
        checks++;
        if (actual != expected) throw message + ': expected $expected, got $actual';
    }

    static function display(id:String):Dynamic {
        var parent:Dynamic = {children:[]};
        var counter:Dynamic = {parent:parent, text:"1,234", nativeType:"ui.comp.FmtText", filter:{gradient:true}};
        parent.children.push(counter);
        return {parent:{}, dmg:{skill:id}, counter:counter, dom:{contentRoot:{obj:parent}}};
    }

    static function network(config:moresettings.SettingsData.MoreSettingsConfig, tile:Dynamic):Void {
        // The receiver fills target; the actual DamageInfo serialization omits skill.
        var source = "9007199254740993", target = "748", other = "9007199254740992";
        function number():Dynamic {
            var d = display(null);
            d.dmg = {source:source, target:target, amount:35., critical:false, attack:false};
            return d;
        }
        function hit(at:Float, id:String, from:String, to:String, heal:Bool = false) {
            DamageSkillIcons.hit({__uid:to}, {instigator:{__uid:from}, skill:{kind:id, inf:{baseAttack:id == "Swing"}}}, heal, at);
        }
        for (fxFirst in [true,false]) {
            var d = number();
            if (fxFirst) hit(1., "Hit", source, target);
            DamageSkillIcons.apply(d, config, false, 1.03);
            if (!fxFirst) hit(1.06, "Hit", source, target);
            hit(1.04, "Other", other, target); hit(1.05, "Other", source, "749");
            hit(1.06, "Other", source, target, true);
            hit(1.07, "Swing", source, target);
            var next = number(); DamageSkillIcons.apply(next, config, false, 1.09);
            DamageSkillIcons.flush(1.2);
            eq(d.counter.parent.children[0].tile, tile, "matches both arrival orders by source, target, attack flag and damage/heal");
            eq(Reflect.hasField(d.dmg,"skill"), false, "does not modify the native packet");
            DamageSkillIcons.flush(1.4);
            eq(next.counter.parent.children.length, 1, "one hit effect does not label two numbers");
            eq(DamageSkillIcons.hasWork(), false, "expired effects and widgets are released");
        }
        var mixed = number();
        hit(2., "Hit", source, target); hit(2.01, "Other", source, target);
        DamageSkillIcons.apply(mixed, config, false, 2.02); DamageSkillIcons.flush(2.2);
        eq(mixed.counter.parent.children.length, 1, "conflicting skills leave the number alone");
        var late = number(); DamageSkillIcons.apply(late, config, false, 3.);
        hit(3.2, "Hit", source, target); DamageSkillIcons.flush(3.4);
        eq(late.counter.parent.children.length, 1, "late FX cannot label an old number");
        var expired = number(); DamageSkillIcons.apply(expired, config, false, 4.);
        hit(4.04, "Hit", source, target); expired.parent = null; DamageSkillIcons.flush(4.2);
        eq(expired.counter.parent.children.length, 1, "an already removed number is never decorated");
        var row:Dynamic = {children:[], parent:{}};
        row.dom = {obj:row, contentRoot:{obj:row}, classes:["heal"]};
        row.children.push({nativeType:"ui.comp.FmtText", parent:row});
        DamageSkillIcons.applyHealingFeed(row, number().dmg, config, 5.);
        hit(5.02, "Hit", source, target, true); DamageSkillIcons.flush(5.2);
        eq(row.children[0].tile, tile, "incoming heal feed uses the heal's own effect");
        var heal = number(); hit(6., "Hit", source, target, true);
        DamageSkillIcons.apply(heal, config, true, 6.04); DamageSkillIcons.flush(6.2);
        eq(heal.counter.parent.children[0].tile, tile, "floating heal matches in the other order");
        hit(7., "Hit", source, target); var closed = number(); DamageSkillIcons.apply(closed, config, false, 7.01);
        DamageSkillIcons.clear(); DamageSkillIcons.flush(7.3);
        eq(closed.counter.parent.children.length, 1, "config/scene cleanup forgets pending displays");
    }

    static function main():Void {
        var config = SettingsData.defaults();
        var art:Dynamic = {width:256., height:128., dx:12., dy:8., texture:{}};
        var inf:Dynamic = {id:"Hit", gfx:{tile:art}};
        var defs:Map<String,Dynamic> = ["Hit"=>inf, "Periodic"=>{id:"Periodic"}, "Unknown"=>{id:"Unknown"}];
        G.data = {skill:{byId:defs}};
        G.skillRefs["Periodic"] = inf;
        var hit = display("Hit"), children:Array<Dynamic> = cast hit.counter.parent.children;
        DamageSkillIcons.apply(hit, config);
        eq(children.length, 1, "disabled leaves only the native counter");
        eq(G.tileLoads, 0, "disabled does not load art");
        config.showSkillIconNextToDamageNumber = true;
        DamageSkillIcons.apply(hit, config);
        eq(children.length, 2, "December skill ID creates a child without a native icon field");
        eq(Reflect.hasField(hit, "iconBmp"), false, "never writes the removed native field");
        var icon = children[0], tile = icon.tile;
        eq(children[1], hit.counter, "keeps existing number and flow order");
        eq(tile.width, 16., "compact icon"); eq(tile.height, 8., "aspect ratio preserved");
        eq(tile.dx, 0., "centred private tile"); eq(tile.texture, art.texture, "shares native texture");
        eq(art.width, 256., "shared skill art unchanged");
        G.refreshStyles(icon.dom, {visible:false});
        eq(icon.visible, true, "native style refresh keeps icon visible");
        for (_ in 0...6) DamageSkillIcons.apply(hit,config);
        eq(children.length, 2, "reinitialization cannot duplicate icon");
        eq(G.tileLoads, 1, "reuses cached tile");
        var periodic = display("Periodic");
        DamageSkillIcons.apply(periodic,config);
        eq(periodic.counter.parent.children.length, 2, "uses native referenced skill art");
        for (id in ["Unknown", "NotInData", ""]) {
            var other = display(id);
            DamageSkillIcons.apply(other,config);
            eq(other.counter.parent.children.length, 1, "unresolved ID leaves native number alone");
        }
        var feed:Dynamic = {activeLines:[]}, row:Dynamic = {children:[]};
        row.dom = {obj:row, contentRoot:{obj:row}, classes:["heal"]};
        var counter:Dynamic = {nativeType:"ui.comp.FmtText", parent:row, text:"+500"};
        row.children.push(counter);
        HealingFeed.begin(feed);
        feed.activeLines.push({elt:row});
        DamageSkillIcons.applyHealingFeed(HealingFeed.finish(feed), {skill:"Hit", critical:true},config);
        eq(row.children[0].tile, tile, "received healing uses the reported skill ID");
        eq(row.children[1], counter, "keeps native healed amount and scroll container");
        HealingFeed.begin(feed);
        eq(HealingFeed.finish(feed), null, "unresolved target or sub-one heal did not append a row");
        DamageSkillIcons.applyHealingFeed(row,{skill:"Hit"},config);
        eq(row.children.length, 2, "repeated decoration cannot duplicate row icon");
        config.damageNumberLimit = "None";
        var hidden = display("Hit");
        DamageSkillIcons.apply(hidden,config);
        eq(hidden.counter.parent.children.length, 1, "no icons on suppressed numbers");
        DamageSkillIcons.clear();
        config.damageNumberLimit = "Max";
        var next = display("Hit"); DamageSkillIcons.apply(next,config);
        eq(next.counter.parent.children[0].tile != tile,true,"new scene gets a fresh tile wrapper");
        network(config, next.counter.parent.children[0].tile);
        trace('Damage skill icons: $checks checks passed');
    }
}
