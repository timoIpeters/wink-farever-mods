package minimap;

import minimap.GameAccess as G;

/** Keep world-element positions without retaining streamed entities. */
class WorldElementPosition {
    public static function fromPrefab(kind:String, inf:Dynamic, prefab:Dynamic):MapPoint {
        var matrix = prefab == null ? null : G.call("hrt.prefab.Object3D", "getAbsPos", prefab, [true]);
        return {kind:kind, inf:inf, x:G.number(G.field(matrix, "_41"), Math.NaN),
            y:G.number(G.field(matrix, "_42"), Math.NaN), z:G.number(G.field(matrix, "_43"), Math.NaN)};
    }

    public static function observe(point:MapPoint, element:Dynamic):Void {
        var x = G.number(G.field(element, "posx"), Math.NaN);
        var y = G.number(G.field(element, "posy"), Math.NaN);
        if (!Math.isFinite(x) || !Math.isFinite(y)) return;
        point.x = x;
        point.y = y;
        point.z = G.number(G.field(element, "posz"), point.z);
    }
}
