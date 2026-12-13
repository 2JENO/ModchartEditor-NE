import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UITextBox;
import funkin.ui.components.codename.UIDropDown;

function createEventGame(typeID, node, itemIndex) {
	return {
		"type": typeID,
		"step": Std.parseFloat(node.get("step")),
		"itemIndex": itemIndex,
		"text": node.get("text"),
		"visible": node.get("visible") == "true",
		"value": node.get("visible") == "true" ? 1 : 0,
		"x": Std.parseFloat(node.get("x")),
		"y": Std.parseFloat(node.get("y")),
		"size": Std.parseFloat(node.get("size")),
		"color": node.get("color"),
		"time": Std.parseFloat(node.get("time")),
		"ease": CoolUtil.flxeaseFromString(node.get("ease"), "")
	};
}

function getItemNameFromXML(node) {
	return "Modchart Text";
}

function updateEventGame(currentStep, event) {
	var progress = event.time <= 0 ? 1 : Math.min(1, (currentStep - event.step) / event.time);
	var easedProgress = event.ease(progress);
	var alpha = event.visible ? easedProgress : 1 - easedProgress;
	alpha = FlxMath.bound(alpha, 0, 1);
	setModchartText(event.text, event.x, event.y, event.size, event.color, alpha, event.visible || progress < 1);
	return progress >= 1;
}

function createEventEditor(name, step, item) {
	return {
		"type": "modchartText",
		"step": step,
		"text": "Your text",
		"visible": true,
		"value": 1,
		"x": 100,
		"y": 100,
		"size": 48,
		"color": "#FFFFFF",
		"time": 4,
		"ease": "cubeOut"
	};
}

function updateEventEditor(currentStep, event, item) {
	if (event.time > 0 && currentStep < event.step + event.time) {
		var progress = (currentStep - event.step) / event.time;
		var easeFunc:Float->Float = CoolUtil.flxeaseFromString(event.ease, "");
		var easedProgress = easeFunc(progress);
		var alpha = event.visible ? easedProgress : 1 - easedProgress;
		item.currentValue = FlxMath.bound(alpha, 0, 1);
	} else {
		item.currentValue = event.visible ? 1 : 0;
	}
}

function copyEventEditor(event) {
	return {
		"type": event.type,
		"step": event.step,
		"text": event.text,
		"visible": event.visible,
		"value": event.visible ? 1 : 0,
		"x": event.x,
		"y": event.y,
		"size": event.size,
		"color": event.color,
		"time": event.time,
		"ease": event.ease
	};
}

function eventFromXMLEditor(node) {
	return {
		"type": node.get("type"),
		"step": Std.parseFloat(node.get("step")),
		"text": node.get("text"),
		"visible": node.get("visible") == "true",
		"value": node.get("visible") == "true" ? 1 : 0,
		"x": Std.parseFloat(node.get("x")),
		"y": Std.parseFloat(node.get("y")),
		"size": Std.parseFloat(node.get("size")),
		"color": node.get("color"),
		"time": Std.parseFloat(node.get("time")),
		"ease": node.get("ease")
	};
}

function eventToXMLEditor(node, event) {
	node.set("text", event.text);
	node.set("visible", event.visible ? "true" : "false");
	node.set("x", event.x);
	node.set("y", event.y);
	node.set("size", event.size);
	node.set("color", event.color);
	node.set("time", event.time);
	node.set("ease", event.ease);
}

function getItemName(event) {
	return "Modchart Text";
}

function getDisplayName(event) {
	return "Modchart Text";
}

function getEventWindowWidth() {
	return 760;
}

function getEventWindowHeight() {
	return 540;
}

function setupEventWindow(event, propertyMap, windowData) {
	windowData.state.add(new UIText(windowData.curX, windowData.curY, 0, "Text", 18));
	windowData.curY += 26;
	var textBox = new UITextBox(windowData.curX, windowData.curY, event.text, windowData.windowSpr.bWidth - 40);
	propertyMap.set("text", textBox);
	windowData.state.add(textBox);

	windowData.curY += 44;
	windowData.addCheckbox("visible", "Show text (unchecked hides it)", event.visible);

	var rowY = windowData.curY + 34;
	windowData.addStepper("x", "X", event.x, 10, 100);
	windowData.curX += 300;
	windowData.curY = rowY - 34;
	windowData.addStepper("y", "Y", event.y, 10, 100);
	windowData.curX = windowData.windowSpr.x + 20;
	windowData.curY = rowY + 44;
	windowData.addStepper("size", "Size", event.size, 1, 10);

	windowData.curX += 300;
	windowData.curY = rowY + 44;
	windowData.addStepper("time", "Duration (steps)", event.time, 1, 4);

	windowData.curX = windowData.windowSpr.x + 20;
	windowData.curY = rowY + 142;
	windowData.state.add(new UIText(windowData.curX, windowData.curY, 0, "Color (e.g. #FFFFFF)", 15));
	windowData.curY += 24;
	var colorBox = new UITextBox(windowData.curX, windowData.curY, event.color, 160);
	propertyMap.set("color", colorBox);
	windowData.state.add(colorBox);

	var dropdown = new UIDropDown(windowData.windowSpr.x + 230, windowData.curY, 300, 32, easeList, easeList.indexOf(event.ease));
	propertyMap.set("ease", dropdown);
	windowData.state.add(dropdown);
}

function saveEventWindow(event, propertyMap) {
	for (name in ["x", "y", "size", "time"]) {
		var stepper = propertyMap.get(name);
		stepper.__onChange(stepper.label.text);
	}
	event.text = propertyMap.get("text").label.text;
	event.visible = propertyMap.get("visible").checked;
	event.value = event.visible ? 1 : 0;
	event.x = propertyMap.get("x").value;
	event.y = propertyMap.get("y").value;
	event.size = propertyMap.get("size").value;
	event.time = propertyMap.get("time").value;
	event.color = propertyMap.get("color").label.text;
	event.ease = easeList[propertyMap.get("ease").index];
}
