package minimap;

import minimap.GameAccess as G;

private typedef WorldChest = {
    var id:String;
    var point:MapPoint;
    var states:Map<String, Int>;
    var resetTimer:Int;
    var personal:Bool;
    var heroic:Dynamic;
}

/** Match the native map's chest families, including inherited world variants. */
class ChestMarkers {
    var kinds:Map<String, String> = [];
    var worldKinds:Map<String, Bool> = [];

    var world:Map<String, WorldChest> = [];
    var activityChests:Map<String, Bool> = [];

    public function new() {}

    public function clearWorld():Void {
        world = [];
        activityChests = [];
        worldKinds = [];
        kinds = [];
    }

    public function isWorldChest(inf:Dynamic):Bool {
        if (inf == null) return false;
        var id = G.text(G.field(inf, "id"));
        if (id != "" && worldKinds.exists(id)) return worldKinds[id];
        // The native zone chest counter only checks LEVEL_WorldChest. Our map
        // also displays recipe and vault families, which must not depend on
        // that ordinary-chest ancestry. Keep a positive family check so detached
        // ancient/camp activity rewards are still excluded before streaming in.
        var result = G.staticCall("HElement", "isOfType", [inf, "LEVEL_WorldChest"]) == true
            || kind(inf) != "chest";
        if (id != "") worldKinds[id] = result;
        return result;
    }

    public function addDefinition(definition:Dynamic):Void {
        var inf = G.field(definition, "inf");
        if (!available(inf)) return;
        var prefab = G.field(definition, "prefab");
        if (prefab == null) return;
        // Activity rewards belong to activity markers, not the chest filter.
        // Remember their IDs even if their live activity association is absent.
        var parent = G.field(prefab, "parent");
        while (parent != null) {
            if (G.text(G.call("hrt.prefab.Prefab", "getCdbType", parent)) == "activity") {
                excludeActivity(G.text(G.field(inf, "id")));
                return;
            }
            parent = G.field(parent, "parent");
        }
        add(inf, WorldElementPosition.fromPrefab(kind(inf), inf, prefab));
    }

    public function livePoint(element:Dynamic, id:String):Null<MapPoint> {
        var inf = G.field(element, "inf");
        if (!isWorldChest(inf)) return null;
        if (activityChests.exists(id)) return null;
        // Native getActivity follows all parents and the layer's main activity.
        // Check before the cache: an already indexed chest can turn out to be
        // an activity reward when its live entity arrives.
        if (G.call("st.State", "getActivity", element) != null) {
            excludeActivity(id);
            return null;
        }
        var chest = world[id];
        var point:MapPoint = chest == null ? {kind:kind(inf), inf:inf, x:Math.NaN, y:Math.NaN, z:Math.NaN} : chest.point;
        WorldElementPosition.observe(point, element);
        if (chest == null && available(inf)) add(inf, point);
        return point;
    }

    function excludeActivity(id:String):Void {
        if (id == "") return;
        activityChests[id] = true;
        world.remove(id);
    }

    function available(inf:Dynamic):Bool {
        // Native Element.create constructs Chest only for Data.Element_type.Chest (2).
        return inf != null && G.integer(G.field(inf, "type"), -1) == 2
            && isWorldChest(inf)
            && NpcMarkers.availableDefinition(inf);
    }

    function add(inf:Dynamic, point:MapPoint):Void {
        var id = G.text(G.field(inf, "id"));
        if (id == "" || !Math.isFinite(point.x) || !Math.isFinite(point.y)) return;
        var props = G.field(inf, "props"), states:Map<String, Int> = [];
        for (state in G.array(G.field(inf, "states")))
            states[G.text(G.field(state, "state"))] = G.integer(G.field(state, "flags"));
        world[id] = {id:id, point:point, states:states,
            resetTimer:G.integer(G.field(props, "resetTimer")),
            personal:(G.integer(G.field(props, "flags")) & 2) != 0, heroic:G.field(props, "heroic")};
    }

    public function append(points:Array<MapPoint>, live:Map<String, Bool>, player:Dynamic, layer:Dynamic,
        x:Float, y:Float, radius:Float, events:WorldEventAccess):Void {
        var progress = G.field(player, "progress");
        if (progress == null) return;
        var now = Math.NaN, timeRead = false;
        var personalStates = G.field(G.field(player, "playerContext"), "elements");
        var heroic = G.integer(G.field(G.field(layer, "config"), "difficulty")) == 2;
        for (chest in world) {
            var point = chest.point;
            if (live.exists(chest.id) || !MinimapGeometry.near(point.x, point.y, x, y, radius)) continue;
            if (chest.heroic != null && chest.heroic != heroic) continue;
            if (!NpcMarkers.eventVisible(point.inf, G.field(layer, "worldEvents"), events)) continue;
            var state = chest.personal && personalStates != null
                ? G.text(G.call("haxe.ds.StringMap", "get", personalStates, [chest.id])) : "";
            var flags = 0;
            if (state == "") {
                // Mirror Element.getPlayerState's read-only completion test:
                // resetTimer None/0 is permanent; other timers reset after 7h.
                var saved = G.call("st.player.Progress", "getElementState", progress, [chest.id, null]);
                var completed = G.number(G.field(saved, "completed"), -1);
                if (completed > 0) {
                    if (chest.resetTimer != 0 && !timeRead) {
                        now = G.number(G.field(G.call("st.GameLayer", "get_time", layer), "serverNow"), Math.NaN);
                        timeRead = true;
                    }
                    if (chest.resetTimer == 0 || !Math.isFinite(now) || now - completed < 25200) continue;
                }
                state = "None"; // Element's native initial state.
            }
            if (chest.states.exists(state)) flags = chest.states[state];
            if ((flags & 0x29) == 0) points.push(point);
        }
    }

    public function kind(inf:Dynamic):String {
        if (inf == null) return "chest";
        var id = G.text(G.field(inf, "id"));
        if (id != "" && kinds.exists(id)) return kinds[id];
        var kind = if (G.staticCall("HElement", "isOfType", [inf, "Recipe_Chest_Root"]) == true) "recipeChest"
            else if (G.staticCall("HElement", "isOfType", [inf, "VaultChest"]) == true) "vaultChest"
            else "chest";
        if (id != "") kinds[id] = kind;
        return kind;
    }
}
