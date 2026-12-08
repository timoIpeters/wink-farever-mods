package moresettings;

import moresettings.GameAccess as G;

/** Use the game's leave action from the Activities HUD on both client layouts. */
class DungeonLeaveButton {
    public static var enabled:Bool = true;
    public static var riftEnabled:Bool = true;
    static var nativeCaption="";
    static var nativeMinWidth:Null<Int>;
    static var nativeMaxWidth:Null<Int>;
    static var nativeMultiline=false;
    static var nativeLineBreak=true;
    static var riftCaption=false;
    static var hud:Dynamic;
    static var button:Dynamic;
    static var ownsButton = false;
    static var reportedError:Bool = false;

    public static function attach(instance:Dynamic):Void {
        if (instance == hud && ownsButton && G.field(button, "parent") == instance) return;
        clear();
        hud = instance;
        button = G.field(instance, "leaveBtn");
        if (button == null) {
            var dom = G.field(instance, "dom");
            if (dom == null) return;
            var caption = G.text(G.current("Texts", "action_leave"), "Leave");
            button = G.field(AppearanceUi.node("button", dom, [caption], "leaveBtn"), "obj");
            if (button == null) return;
            ownsButton = true;
            // Native layout order was customHud, leaveBtn, activitiesList.
            G.call("h2d.Flow", "addChildAt", instance, [button, 1]);
        }
        nativeCaption=G.text(G.field(G.field(button,"btnText"),"text"));
        nativeMinWidth=G.field(button,"minWidth")==null?null:G.integer(G.field(button,"minWidth"));
        nativeMaxWidth=G.field(button,"maxWidth")==null?null:G.integer(G.field(button,"maxWidth"));
        var label=G.field(button,"btnText");
        nativeMultiline=G.field(label,"textMultiline")==true;
        nativeLineBreak=G.field(label,"lineBreak")!=false;
        riftCaption=false;
        if (ownsButton) {
            var created = button;
            G.call("ui.UIElement", "set_onClick", created, [() -> {
                if (button == created && visibility(created, false))
                    G.call("ui.hud.ActivitiesInfo", "leaveInstance", instance);
            }]);
            G.call("ui.UIElement", "bindUpdate", instance, [(_:Float) -> {
                if (button != created) return;
                var show = visibility(created, false);
                if (G.field(created, "visible") != show)
                    G.call("ui.UIElement", "set_visible", created, [show]);
            }]);
        } else {
            // The older HUD already bound its update and ran it once during init.
            G.call("ui.UIElement", "set_visible", button, [G.field(button, "visible") == true]);
        }
    }

    public static function visibility(instance:Dynamic, nativeValue:Bool):Bool {
        // This hook also sees other UI elements; reject those without reflection.
        if (button == null || instance != button) return nativeValue;
        if (ownsButton) nativeValue = false;
        if (G.field(hud, "removed") == true) return nativeValue;
        var player = G.call("ui.BaseElement", "get_myPlayer", hud);
        var layer = G.field(player, "layer");
        var activity=G.field(layer,"mainActivity");
        var rift=G.isA(activity,"st.activity.Rift");
        var showRift=rift&&riftEnabled;
        if(showRift!=riftCaption) {
            // Update only the label: Button.setText rebuilds the button and its bindings.
            var label=G.field(button,"btnText");
            if(label!=null) {
                G.call("ui.comp.FmtText","set_text",label,[showRift?"Leave Rift":nativeCaption]);
                G.call("ui.comp.FmtText","set_textMultiline",label,[showRift?false:nativeMultiline]);
                G.call("h2d.Text","set_lineBreak",label,[showRift?false:nativeLineBreak]);
            }
            // The native Leave button is too narrow for the longer rift caption.
            var width=Std.int(Math.max(140,nativeMinWidth==null?0:nativeMinWidth));
            var min=showRift?width:nativeMinWidth,max=showRift?width:nativeMaxWidth;
            G.call("h2d.Flow","set_minWidth",button,[min]);
            G.call("h2d.Flow","set_maxWidth",button,[max]);
            var dom=G.field(button,"dom");
            if(dom!=null) {
                G.call("domkit.Properties","initStyle",dom,["min-width",min]);
                G.call("domkit.Properties","initStyle",dom,["max-width",max]);
            }
            riftCaption=showRift;
        }
        if (!showRift && !(enabled&&G.isA(activity,"st.activity.Dungeon"))) return nativeValue;
        // Rifts can also be left while dead, even if the encounter is still active.
        // A missing hero must never expose a stale leave button.
        var hero=G.field(player,"hero");
        return hero!=null && (G.field(hero,"isInCombat")==false
            || (showRift && G.call("ent.GameObject","isDead",hero)==true));
    }

    public static function clear():Void {
        var owned = ownsButton ? button : null;
        ownsButton = false;
        hud = null;
        button = null;
        nativeCaption="";riftCaption=false;
        if (owned != null && G.field(owned, "parent") != null)
            G.call("h2d.Object", "remove", owned);
    }

    public static function reportError(error:Dynamic):Void {
        if (reportedError) return;
        reportedError = true;
        trace("[More Settings] Leave instance button: " + Std.string(error));
    }
}
