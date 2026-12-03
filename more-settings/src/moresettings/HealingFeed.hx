package moresettings;

import moresettings.GameAccess as G;

/** Only decorate a row actually appended by the native displayHeal call. */
class HealingFeed {
    static var owner:Dynamic;
    static var previous:Dynamic;

    static function last(feed:Dynamic):Dynamic {
        var lines = G.field(feed, "activeLines");
        var count = G.integer(G.field(lines, "length"));
        return count == 0 ? null : G.field(G.call("hl.types.ArrayObj", "getDyn", lines, [count - 1]), "elt");
    }

    public static function begin(feed:Dynamic):Void {
        clear();
        previous = last(feed);
        owner = feed;
    }

    public static function finish(feed:Dynamic):Dynamic {
        if (owner == null || owner != feed) return null;
        var before = previous;
        clear();
        var row = last(feed);
        if (row == null || row == before) return null;
        var dom = G.field(row, "dom");
        return dom != null && G.call("domkit.Properties", "hasClass", dom, ["heal"]) == true ? row : null;
    }

    public static function clear():Void { owner = null; previous = null; }
}
