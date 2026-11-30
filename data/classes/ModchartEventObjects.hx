import funkin.ui.components.codename.UISprite;
import funkin.ui.MusicBeatGroup;
import openfl.ui.MouseCursor;

class EventObject extends UISprite {
	public var sustainSpr:UISprite;

	public var selected:Bool = false;

	public var event:Dynamic;

	public function new(e:Dynamic) {
		super();

		event = e;

		antialiasing = true; ID = -1;
		loadGraphic(Paths.image('editors/charter/note'), true, 157, 154);
		animation.add("note", [for(i in 0...frames.frames.length) i], 0, true);
		animation.play("note");
		setGraphicSize(20,20);
		updateHitbox();

		sustainSpr = new UISprite(20, 10);
		sustainSpr.makeSolid(1, 1, -1);
		sustainSpr.scale.set(0, 10);
		members.push(sustainSpr);

		cursor = MouseCursor.BUTTON;
		moves = false;
		updateEvent();
	}

	public function updateEvent() {
		sustainSpr.scale.set(0,0);
		if (event.type == "tweenShaderProperty" || event.type == "tweenModifierValue") {
			sustainSpr.scale.set((event.time*20)-10, 5);
			sustainSpr.updateHitbox();
			sustainSpr.cameras = this.cameras;
			sustainSpr.x = x + 10;
			sustainSpr.y = y + 7.5;
			if (event.value > event.lastValue) {
				animation.curAnim.curFrame = 2;
				angle = 0;
			} else {
				animation.curAnim.curFrame = 1;
				angle = -180;
			}
		} else {
			angle = -90;
		}

		colorTransform.redMultiplier = colorTransform.greenMultiplier = colorTransform.blueMultiplier = selected ? 0.75 : 1;
		colorTransform.redOffset = colorTransform.greenOffset = selected ? 96 : 0;
		colorTransform.blueOffset = selected ? 168 : 0;
	}
}

class EventGroup extends MusicBeatGroup {
	public function getVarForEachAdd(n:Dynamic) {
		if (n == null || n.event == null) return 0;
		return n.event.step + (n.event.time != null ? n.event.time : 0);
	}

	public function getVarForEachRemove(n:Dynamic) {
		if (n == null || n.event == null) return 0;
		return n.event.step - (n.event.time != null ? n.event.time : 0);
	}

	public function getVar(n:Dynamic) {
		if (n == null || n.event == null) return 0;
		return n.event.step;
	}

	public function getVisibleStartIndex() {
		return SortedArrayUtil.binarySearch(members, conductorPos-1, getVarForEachAdd);
	}
	public function getVisibleEndIndex() {
		return SortedArrayUtil.binarySearch(members, conductorPos+((1280-250)/20), getVarForEachRemove);
	}

	public function addSorted(e:Dynamic) {
		SortedArrayUtil.addSorted(members, e, getVar);
		return e;
	}

	var enableDebug:Bool = false;

	public var conductorPos:Float = 0;
	public static var __eventErrLogged:Bool = false;
	public function _update(elapsed:Float):Void {
		var begin = SortedArrayUtil.binarySearch(members, conductorPos-1, getVarForEachAdd);
		var end = SortedArrayUtil.binarySearch(members, conductorPos+((1280-250)/20), getVarForEachRemove);

		for(i in begin...end) {
			var sprite = members[i];
			if (sprite == null) continue;
			try {
				sprite.update(elapsed);
			} catch (e:Dynamic) {
				if (!enableDebug) return;
				if (!__eventErrLogged) {
					__eventErrLogged = true;
					var f = sys.io.File.append("modchart_restore_debug.txt");
					f.writeString("event update error: " + e + "\n");
					f.close();
				}
			}
		}
	}
	public function _draw():Void {
		var begin = SortedArrayUtil.binarySearch(members, conductorPos-1, getVarForEachAdd);
		var end = SortedArrayUtil.binarySearch(members, conductorPos+((1280-250)/20), getVarForEachRemove);

		for(i in begin...end) {
			var sprite = members[i];
			if (sprite == null) continue;
			try {
				sprite.cameras = this.cameras;
				sprite.draw();
			} catch (e:Dynamic) {
				if (!__eventErrLogged) {
					__eventErrLogged = true;
					var f = sys.io.File.append("modchart_restore_debug.txt");
					f.writeString("event draw error: " + e
						+ " cls=" + Type.getClassName(Type.getClass(sprite))
						+ " cams=" + (sprite.cameras == null ? "null" : Std.string(sprite.cameras.length))
						+ " ev=" + (sprite.event == null ? "null" : Std.string(sprite.event.type))
						+ " groupCams=" + (this.cameras == null ? "null" : Std.string(this.cameras.length)) + "\n");
					f.close();
				}
			}
		}
	}
}

class EventGroupContainer extends FlxSprite {
	public var eventGroup:EventGroup = null;

	// 커스텀 클래스 그룹의 update/draw override가 안 먹히는 문제를 피하기 위한 래퍼
	override public function update(elapsed) {
		if (eventGroup != null) eventGroup._update(elapsed);
	}
	override public function draw() {
		if (eventGroup != null) eventGroup._draw();
	}
}
