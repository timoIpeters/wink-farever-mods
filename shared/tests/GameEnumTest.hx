import gamecompat.GameEnum;

private enum ObjectiveTargetFixture { Element(id:String); Unit(kind:String); }
private enum ChannelFixture { AllSystem; Player(uid:String, name:String); }
private class ForeignCompanion { public function new() {} }

class GameEnumTest {
    static function check(ok:Bool, why:String) { if (!ok) throw why; }

    static function main() {
        var element = Element("orb-id"), unit = Unit("boss");
        var system = AllSystem, whisper = Player("account", "Wink");
        var targetType = hl.Type.getDynamic(element), channelType = hl.Type.getDynamic(system);
        var targetClass = targetType.getGlobal(), channelClass = channelType.getGlobal();
        // Create the same condition as loading the game and mod separately: the
        // enum value is valid, but its reflection companion is not a local Enum.
        check(targetType.setGlobal(new ForeignCompanion()) && channelType.setGlobal(new ForeignCompanion()), "fixture setup");
        var failed = false;
        try Type.enumConstructor(element) catch (_:Dynamic) failed = true;
        check(failed, "original lookup must fail on this fixture");
        check(GameEnum.name(system) == "AllSystem" && GameEnum.name(element) == "Element", "different enum types, same constructor index");
        check(GameEnum.name(whisper) == "Player" && GameEnum.name(unit) == "Unit", "parameterized constructors");
        check(Type.enumParameters(element)[0] == "orb-id" && Type.enumParameters(whisper)[1] == "Wink", "payloads stay intact");
        check(GameEnum.name(null) == "" && GameEnum.name(3) == "" && GameEnum.name("Player") == "", "absent or non-enum value");
        var descriptor:hl.Type = Reflect.field(channelClass, "__type__");
        var made = GameEnum.create(descriptor, "Player", ["another-id", "Test player"]);
        check(GameEnum.name(made) == "Player" && Type.enumParameters(made)[1] == "Test player", "construct a non-first variant with its game descriptor");
        check(GameEnum.create(descriptor, "Missing", []) == null, "unknown constructor");
        targetType.setGlobal(targetClass); channelType.setGlobal(channelClass);
        Sys.println("Cross-module enum names passed");
    }
}
