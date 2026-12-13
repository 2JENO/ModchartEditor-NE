import funkin.ui.components.codename.UISprite;
var shaderEaseList = [
	"linear",

	"quadIn",
	"quadOut",
	"quadInOut",

	"cubeIn",
	"cubeOut",
	"cubeInOut",

	"quartIn",
	"quartOut",
	"quartInOut",

	"quintIn",
	"quintOut",
	"quintInOut",

	"smoothStepIn",
	"smoothStepOut",
	"smoothStepInOut",

	"smootherStepIn",
	"smootherStepOut",
	"smootherStepInOut",

	"sineIn",
	"sineOut",
	"sineInOut",

	"bounceIn",
	"bounceOut",
	"bounceInOut",

	"circIn",
	"circOut",
	"circInOut",

	"expoIn",
	"expoOut",
	"expoInOut",

	"backIn",
	"backOut",
	"backInOut",

	"elasticIn",
	"elasticOut",
	"elasticInOut",
];

class ModchartTimelineEventRenderer extends funkin.ui.components.codename.UISprite {
	public var currentStep:Float = 0;
	public var stepWidth:Float = 20;
	public var rowHeight:Float = 20;
	public var timelineScrollY:Float = 0;

	public var events = [];
	public var timelineItems:Array<Dynamic> = [];
	public var transitionBar:Dynamic;
	public var returnBar:Dynamic;

	public function getVarForEachAdd(e:Dynamic) {
		return e.step + (e.time != null ? e.time : 0);
	}
		
	public function getVarForEachRemove(e:Dynamic) {
		return e.step - (e.time != null ? e.time : 0);
	}

	public function getVisibleEventStartIndex() {
		return SortedArrayUtil.binarySearch(events, currentStep-1, getVarForEachAdd);
	}
	public function getVisibleEventEndIndex() {
		return SortedArrayUtil.binarySearch(events, currentStep+((1280-250)/stepWidth), getVarForEachRemove);
	}

	public var easeSpritesUp = [];
	public var easeSpritesDown = [];

	public var arrows = [];
	public var arrowsSelected = [];

	public function new() {
		super();

		for (a in 0...4) {
			var arr = new UISprite(0, 0);
			arr.loadGraphic(Paths.image('editors/charter/note'), true, 157, 154);
			arr.animation.add("note", [for(i in 0...arr.frames.frames.length) i], 0, true);
			arr.animation.play("note");
			arr.setGraphicSize(20,20);
			arr.updateHitbox();
			arr.animation.curAnim.curFrame = a;
			arrows.push(arr);

			var arrS = new UISprite(0, 0);
			arrS.loadGraphic(Paths.image('editors/charter/note'), true, 157, 154);
			arrS.animation.add("note", [for(i in 0...arrS.frames.frames.length) i], 0, true);
			arrS.animation.play("note");
			arrS.setGraphicSize(20,20);
			arrS.updateHitbox();
			arrS.animation.curAnim.curFrame = a;
			arrowsSelected.push(arrS);

			if (a == 1) {
				arr.flipY = true;
				arrS.flipY = true;
			}

			arrS.colorTransform.redMultiplier = arrS.colorTransform.greenMultiplier = arrS.colorTransform.blueMultiplier = 0.75;
			arrS.colorTransform.redOffset = arrS.colorTransform.greenOffset = 96;
			arrS.colorTransform.blueOffset = 168;
		}

		for (i => ease in shaderEaseList) {
			var up = new UISprite(0, 0);
			up.makeSolid(1, 1, -1);
			up.shader = new CustomShader("ease");
			up.shader.easeType = i;
			up.shader.flip = 1;
			easeSpritesUp.push(up);

			var down = new UISprite(20, 10);
			down.makeSolid(1, 1, -1);
			down.shader = new CustomShader("ease");
			down.shader.easeType = i;
			down.shader.flip = 0;
			easeSpritesDown.push(down);
		}

		transitionBar = new UISprite(0, 0);
		transitionBar.makeSolid(1, 1, 0xFF36D9FF);
		transitionBar.alpha = 0.9;

		returnBar = new UISprite(0, 0);
		returnBar.makeSolid(1, 1, 0xFFFF9B45);
		returnBar.alpha = 0.9;
	}

	function drawTransitionBar(sprite:Dynamic, startStep:Float, duration:Float, rowY:Float) {
		if (duration <= 0) return;
		sprite.x = startStep * stepWidth;
		sprite.y = rowY + rowHeight - 3;
		sprite.scale.set(duration * stepWidth, 2);
		sprite.updateHitbox();
		sprite.cameras = cameras;
		sprite.draw();
	}

	override public function draw() {

		var begin = getVisibleEventStartIndex();
		var end = getVisibleEventEndIndex();

		var minTimelineIndex = Math.floor(timelineScrollY / rowHeight) - 1;
		var maxTimelineIndex = minTimelineIndex + Math.ceil(320 / rowHeight) + 1;

		for(i in begin...end) {
			var e = events[i];

			if (e.timelineIndex >= minTimelineIndex && e.timelineIndex < maxTimelineIndex) {
				var arrowIndex = 0;
				var itemType = e.timelineIndex >= 0 && e.timelineIndex < timelineItems.length
					? timelineItems[e.timelineIndex].type
					: "";

				x = e.step * stepWidth;
				y = e.timelineIndex * rowHeight;

				if (e.time != null && e.time > 0) {
					var sus = (e.value > e.lastValue ? easeSpritesUp[e.easeIndex] : easeSpritesDown[e.easeIndex]);
					arrowIndex = e.value > e.lastValue ? 2 : 1;
					sus.x = this.x;
					sus.y = this.y;
					sus.scale.set((e.time*stepWidth), rowHeight);
					sus.updateHitbox();
					sus.cameras = this.cameras;
					sus.draw();
				}

				if (itemType == "sceneTransform" || itemType == "sceneCopies") {
					drawTransitionBar(transitionBar, e.step, e.time, y);
					if (itemType == "sceneCopies" && e.returnTime > 0) {
						var hasNextCopiesEvent = false;
						for (nextIndex in (i + 1)...events.length) {
							if (events[nextIndex].timelineIndex == e.timelineIndex) {
								hasNextCopiesEvent = true;
								break;
							}
						}
						if (!hasNextCopiesEvent) {
							var returnStart = e.step + Math.max(0, e.time) + Math.max(0, e.hold);
							drawTransitionBar(returnBar, returnStart, e.returnTime, y);
						}
					}
				}

				var arrow = e.selected ? arrowsSelected[arrowIndex] : arrows[arrowIndex];
				arrow.x = this.x;
				arrow.y = this.y;
				arrow.cameras = this.cameras;
				arrow.draw();
			}
		}
	}
}