package moresettings;

import moresettings.GameAccess as G;
import moresettings.SettingsData.MoreSettingsConfig;

/** Attaches skill art after native damage/healing number initialization. */
class DamageSkillIcons {
    static inline var ICON_SIZE:Float = 16;
    static var tiles:Map<String, Dynamic> = [];

    public static function apply(display:Dynamic, config:MoreSettingsConfig):Void {
        if (!config.showSkillIconNextToDamageNumber || config.damageNumberLimit == "None") return;
        if (display == null) return;
        var counter = G.field(display, "counter");
        var parent = G.field(counter, "parent");
        var dom = G.field(display, "dom");
        if (parent == null || dom == null) return;

        var tile = tileFor(G.field(display, "dmg"));
        if (tile == null) return;
        // The December display has no iconBmp field. The named child belongs
        // to the number's own flow, so disposal and animation stay native.
        var bitmap:Dynamic = null;
        var count = G.integer(G.call("h2d.Object", "get_numChildren", parent));
        for (i in 0...count) {
            var child = G.call("h2d.Object", "getChildAt", parent, [i]);
            if (G.field(child, "name") == ICON_NAME) { bitmap = child; break; }
        }
        if (bitmap == null || G.field(bitmap, "tile") != tile) attach(bitmap, parent, dom, tile);
    }

    static inline var ICON_NAME = "moreSettingsSkillIcon";

    public static function applyHealingFeed(row:Dynamic, damage:Dynamic, config:MoreSettingsConfig):Void {
        if (row == null || !config.showSkillIconNextToDamageNumber || config.damageNumberLimit == "None") return;
        var counter:Dynamic = null;
        var bitmap:Dynamic = null;
        var count = G.integer(G.call("h2d.Object", "get_numChildren", row));
        for (i in 0...count) {
            var child = G.call("h2d.Object", "getChildAt", row, [i]);
            if (G.isA(child, "ui.comp.FmtText")) counter = child;
            if (G.field(child, "name") == ICON_NAME) bitmap = child;
        }
        if (counter == null) return;
        var tile = tileFor(damage);
        if (tile == null || tile == G.field(bitmap, "tile")) return;
        bitmap = attach(bitmap, G.field(counter, "parent"), G.field(row, "dom"), tile);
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

    static function tileFor(damage:Dynamic):Dynamic {
        var id = G.text(G.field(damage, "skill"));
        if (id == "") return null;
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
        tiles = [];
    }
}
