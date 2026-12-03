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
        return {dmg:{skill:id}, counter:counter, dom:{contentRoot:{obj:parent}}};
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
        trace('Damage skill icons: $checks checks passed');
    }
}
