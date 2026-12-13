import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UIDropDown;

function createEventGame(typeID, node, itemIndex) {
	return {
		"type": typeID,
		"step": Std.parseFloat(node.get("step")),
		"scale": Std.parseFloat(node.get("scale")),
		"x": Std.parseFloat(node.get("x")),
		"y": Std.parseFloat(node.get("y")),
		"angle": node.exists("angle") ? Std.parseFloat(node.get("angle")) : 0,
		"turns": node.exists("turns") ? Std.parseFloat(node.get("turns")) : 0,
		"time": Std.parseFloat(node.get("time")),
		"recordMouse": node.exists("recordMouse") && node.get("recordMouse") == "true",
		"points": [for (point in node.elementsNamed("Point")) {
			step: Std.parseFloat(point.get("step")),
			x: Std.parseFloat(point.get("x")),
			y: Std.parseFloat(point.get("y")),
			scale: point.exists("scale") ? Std.parseFloat(point.get("scale")) : null
		}],
		"ease": CoolUtil.flxeaseFromString(node.get("ease"), ""),
		"initialized": false
	};
}

function getItemNameFromXML(node) {
	return "Scenario + Arrows";
}

function updateEventGame(currentStep, event) {
	if (event.nextEventStep != null && currentStep >= event.nextEventStep)
		return true;

	if (!event.initialized) {
		var current = getModchartSceneTransform();
		event.startScale = current.scale;
		event.startX = current.x;
		event.startY = current.y;
		event.startAngle = current.angle;
		event.initialized = true;
	}

	var progress = event.time <= 0 ? 1 : Math.min(1, (currentStep - event.step) / event.time);
	var eased = event.ease(progress);
	var position = getRecordedPosition(event, currentStep, event.startX, event.startY, event.startScale);
	setModchartSceneTransform(
		position == null ? FlxMath.lerp(event.startScale, event.scale, eased) : position.scale,
		position == null ? FlxMath.lerp(event.startX, event.x, eased) : position.x,
		position == null ? FlxMath.lerp(event.startY, event.y, eased) : position.y,
		FlxMath.lerp(event.startAngle, event.angle + event.turns * 360, eased)
	);
	return progress >= 1;
}

function getRecordedPosition(event, currentStep, startX, startY, startScale) {
	var points = event.points;
	if (points == null || points.length == 0) return null;
	var easeFunc:Float->Float = Std.isOfType(event.ease, String)
		? CoolUtil.flxeaseFromString(event.ease, "")
		: event.ease;
	var eventEnd = event.step + Math.max(0, event.time);
	if (currentStep >= eventEnd) return {x: event.x, y: event.y, scale: event.scale};

	var first = points[0];
	if (currentStep <= first.step) {
		var duration = first.step - event.step;
		if (duration <= 0) return {x: first.x, y: first.y, scale: first.scale == null ? startScale : first.scale};
		var progress = FlxMath.bound((currentStep - event.step) / duration, 0, 1);
		var eased = easeFunc(progress);
		return {
			x: FlxMath.lerp(startX, first.x, eased),
			y: FlxMath.lerp(startY, first.y, eased),
			scale: FlxMath.lerp(startScale, first.scale == null ? event.scale : first.scale, eased)
		};
	}

	for (i in 1...points.length) {
		var previous = points[i - 1];
		var point = points[i];
		if (currentStep > point.step) continue;

		var duration = point.step - previous.step;
		var progress = duration <= 0 ? 1 : FlxMath.bound((currentStep - previous.step) / duration, 0, 1);
		var eased = easeFunc(progress);
		return {
			x: FlxMath.lerp(previous.x, point.x, eased),
			y: FlxMath.lerp(previous.y, point.y, eased),
			scale: FlxMath.lerp(previous.scale == null ? event.scale : previous.scale,
				point.scale == null ? event.scale : point.scale, eased)
		};
	}

	var last = points[points.length - 1];
	var remaining = eventEnd - last.step;
	var progress = remaining <= 0 ? 1 : FlxMath.bound((currentStep - last.step) / remaining, 0, 1);
	var eased = easeFunc(progress);
	return {
		x: FlxMath.lerp(last.x, event.x, eased),
		y: FlxMath.lerp(last.y, event.y, eased),
		scale: FlxMath.lerp(last.scale == null ? event.scale : last.scale, event.scale, eased)
	};
}

function createEventEditor(name, step, item) {
	return {
		"type": "sceneTransform",
		"step": step,
		"scale": item.currentValue,
		"x": 0,
		"y": 0,
		"angle": 0,
		"turns": 0,
		"recordMouse": false,
		"recordingMouse": false,
		"points": [],
		"time": 8,
		"ease": "cubeInOut",
		"initialized": false
	};
}

function updateEventEditor(currentStep, event, item) {
	var progress = event.time <= 0 ? 1 : FlxMath.bound((currentStep - event.step) / event.time, 0, 1);
	var easeFunc:Float->Float = CoolUtil.flxeaseFromString(event.ease, "");
	var eased = easeFunc(progress);
	item.currentValue = FlxMath.lerp(1, event.scale, eased);
}

function copyEventEditor(event) {
	return {
		"type": event.type,
		"step": event.step,
		"scale": event.scale,
		"x": event.x,
		"y": event.y,
		"angle": event.angle,
		"turns": event.turns,
		"recordMouse": event.recordMouse,
		"points": event.points == null ? [] : event.points.copy(),
		"time": event.time,
		"ease": event.ease,
		"initialized": false
	};
}

function eventFromXMLEditor(node) {
	return {
		"type": node.get("type"),
		"step": Std.parseFloat(node.get("step")),
		"scale": Std.parseFloat(node.get("scale")),
		"x": Std.parseFloat(node.get("x")),
		"y": Std.parseFloat(node.get("y")),
		"angle": node.exists("angle") ? Std.parseFloat(node.get("angle")) : 0,
		"turns": node.exists("turns") ? Std.parseFloat(node.get("turns")) : 0,
		"recordMouse": node.exists("recordMouse") && node.get("recordMouse") == "true",
		"points": [for (point in node.elementsNamed("Point")) {
			step: Std.parseFloat(point.get("step")),
			x: Std.parseFloat(point.get("x")),
			y: Std.parseFloat(point.get("y")),
			scale: point.exists("scale") ? Std.parseFloat(point.get("scale")) : null
		}],
		"time": Std.parseFloat(node.get("time")),
		"ease": node.get("ease"),
		"initialized": false
	};
}

function eventToXMLEditor(node, event) {
	node.set("scale", event.scale);
	node.set("x", event.x);
	node.set("y", event.y);
	node.set("angle", event.angle);
	node.set("turns", event.turns);
	node.set("time", event.time);
	node.set("recordMouse", event.recordMouse ? "true" : "false");
	node.set("ease", event.ease);
	if (event.points != null) {
		for (point in event.points) {
			var pointNode = Xml.createElement("Point");
			pointNode.set("step", point.step);
			pointNode.set("x", point.x);
			pointNode.set("y", point.y);
			if (point.scale != null) pointNode.set("scale", point.scale);
			node.addChild(pointNode);
		}
	}
}

function getItemName(event) {
	return "Scenario + Arrows";
}

function getDisplayName(event) {
	return "Move Whole Shader Output";
}

function getEventWindowWidth() {
	return 620;
}

function getEventWindowHeight() {
	return 520;
}

function setupEventWindow(event, propertyMap, windowData) {
	windowData.state.add(new UIText(windowData.curX, windowData.curY, 0, getDisplayName(event), 24));
	windowData.curY += 44;

	var baseX = windowData.windowSpr.x + 20;
	var rowY = windowData.curY;
	windowData.curX = baseX + 64;
	windowData.addStepper("scale", "Shader output size", event.scale, 0.05, 0.25);
	windowData.curX = baseX + 340;
	windowData.curY = rowY;
	windowData.addStepper("angle", "Whole game rotation (degrees)", event.angle, 5, 45);

	rowY += 86;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("x", "Move whole preview X (pixels)", event.x, 10, 100);
	windowData.curX = baseX + 340;
	windowData.curY = rowY;
	windowData.addStepper("y", "Move whole preview Y (pixels)", event.y, 10, 100);

	rowY += 86;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("time", "Duration (steps)", event.time, 1, 4);
	windowData.curX = baseX + 340;
	windowData.curY = rowY;
	windowData.addStepper("turns", "Extra turns (+/-)", event.turns, 1, 1);

	var easeY = rowY + 78;
	var dropdown = new UIDropDown(baseX + 340, easeY, 240, 32, easeList, easeList.indexOf(event.ease));
	propertyMap.set("ease", dropdown);
	windowData.state.add(dropdown);

	windowData.curX = baseX + 64;
	windowData.curY = easeY + 42;
	windowData.addCheckbox("recordMouse", "Record preview movement while the song plays", event.recordMouse);
}

function saveEventWindow(event, propertyMap) {
	for (name in ["scale", "x", "y", "angle", "turns", "time"]) {
		var stepper = propertyMap.get(name);
		stepper.__onChange(stepper.label.text);
	}
	event.scale = FlxMath.bound(propertyMap.get("scale").value, 0.1, 3);
	event.x = propertyMap.get("x").value;
	event.y = propertyMap.get("y").value;
	event.angle = propertyMap.get("angle").value;
	event.turns = FlxMath.bound(propertyMap.get("turns").value, -10, 10);
	event.time = propertyMap.get("time").value;
	event.recordMouse = propertyMap.get("recordMouse").checked;
	event.ease = easeList[propertyMap.get("ease").index];
}
