package moresettings;

import moresettings.GameAccess as G;
import moresettings.SettingsData.MoreSettingsConfig;

private typedef IconHit = {time:Float, source:String, target:String, heal:Bool, attack:Null<Bool>, id:String};
private typedef IconNumber = {time:Float, source:String, target:String, heal:Bool, attack:Null<Bool>, object:Dynamic, feed:Bool};

/** Attaches skill art after native damage/healing number initialization. */
class DamageSkillIcons {
    static inline var ICON_SIZE:Float = 19.2;
    static var tiles:Map<String, Dynamic> = [];

    static inline var MATCH_WINDOW = 0.12;
    static inline var LIMIT = 128;
    static var baseAttack:Map<String, Bool> = [];
    static var hits:Array<IconHit> = [];
    static var numbers:Array<IconNumber> = [];
    public static inline function hasWork():Bool return hits.length != 0 || numbers.length != 0;

    public static inline function enabled(config:MoreSettingsConfig):Bool
        return config.showSkillIconNextToDamageNumber && config.damageNumberLimit != "None";

    static inline function valid(uid:String):Bool return uid != "" && uid != "0";

    public static function hit(target:Dynamic, data:Dynamic, heal:Bool, now:Float):Void {
        var skill = G.field(data, "skill");
        if (skill == null) return;
        var from = G.text(G.field(G.call("st.skill.ScriptHitData", "get_source", data), "__uid"));
        var to = G.text(G.field(target, "__uid")), id = G.text(G.field(skill, "kind"));
        if (!valid(from) || !valid(to) || id == "") return;
        // DamageResult.toInfo uses this same classification for DamageInfo.attack.
        // It disambiguates a weapon swing from a skill hitting the same target.
        if (!heal && !baseAttack.exists(id)) {
            var inf = G.field(skill, "inf");
            if (inf != null) baseAttack[id] = G.staticCall("HSkill", "isBaseAttack", [inf]) == true;
        }
        if (hits.length >= LIMIT) hits.shift();
        hits.push({time:now, source:from, target:to, heal:heal, attack:heal ? null : baseAttack[id], id:id});
    }

    public static function apply(display:Dynamic, config:MoreSettingsConfig, heal:Bool = false, ?now:Float):Void {
        if (enabled(config) && display != null) request(display, G.field(display, "dmg"), heal, false, now);
    }

    public static function applyHealingFeed(row:Dynamic, damage:Dynamic, config:MoreSettingsConfig, ?now:Float):Void {
        if (enabled(config) && row != null) request(row, damage, true, true, now);
    }

    static function request(object:Dynamic, damage:Dynamic, heal:Bool, feed:Bool, now:Null<Float>):Void {
        var id = G.text(G.field(damage, "skill"));
        if (id != "") { decorate(object, feed, id); return; }
        // December's display RPC sets target before building the UI. The wire
        // format carries source but omits skill. Keep both weak IDs lossless.
        var from = G.text(G.field(damage, "source")), to = G.text(G.field(damage, "target"));
        if (!valid(from) || !valid(to)) return;
        if (numbers.length >= LIMIT) numbers.shift();
        numbers.push({time:now == null ? haxe.Timer.stamp() : now, source:from, target:to, heal:heal, attack:heal ? null : G.field(damage, "attack"), object:object, feed:feed});
    }

    public static function flush(now:Float):Void {
        // Wait for either native arrival order, including overlapping skills.
        // One hit effect can decorate at most one number.
        while (numbers.length != 0 && now - numbers[0].time >= MATCH_WINDOW) {
            var n = numbers.shift(), match:IconHit = null;
            for (h in hits) {
                if (h.heal != n.heal || h.source != n.source || h.target != n.target
                    || (h.attack != null && n.attack != null && h.attack != n.attack)
                    || Math.abs(h.time - n.time) > MATCH_WINDOW) continue;
                if (match != null && match.id != h.id) { match = null; break; }
                if (match == null || Math.abs(h.time - n.time) < Math.abs(match.time - n.time)) match = h;
            }
            if (match == null) continue;
            hits.remove(match);
            if (G.field(n.object, "parent") != null) decorate(n.object, n.feed, match.id);
        }
        // A number can arrive one window after its FX and wait one more to resolve.
        while (hits.length != 0 && now - hits[0].time > 2 * MATCH_WINDOW) hits.shift();
    }

    static function decorate(object:Dynamic, feed:Bool, id:String):Void {
        var tile = tileFor(id);
        if (tile == null) return;
        if (feed) decorateFeed(object, tile); else decorateDisplay(object, tile);
    }

    static function decorateDisplay(display:Dynamic, tile:Dynamic):Void {
        var counter = G.field(display, "counter");
        var parent = G.field(counter, "parent");
        var dom = G.field(display, "dom");
        if (parent == null || dom == null) return;

        // The December display has no iconBmp field. The named child belongs
        // to the number's own flow, so disposal and animation stay native.
        var bitmap:Dynamic = null;
        var count = G.integer(G.call("h2d.Object", "get_numChildren", parent));
        for (i in 0...count) {
            var child = G.call("h2d.Object", "getChildAt", parent, [i]);
            if (G.field(child, "name") == ICON_NAME) { bitmap = child; break; }
        }
        if (bitmap == null) DamageIconScale.bind(attach(null, parent, dom, tile), counter, display);
        else if (G.field(bitmap, "tile") != tile) attach(bitmap, parent, dom, tile);
    }

    static inline var ICON_NAME = "moreSettingsSkillIcon";

    static function decorateFeed(row:Dynamic, tile:Dynamic):Void {
        var counter:Dynamic = null;
        var bitmap:Dynamic = null;
        var count = G.integer(G.call("h2d.Object", "get_numChildren", row));
        for (i in 0...count) {
            var child = G.call("h2d.Object", "getChildAt", row, [i]);
            if (G.isA(child, "ui.comp.FmtText")) counter = child;
            if (G.field(child, "name") == ICON_NAME) bitmap = child;
        }
        if (counter == null) return;
        if (tile == G.field(bitmap, "tile")) return;
        var fresh = bitmap == null;
        bitmap = attach(bitmap, G.field(counter, "parent"), G.field(row, "dom"), tile);
        // Received-heal rows have one native font for both normal and critical heals.
        if (fresh) DamageIconScale.bind(bitmap, counter, null);
        G.call("domkit.Properties", "initStyle", G.field(bitmap, "dom"), ["margin-right", 4]);
    }

    static function attach(bitmap:Dynamic, parent:Dynamic, dom:Dynamic, tile:Dynamic):Dynamic {
        var iconDom = G.field(bitmap, "dom");
        if (bitmap == null) {
            iconDom = G.staticCall("domkit.Properties", "createNew",
                ["bitmap", dom, [], {}]);
            bitmap = G.field(iconDom, "obj");
            if (bitmap == null) throw "Combat number skill icon was not created";
            G.set(bitmap, "name", ICON_NAME);
        }
        G.call("h2d.Bitmap", "set_tile", bitmap, [tile]);
        if (iconDom != null) {
            G.call("domkit.Properties", "initStyle", iconDom, ["src", tile]);
            // Keep this child visible across subsequent native stylesheet refreshes.
            G.call("domkit.Properties", "initStyle", iconDom, ["visible", true]);
        }
        G.call("h2d.Flow", "addChildAt", parent, [bitmap, 0]);
        G.call("h2d.Object", "set_visible", bitmap, [true]);
        return bitmap;
    }

    static function tileFor(id:String):Dynamic {
        if (tiles.exists(id)) return tiles[id];
        return skillTile(definition(id));
    }

    static function definition(id:String):Dynamic {
        if (id == "") return null;
        var definitions = G.field(G.current("Data", "skill"), "byId");
        return definitions == null ? null : G.call("haxe.ds.StringMap", "get", definitions, [id]);
    }

    static function skillTile(inf:Dynamic):Dynamic {
        var id = G.text(G.field(inf, "id"));
        if (id == "") return null;
        if (tiles.exists(id)) return tiles[id];
        var gfx = G.field(inf, "gfx");
        if (gfx == null) gfx = G.field(G.staticCall("HSkill", "getSkillRef", [id]), "gfx");
        if (gfx == null) return null;
        var original = G.staticCall("ui.BaseUI", "getTile", [gfx, null, null]);
        var width = G.number(G.field(original, "width"));
        var height = G.number(G.field(original, "height"));
        if (width <= 0 || height <= 0) return null;

        // Skill art can be 96/256 px. Resize only a private tile wrapper, never
        // the shared tile used by hotbars, tooltips, or the combat meter.
        var tile = G.call("h2d.Tile", "clone", original);
        var scale = ICON_SIZE / Math.max(width, height);
        G.call("h2d.Tile", "scaleToSize", tile, [width * scale, height * scale]);
        G.set(tile, "dx", 0.0);
        G.set(tile, "dy", 0.0);
        tiles[id] = tile;
        return tile;
    }

    public static function clear():Void {
        // Textures belong to the game; dropping wrappers must not dispose them.
        tiles = []; baseAttack = [];
        DamageIconScale.clear();
        numbers.resize(0); hits.resize(0);
    }
}
