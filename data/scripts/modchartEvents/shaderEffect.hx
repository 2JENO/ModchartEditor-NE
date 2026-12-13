import funkin.backend.system.Logs;
import funkin.ui.components.codename.UIDropDown;
import funkin.ui.components.codename.UIText;
import haxe.io.Path;

var shaderLayers = ["Stage (Game)", "HUD"];
var availableShaderNames = null;

function getShaderNames() {
	if (availableShaderNames != null) return availableShaderNames.copy();
	var names = [];
	for (path in Paths.getFolderContent("shaders/modcharts/", true, null)) {
		if (Path.extension(path).toLowerCase() != "frag") continue;
		var name = CoolUtil.getFilename(path);
		if (name == "sceneScale" || name == "sceneCopies" || name == "visualiser") continue;
		names.push(name);
	}
	names.sort(Reflect.compare);
	availableShaderNames = names;
	return names.copy();
}

function createEventGame(typeID, node, itemIndex) {
	var shaderName = node.get("shaderName");
	if (shaderName == null || shaderName == "") {
		var shaderNames = getShaderNames();
		if (shaderNames.length > 0) shaderName = shaderNames[0];
	}
	return {
		"type": typeID,
		"step": Std.parseFloat(node.get("step")),
		"shaderName": shaderName,
		"layer": node.get("layer"),
		"duration": Std.parseFloat(node.get("duration")),
		"shader": null
	};
}

function getItemNameFromXML(node) {
	var shaderName = node.get("shaderName");
	if (shaderName == null || shaderName == "") {
		var shaderNames = getShaderNames();
		if (shaderNames.length > 0) return shaderNames[0];
	}
	if (shaderName != null && getShaderNames().indexOf(shaderName) < 0)
		Logs.warn('Skipping modchart shader event: shader "$shaderName" is not available.');
	return shaderName;
}

function updateEventGame(currentStep, event) {
	if (event.shaderName == null || getShaderNames().indexOf(event.shaderName) < 0) {
		Logs.warn('Skipping modchart shader event at step ${event.step}: shader "${event.shaderName}" is not available.');
		return true;
	}
	if (event.shader == null)
		event.shader = createModchartShaderEffect(event.shaderName, event.layer);

	if (event.duration > 0 && currentStep >= event.step + event.duration) {
		removeModchartShaderEffect(event.shader);
		event.shader = null;
		return true;
	}
	return false;
}

function createEventEditor(name, step, item) {
	var shaders = getShaderNames();
	return {
		"type": "shaderEffect",
		"step": step,
		"shaderName": item != null && item.shaderName != null ? item.shaderName : (shaders.length > 0 ? shaders[0] : ""),
		"layer": "Stage (Game)",
		"duration": 0
	};
}

function updateEventEditor(currentStep, event, item) {
	item.currentValue = currentStep >= event.step && (event.duration <= 0 || currentStep < event.step + event.duration) ? 1 : 0;
}

function copyEventEditor(event) {
	return {
		"type": event.type,
		"step": event.step,
		"shaderName": event.shaderName,
		"layer": event.layer,
		"duration": event.duration
	};
}

function eventFromXMLEditor(node) {
	var shaderName = node.get("shaderName");
	if (shaderName == null || shaderName == "") {
		var shaderNames = getShaderNames();
		if (shaderNames.length > 0) shaderName = shaderNames[0];
	}
	return {
		"type": node.get("type"),
		"step": Std.parseFloat(node.get("step")),
		"shaderName": shaderName,
		"layer": node.get("layer"),
		"duration": Std.parseFloat(node.get("duration"))
	};
}

function eventToXMLEditor(node, event) {
	node.set("shaderName", event.shaderName);
	node.set("layer", event.layer);
	node.set("duration", event.duration);
}

function getItemName(event) {
	return event.shaderName;
}

function getDisplayName(event) {
	return event.shaderName;
}

function getEventWindowWidth() {
	return 600;
}

function getEventWindowHeight() {
	return 250;
}

function setupEventWindow(event, propertyMap, windowData) {
	var shaderNames = getShaderNames();
	if (shaderNames.length == 0) shaderNames = ["No modchart shaders found"];
	var shaderIndex = shaderNames.indexOf(event.shaderName);
	var shaderDropdown = new UIDropDown(windowData.windowSpr.x + 40, windowData.curY, 500, 32, shaderNames, shaderIndex < 0 ? 0 : shaderIndex);
	propertyMap.set("shaderName", shaderDropdown);
	propertyMap.set("shaderNames", shaderNames);
	windowData.state.add(new UIText(windowData.windowSpr.x + 40, windowData.curY - 24, 0, "Shader"));
	windowData.state.add(shaderDropdown);

	var layerDropdown = new UIDropDown(windowData.windowSpr.x + 40, windowData.curY + 78, 240, 32, shaderLayers, Math.max(0, shaderLayers.indexOf(event.layer)));
	propertyMap.set("layer", layerDropdown);
	windowData.state.add(new UIText(windowData.windowSpr.x + 40, windowData.curY + 54, 0, "Camera"));
	windowData.state.add(layerDropdown);

	windowData.curX = windowData.windowSpr.x + 350;
	windowData.curY += 54;
	windowData.addStepper("duration", "Duration (steps, 0 = song end)", event.duration, 1, 4);
}

function saveEventWindow(event, propertyMap) {
	var shaderNames = propertyMap.get("shaderNames");
	if (shaderNames.length > 0 && shaderNames[0] != "No modchart shaders found")
		event.shaderName = shaderNames[propertyMap.get("shaderName").index];
	event.layer = shaderLayers[propertyMap.get("layer").index];
	var duration = propertyMap.get("duration");
	duration.__onChange(duration.label.text);
	event.duration = Math.max(0, duration.value);
}
