package moresettings;

import moresettings.GameAccess as G;

/** The icon and counter are siblings. Their shared animation is already inherited;
    only the counter's local scale and the change in font size belong on the icon. */
class DamageIconScale {
    static var style:Dynamic;
    static var normalSizes:Map<String, Float> = [];

    public static function bind(icon:Dynamic, counter:Dynamic, display:Dynamic):Void {
        var flow = G.field(counter, "parent");
        var critical = G.field(display, "isCrit") == true;
        var old = G.field(flow, "onBeforeReflow");
        var key = display == null ? null : (G.isA(display, "ui.comp.HealDisplay") ? "heal" : "damage")
            + (G.field(G.field(display, "dmg"), "attack") == true ? "/attack" : "/skill");
        var size = (layingOut:Bool) -> {
            if (G.field(icon, "parent") != flow || G.field(counter, "parent") != flow) return;
            var scale = G.number(G.field(counter, "scaleY"), 1);
            if (key != null) {
                var font = G.number(G.field(G.field(counter, "font"), "size"));
                var active = G.field(G.current("ui.BaseUI", "current"), "style");
                if (font > 0 && active != null) {
                    if (active != style) { style = active; normalSizes = []; }
                    if (critical) {
                        if (!normalSizes.exists(key)) {
                            // A client with a different stylesheet can still use the
                            // live text scale and calibrate on the next ordinary hit.
                            var ref = 0.;
                            try ref = normalFont(counter, display, active) catch (_:Dynamic) {}
                            normalSizes[key] = ref;
                        }
                        var normal = normalSizes[key];
                        if (normal > 0) scale *= font / normal;
                    } else if (layingOut && G.field(G.field(counter, "dom"), "needStyleRefresh") != true) {
                        normalSizes[key] = font;
                    }
                }
            }
            if (Math.abs(G.number(G.field(icon, "scaleY"), 1) - scale) < 0.00001) return;
            G.call("h2d.Object", "setScale", icon, [scale]);
            if (!layingOut) G.call("h2d.Flow", "set_needReflow", flow, [true]);
        };
        // Fonts may be restyled after init. Recheck only when this row lays out.
        G.set(flow, "onBeforeReflow", () -> { if (old != null) old(); size(true); });
        size(false);
    }

    static function normalFont(counter:Dynamic, display:Dynamic, active:Dynamic):Float {
        // Ask the current stylesheet for the same counter's non-critical font,
        // even if the first hit this session is a crit. Resolve only a detached
        // text leaf; never toggle a class on the visible hit or spawn a number.
        var path:Array<Dynamic> = [], node = G.field(counter, "parent");
        while (node != null && G.field(node, "dom") != null) {
            path.push(node); node = G.field(node, "parent");
        }
        if (path.indexOf(display) < 0) return 0;
        var parent:Dynamic = null;
        var i = path.length;
        while (i > 0) {
            var source = path[--i], dom = G.field(source, "dom");
            var copy = G.create("h2d.Object", [parent]);
            var props = G.create("domkit.Properties", [copy, G.field(dom, "component")]);
            G.set(copy, "dom", props);
            selectors(dom, props, source == display);
            parent = copy;
        }
        var probe = G.create("ui.comp.FmtText", ["0", parent]);
        var leaf = G.field(probe, "dom"), original = G.field(counter, "dom");
        G.set(leaf, "component", G.field(original, "component"));
        selectors(original, leaf, false);
        G.call("domkit.CssStyle", "applyStyle", active, [leaf, true]);
        return G.number(G.field(G.field(probe, "font"), "size"));
    }

    static function selectors(from:Dynamic, to:Dynamic, omitCrit:Bool):Void {
        G.set(to, "id", G.field(from, "id"));
        var classes = G.field(from, "classes");
        if (omitCrit && classes != null) classes = G.call("hl.types.ArrayBytes_Int", "copy", classes);
        G.set(to, "classes", classes);
        if (omitCrit && classes != null) G.call("domkit.Properties", "removeClass", to, ["crit"]);
    }

    public static function clear():Void { style = null; normalSizes = []; }
}
