import funkin.ui.components.codename.UISprite;
import funkin.ui.components.codename.UISliceSprite;
import flixel.math.FlxMath;
import openfl.ui.MouseCursor;

class UIScrollBarHorizontal {
	public var spr:UISprite;
	public var length:Float;
	public var start:Float;
	public var size:Float;

	public var thumb:UISliceSprite;
	public var thumbIcon:FlxSprite;

	public var value:Float;

	public var onChange:Float->Void;

	public function new() {
		spr = new UISprite();
		spr.loadGraphic(Paths.image("editors/ui/scrollbarhorizontal-bg"));
		spr.alpha = 0.5;
		spr.updateHitbox();
	}

	public function newnew(X:Float, Y:Float, Length:Float, Start:Float, Size:Float, w:Int, h:Int) {
		spr.x = X;
		spr.y = Y;
		spr.scale.x = w;
		spr.updateHitbox();
		start = Start;
		size = Size;
		length = Length;

		thumb = new UISliceSprite(0, 0, w, h, 'editors/ui/scrollbar');
		thumb.cursor = MouseCursor.BUTTON;
		spr.members.push(thumb);

		thumbIcon = new FlxSprite(0, 0);
		thumbIcon.loadGraphic(Paths.image('editors/ui/scrollbar-icon'));
		spr.members.push(thumbIcon);
	}

	public function update(elapsed:Float) {
		var lastHovered = spr.hovered;
		var lastHoveredThumb = thumb != null ? thumb.hovered : false;

		thumb.y = spr.y;
		thumb.x = spr.x + FlxMath.remapToRange(start, -(size/2), length + size, 0, spr.width);
		thumb.cameras = spr.cameras;
		thumb.bWidth = Std.int(FlxMath.remapToRange(size, -(size/2), length + size, 0, spr.width));

		thumbIcon.y = thumb.y;
		thumbIcon.x = thumb.x + Std.int((thumb.bWidth - thumbIcon.width) / 2);
		thumbIcon.cameras = spr.cameras;
		thumbIcon.alpha = thumb.bWidth > 30 ? 1 : 0;

		if ((lastHovered || lastHoveredThumb) && FlxG.mouse.pressed) {
			thumb.framesOffset = 18;
			var cam = spr.cameras.length > 0 ? spr.cameras[0] : null;
			var mousePos = FlxG.mouse.getScreenPosition(cam, FlxPoint.get());
			var yPos = FlxMath.bound(FlxMath.remapToRange(mousePos.x, spr.x, spr.x + spr.width, -(size/2), length + size), 0, length);
			if (yPos >= 0 && yPos < length) {
				value = yPos;
				if (onChange != null)
					onChange(value);
			}
			mousePos.put();
		} else
			thumb.framesOffset = lastHoveredThumb ? 9 : 0;
	}
}
