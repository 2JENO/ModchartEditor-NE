import funkin.ui.components.codename.UISprite;
import funkin.ui.components.codename.UISliceSprite;
import flixel.math.FlxMath;
import openfl.ui.MouseCursor;

class ModchartTimelineHorizontalScrollBar extends UISprite {
	public var timelineLength:Float;
	public var scrollStart:Float;
	public var visibleRange:Float;

	public var thumb:UISliceSprite;
	public var thumbIcon:FlxSprite;

	public var value:Float;

	public var onChange:Float->Void;

	public function new(x:Float, y:Float, timelineLength:Float, scrollStart:Float, visibleRange:Float, barWidth:Int, barHeight:Int) {
		super(x, y);

		loadGraphic(Paths.image("editors/ui/scrollbarhorizontal-bg"));
		scale.x = barWidth;
		alpha = 0.5;
		updateHitbox();
		this.scrollStart = scrollStart;
		this.visibleRange = visibleRange;
		this.timelineLength = timelineLength;
		
		thumb = new UISliceSprite(0, 0, barWidth, barHeight, 'editors/ui/scrollbar');
		thumb.cursor = MouseCursor.BUTTON;
		members.push(thumb);

		thumbIcon = new FlxSprite(0, 0);
		thumbIcon.loadGraphic(Paths.image('editors/ui/scrollbar-icon'));
		members.push(thumbIcon);
	}


	public override function update(elapsed:Float) {
		var lastHovered = hovered;
		var lastHoveredThumb = thumb.hovered;
		super.update(elapsed);
		
		thumb.y = y;
		thumb.x = x + FlxMath.remapToRange(scrollStart, -(visibleRange/2), timelineLength + visibleRange, 0, width);
		thumb.cameras = cameras;
		thumb.bWidth = Std.int(FlxMath.remapToRange(visibleRange, -(visibleRange/2), timelineLength + visibleRange, 0, width));

		thumbIcon.y = thumb.y;
		thumbIcon.x = thumb.x + Std.int((thumb.bWidth - thumbIcon.width) / 2);
		thumbIcon.cameras = cameras;
		thumbIcon.alpha = thumb.bWidth > 30 ? 1 : 0;

		if ((lastHovered || lastHoveredThumb) && FlxG.mouse.pressed) {
			thumb.framesOffset = 18;
			var mousePos = FlxG.mouse.getScreenPosition(__lastDrawCameras[0], FlxPoint.get());
			var scrollPosition = FlxMath.bound(FlxMath.remapToRange(mousePos.x, x, x+width, -(visibleRange/2), timelineLength + visibleRange), 0, timelineLength);
			if (scrollPosition >= 0 && scrollPosition < timelineLength) {
				value = scrollPosition;
				if (onChange != null)
					onChange(value);
			}
			mousePos.put();
		} else
			thumb.framesOffset = lastHoveredThumb ? 9 : 0;
		
	}
}