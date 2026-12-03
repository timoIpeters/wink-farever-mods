package gamecompat;

/** Read and construct Farever enums without casting the game's Haxe classes into the mod's module. */
class GameEnum {
    #if hl
    static final tables:Array<{type:hl.Type, names:Array<String>}> = [];
    static function namesFor(type:hl.Type):Array<String> {
        for (table in tables) if (table.type == type) return table.names;
        // Use HashLink's own descriptor reader: v7 added a pointer to each constructor record.
        var fields = type.getEnumFields();
        var names = [for (bytes in fields) @:privateAccess String.fromUCS2(bytes)];
        tables.push({type:type, names:names});
        return names;
    }

    /** Construct a parameterized value using the running VM's layout, not HLX's v6 record size. */
    public static function create(type:hl.Type, constructor:String, args:Array<Dynamic>):Dynamic {
        if (type == null || type.kind != HEnum) return null;
        var index = namesFor(type).indexOf(constructor);
        if (index < 0) return null;
        var nativeArgs = new hl.NativeArray<Dynamic>(args.length);
        for (i in 0...args.length) nativeArgs[i] = args[i];
        return type.allocEnum(index, nativeArgs, args.length);
    }
    #end

    public static function name(value:Dynamic):String {
        if (value == null) return "";
        #if hl
        var type = hl.Type.getDynamic(value);
        if (type.kind != HEnum) return "";
        return namesFor(type)[Type.enumIndex(value)];
        #else
        return switch Type.typeof(value) {
            case TEnum(_): Type.enumConstructor(value);
            default: "";
        }
        #end
    }
}
