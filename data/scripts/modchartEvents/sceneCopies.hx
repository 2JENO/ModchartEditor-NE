import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UIDropDown;
import funkin.backend.system.Conductor;

var shapeList = ["Rectangle", "Circle", "Diamond", "Triangle", "Hexagon"];
var layoutList = ["Grid", "X Corners", "Diagonal"];

function shapeIndex(shape:String) {
	var index = shapeList.indexOf(shape);
	return index < 0 ? 0 : index;
}

function createEventGame(typeID, node, itemIndex) {
	return {
		"type": typeID,
		"step": Std.parseFloat(node.get("step")),
		"columns": Std.parseInt(node.get("columns")),
		"rows": Std.parseInt(node.get("rows")),
		"shape": node.get("shape"),
		"scale": Std.parseFloat(node.get("scale")),
		"mirror": node.get("mirror") == "true",
		"time": Std.parseFloat(node.get("time")),
		"hold": node.exists("hold") ? Std.parseFloat(node.get("hold")) : Std.parseFloat(node.get("time")),
		"returnTime": node.exists("returnTime") ? Std.parseFloat(node.get("returnTime")) : Std.parseFloat(node.get("time")),
		"layout": node.exists("layout") ? node.get("layout") : "Grid",
		"rotation": node.exists("rotation") ? Std.parseFloat(node.get("rotation")) : 0,
		"pulse": node.exists("pulse") ? Std.parseFloat(node.get("pulse")) : 0,
		"ease": CoolUtil.flxeaseFromString(node.get("ease"), ""),
		"initialized": false
	};
}

function getItemNameFromXML(node) {
	return "Scene Copies";
}

function updateEventGame(currentStep, event) {
	var hasNextEvent = event.nextEventStep != null;
	if (hasNextEvent && currentStep >= event.nextEventStep)
		return true;

	if (!event.initialized) {
		var current = getModchartSceneCopies();
		event.startColumns = current.columns;
		event.startRows = current.rows;
		event.startScale = current.scale;
		event.startProgress = current.active ? current.progress : 0;
		event.startRotation = current.rotation;
		event.initialized = true;
	}

	var transitionDuration = Math.max(0, event.time);
	var transitionProgress = transitionDuration <= 0 ? 1 : FlxMath.bound((currentStep - event.step) / transitionDuration, 0, 1);
	var returnStart = event.step + transitionDuration + Math.max(0, event.hold);
	if (!hasNextEvent && FlxG.sound.music != null && FlxG.sound.music.length > 0) {
		var songEndStep = Conductor.getTimeInSteps(FlxG.sound.music.length);
		returnStart = Math.max(event.step + transitionDuration,
			Math.min(returnStart, songEndStep - Math.max(0, event.returnTime)));
	}
	var returning = !hasNextEvent && currentStep >= returnStart;
	var returnProgress = event.returnTime <= 0
		? (currentStep >= returnStart ? 1 : 0)
		: FlxMath.bound((currentStep - returnStart) / event.returnTime, 0, 1);
	var amount = returning ? 1 - event.ease(returnProgress) : event.ease(transitionProgress);
	var pulseScale = 1 + event.pulse * Math.sin((currentStep - event.step) * 1.57079632679) * amount;
	var columns = returning
		? FlxMath.lerp(1, event.columns, amount)
		: FlxMath.lerp(event.startColumns, event.columns, amount);
	var rows = returning
		? FlxMath.lerp(1, event.rows, amount)
		: FlxMath.lerp(event.startRows, event.rows, amount);
	var scale = returning
		? FlxMath.lerp(1, event.scale, amount)
		: FlxMath.lerp(event.startScale, event.scale, amount);
	var rotation = returning
		? FlxMath.lerp(0, event.rotation, amount)
		: FlxMath.lerp(event.startRotation, event.rotation, amount);
	var progress = returning
		? amount
		: FlxMath.lerp(event.startProgress, 1, amount);

	setModchartSceneCopies(
		columns,
		rows,
		event.shape,
		scale * pulseScale,
		event.mirror,
		event.layout,
		progress,
		rotation
	);

	if (hasNextEvent) return false;
	var finished = currentStep >= returnStart + Math.max(0, event.returnTime);
	if (!finished) return false;
	restoreModchartSceneCopies();
	return true;
}

function createEventEditor(name, step, item) {
	return {
		"type": "sceneCopies",
		"step": step,
		"columns": 2,
		"rows": 1,
		"shape": "Rectangle",
		"scale": 0.9,
		"mirror": false,
		"layout": "Grid",
		"rotation": 0,
		"pulse": 0,
		"time": 8,
		"hold": 8,
		"returnTime": 8,
		"ease": "cubeInOut",
		"initialized": false
	};
}

function updateEventEditor(currentStep, event, item) {
	var progress = event.time <= 0 ? 1 : FlxMath.bound((currentStep - event.step) / event.time, 0, 1);
	var easeFunc:Float->Float = CoolUtil.flxeaseFromString(event.ease, "");
	var returnStart = event.step + Math.max(0, event.time) + Math.max(0, event.hold);
	var returnProgress = event.returnTime <= 0
		? (currentStep >= returnStart ? 1 : 0)
		: FlxMath.bound((currentStep - returnStart) / event.returnTime, 0, 1);
	var amount = currentStep < returnStart ? easeFunc(progress) : 1 - easeFunc(returnProgress);
	item.currentValue = FlxMath.lerp(1, event.scale, amount);
}

function copyEventEditor(event) {
	return {
		"type": event.type,
		"step": event.step,
		"columns": event.columns,
		"rows": event.rows,
		"shape": event.shape,
		"scale": event.scale,
		"mirror": event.mirror,
		"layout": event.layout,
		"rotation": event.rotation,
		"pulse": event.pulse,
		"time": event.time,
		"hold": event.hold,
		"returnTime": event.returnTime,
		"ease": event.ease,
		"initialized": false
	};
}

function eventFromXMLEditor(node) {
	return {
		"type": node.get("type"),
		"step": Std.parseFloat(node.get("step")),
		"columns": Std.parseInt(node.get("columns")),
		"rows": Std.parseInt(node.get("rows")),
		"shape": node.get("shape"),
		"scale": Std.parseFloat(node.get("scale")),
		"mirror": node.get("mirror") == "true",
		"layout": node.exists("layout") ? node.get("layout") : "Grid",
		"rotation": node.exists("rotation") ? Std.parseFloat(node.get("rotation")) : 0,
		"pulse": node.exists("pulse") ? Std.parseFloat(node.get("pulse")) : 0,
		"time": Std.parseFloat(node.get("time")),
		"hold": node.exists("hold") ? Std.parseFloat(node.get("hold")) : Std.parseFloat(node.get("time")),
		"returnTime": node.exists("returnTime") ? Std.parseFloat(node.get("returnTime")) : Std.parseFloat(node.get("time")),
		"ease": node.get("ease"),
		"initialized": false
	};
}

function eventToXMLEditor(node, event) {
	node.set("columns", event.columns);
	node.set("rows", event.rows);
	node.set("shape", event.shape);
	node.set("scale", event.scale);
	node.set("mirror", event.mirror ? "true" : "false");
	node.set("layout", event.layout);
	node.set("rotation", event.rotation);
	node.set("pulse", event.pulse);
	node.set("time", event.time);
	node.set("hold", event.hold);
	node.set("returnTime", event.returnTime);
	node.set("ease", event.ease);
}

function getItemName(event) {
	return "Scene Copies";
}

function getDisplayName(event) {
	return "Scene Copies / Shape";
}

function getEventWindowWidth() {
	return 720;
}

function getEventWindowHeight() {
	return 560;
}

function setupEventWindow(event, propertyMap, windowData) {
	windowData.state.add(new UIText(windowData.curX, windowData.curY, 0, getDisplayName(event), 24));
	windowData.curY += 48;

	var baseX = windowData.windowSpr.x + 20;
	var rowY = windowData.curY;
	windowData.curX = baseX + 65;
	windowData.addStepper("columns", "Windows across", event.columns, 1, 1);
	windowData.curX = baseX + 360;
	windowData.curY = rowY;
	windowData.addStepper("rows", "Windows down", event.rows, 1, 1);

	rowY += 78;
	windowData.curX = baseX + 65;
	windowData.curY = rowY;
	windowData.addStepper("scale", "Window size", event.scale, 0.05, 0.25);
	windowData.curX = baseX + 360;
	windowData.curY = rowY;
	windowData.addStepper("time", "Transition (steps)", event.time, 1, 4);

	rowY += 78;
	windowData.curX = baseX + 65;
	windowData.curY = rowY;
	windowData.addStepper("hold", "Hold effect (steps)", event.hold, 1, 4);
	windowData.curX = baseX + 360;
	windowData.curY = rowY;
	windowData.addStepper("returnTime", "Return (steps)", event.returnTime, 1, 4);

	rowY += 78;
	var shapeText = new UIText(baseX + 65, rowY, 0, "Shape");
	windowData.state.add(shapeText);
	var shapeDropdown = new UIDropDown(baseX + 360, rowY, 240, 32, shapeList, shapeIndex(event.shape));
	propertyMap.set("shape", shapeDropdown);
	windowData.state.add(shapeDropdown);
	windowData.curX = baseX + 65;
	windowData.curY = rowY + 40;
	windowData.addCheckbox("mirror", "Mirror alternating windows", event.mirror);

	rowY += 82;
	windowData.curX = baseX + 65;
	windowData.curY = rowY;
	windowData.addStepper("rotation", "Copy rotation (degrees)", event.rotation, 5, 45);
	var layoutText = new UIText(baseX + 360, rowY, 0, "Layout");
	windowData.state.add(layoutText);
	var layoutDropdown = new UIDropDown(baseX + 360, rowY + 28, 240, 32, layoutList, layoutList.indexOf(event.layout));
	propertyMap.set("layout", layoutDropdown);
	windowData.state.add(layoutDropdown);

	rowY += 78;
	windowData.curX = baseX + 65;
	windowData.curY = rowY;
	windowData.addStepper("pulse", "Pulse (0-0.5)", event.pulse, 0.05, 0.1);
	var easeText = new UIText(baseX + 360, rowY, 0, "Easing");
	windowData.state.add(easeText);
	var easeDropdown = new UIDropDown(baseX + 360, rowY + 28, 240, 32, easeList, easeList.indexOf(event.ease));
	propertyMap.set("ease", easeDropdown);
	windowData.state.add(easeDropdown);
}

function saveEventWindow(event, propertyMap) {
	for (name in ["columns", "rows", "scale", "time", "hold", "returnTime", "rotation", "pulse"]) {
		var stepper = propertyMap.get(name);
		stepper.__onChange(stepper.label.text);
	}
	event.columns = Std.int(FlxMath.bound(propertyMap.get("columns").value, 1, 4));
	event.rows = Std.int(FlxMath.bound(propertyMap.get("rows").value, 1, 4));
	event.scale = FlxMath.bound(propertyMap.get("scale").value, 0.1, 1);
	event.time = Math.max(0, propertyMap.get("time").value);
	event.hold = Math.max(0, propertyMap.get("hold").value);
	event.returnTime = Math.max(0, propertyMap.get("returnTime").value);
	event.rotation = FlxMath.bound(propertyMap.get("rotation").value, -360, 360);
	event.pulse = FlxMath.bound(propertyMap.get("pulse").value, 0, 0.5);
	event.shape = shapeList[propertyMap.get("shape").index];
	event.layout = layoutList[propertyMap.get("layout").index];
	event.mirror = propertyMap.get("mirror").checked;
	event.ease = easeList[propertyMap.get("ease").index];
}
