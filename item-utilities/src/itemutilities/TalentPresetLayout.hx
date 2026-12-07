package itemutilities;

class TalentPresetLayout {
    public static function place(points:OverlayRect, controls:OverlayRect):OverlayRect {
        if (points == null || controls == null || !points.valid() || !controls.valid()) return null;
        var bottom = points.top - 6 * controls.height / 36;
        return new OverlayRect(points.left, bottom - controls.height, points.left + controls.width, bottom);
    }
}
