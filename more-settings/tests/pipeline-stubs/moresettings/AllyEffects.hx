package moresettings;

/** The native pipeline-return test never submits a scene's draw lists. */
class AllyEffects {
    public static function filterModelPasses(groups:Dynamic):Void
        throw "Unexpected scene render in pipeline return test";
}
