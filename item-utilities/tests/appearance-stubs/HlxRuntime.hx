import hlx.runtime.ResolvedMember;

/** December client boundary: keep the optional flag separate from the RPC callback. */
class HlxRuntime {
    public static var slots:Array<String> = ["Slot_Head", "Slot_Chest", "Slot_Weapon"];
    public static var definitions:Map<String, Dynamic> = [
        "Slot_Head" => {slot:{isVisibleGear:true, displayCategory:0}},
        "Slot_Chest" => {slot:{isVisibleGear:true, displayCategory:1}},
        "Slot_Weapon" => {slot:{isVisibleGear:false, displayCategory:0}}
    ];
    public static var requests:Array<Dynamic> = [];
    public static var validations:Array<Dynamic> = [];
    public static var allowed = true;
    public static var acknowledgement:Bool->Void;

    public static function resolveType(name:String):String return name;
    public static function resolveMember(typeName:String, method:String):ResolvedMember
        return {typeName:typeName, method:method};
    public static function resolveField(object:Dynamic, name:String):Dynamic return Reflect.field(object, name);
    public static function resolveStaticField(type:String, name:String):Dynamic {
        return switch (type + "." + name) {
            case "DataCache.EQUIPMENT_SLOTS": slots;
            case "Data.itemType": {byId:definitions};
            default: throw "Unexpected static field: " + type + "." + name;
        };
    }
    public static function callResolved(member:ResolvedMember, args:Array<Dynamic>):Dynamic {
        return switch (member.typeName + "." + member.method) {
            case "hl.types.ArrayObj.getDyn": (cast args[0]:Array<String>)[args[1]];
            case "haxe.ds.StringMap.get": (cast args[0]:Map<String, Dynamic>).get(args[1]);
            case "st.Loadout.canSetAppearance":
                if (args.length != 4 || args[3] != null)
                    throw "canSetAppearance requires receiver, item, slot, and a null optional flag";
                validations.push({loadout:args[0], item:args[1], slot:args[2]});
                allowed;
            case "st.Loadout.setAppearance":
                if (args.length != 5 || args[3] != null || !Reflect.isFunction(args[4]))
                    throw "setAppearance requires receiver, item, slot, null optional flag, and callback";
                requests.push({loadout:args[0], item:args[1], slot:args[2]});
                acknowledgement = args[4];
                null;
            default: throw "Unexpected native call: " + member.typeName + "." + member.method;
        };
    }
}
