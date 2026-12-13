import funkin.backend.system.Logs;
import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UIDropDown;
import haxe.io.Path;

var layerList = ["Behind Stage", "Overlay"];

function getGifPaths() {
	var folder = "songs/" + PlayState.SONG.song + "/images/modchart/";
	var paths = [];
	for (path in Paths.getFolderContent(folder, true, null)) {
		if (Path.extension(path).toLowerCase() == "gif") paths.push(path);
	}
	return paths;
}

function createEventGame(typeID, node, itemIndex) {
	return {
		"type": typeID,
		"step": Std.parseFloat(node.get("step")),
		"asset": node.get("asset"),
		"x": Std.parseFloat(node.get("x")),
		"y": Std.parseFloat(node.get("y")),
		"width": Std.parseFloat(node.get("width")),
		"height": Std.parseFloat(node.get("height")),
		"angle": Std.parseFloat(node.get("angle")),
		"alpha": Std.parseFloat(node.get("alpha")),
		"layer": node.get("layer"),
		"duration": Std.parseFloat(node.get("duration")),
		"fadeIn": Std.parseFloat(node.get("fadeIn")),
		"fadeOut": Std.parseFloat(node.get("fadeOut")),
		"sprite": null,
		"warned": false
	};
}

function getItemNameFromXML(node) {
	return "Animated GIF Layers";
}

function setSpritePosition(event, sprite) {
	sprite.x = event.x;
	sprite.y = event.y;
	sprite.angle = event.angle;
	sprite.setGraphicSize(Std.int(Math.max(1, event.width)), Std.int(Math.max(1, event.height)));
	sprite.updateHitbox();
}

function setSpriteAlpha(event, sprite, currentStep) {
	sprite.alpha = event.alpha;
	var elapsed = currentStep - event.step;
	if (event.fadeIn > 0) sprite.alpha *= FlxMath.bound(elapsed / event.fadeIn, 0, 1);
	if (event.duration > 0 && event.fadeOut > 0) {
		var fadeStart = Math.max(0, event.duration - event.fadeOut);
		if (elapsed > fadeStart) sprite.alpha *= FlxMath.bound((event.duration - elapsed) / event.fadeOut, 0, 1);
	}
}

function updateEventGame(currentStep, event) {
	if (currentStep < event.step) return false;
	if (event.duration > 0 && currentStep >= event.step + event.duration) {
		removeModchartGif(event.sprite);
		event.sprite = null;
		return true;
	}
	if (event.asset == null || event.asset == "") {
		if (!event.warned) {
			Logs.warn('Skipping modchart GIF event at step ${event.step}: no GIF was selected.');
			event.warned = true;
		}
		return true;
	}
	if (event.sprite == null) {
		event.sprite = createModchartGif(event.asset, event.layer);
		if (event.sprite == null) return true; // GIF no disponible en este build
		setSpritePosition(event, event.sprite);
	}
	setSpriteAlpha(event, event.sprite, currentStep);
	return false;
}

function createEventEditor(name, step, item) {
	var gifPaths = getGifPaths();
	return {
		"type": "gifOverlay",
		"step": step,
		"asset": gifPaths.length > 0 ? gifPaths[0] : "",
		"x": 0,
		"y": 0,
		"width": 640,
		"height": 360,
		"angle": 0,
		"alpha": 1,
		"layer": "Behind Stage",
		"duration": 0,
		"fadeIn": 0,
		"fadeOut": 0,
		"previewSprite": null
	};
}

function updateEventEditor(currentStep, event, item) {
	var active = currentStep >= event.step && (event.duration <= 0 || currentStep < event.step + event.duration);
	item.currentValue = active ? 1 : 0;
}

function copyEventEditor(event) {
	return {
		"type": event.type,
		"step": event.step,
		"asset": event.asset,
		"x": event.x,
		"y": event.y,
		"width": event.width,
		"height": event.height,
		"angle": event.angle,
		"alpha": event.alpha,
		"layer": event.layer,
		"duration": event.duration,
		"fadeIn": event.fadeIn,
		"fadeOut": event.fadeOut,
		"previewSprite": null
	};
}

function eventFromXMLEditor(node) {
	return {
		"type": node.get("type"),
		"step": Std.parseFloat(node.get("step")),
		"asset": node.get("asset"),
		"x": Std.parseFloat(node.get("x")),
		"y": Std.parseFloat(node.get("y")),
		"width": Std.parseFloat(node.get("width")),
		"height": Std.parseFloat(node.get("height")),
		"angle": Std.parseFloat(node.get("angle")),
		"alpha": Std.parseFloat(node.get("alpha")),
		"layer": node.get("layer"),
		"duration": Std.parseFloat(node.get("duration")),
		"fadeIn": Std.parseFloat(node.get("fadeIn")),
		"fadeOut": Std.parseFloat(node.get("fadeOut")),
		"previewSprite": null
	};
}

function eventToXMLEditor(node, event) {
	node.set("asset", event.asset);
	node.set("x", event.x);
	node.set("y", event.y);
	node.set("width", event.width);
	node.set("height", event.height);
	node.set("angle", event.angle);
	node.set("alpha", event.alpha);
	node.set("layer", event.layer);
	node.set("duration", event.duration);
	node.set("fadeIn", event.fadeIn);
	node.set("fadeOut", event.fadeOut);
}

function getItemName(event) {
	return "Animated GIF Layers";
}

function getDisplayName(event) {
	return "Animated GIF Layer";
}

function getEventWindowWidth() {
	return 760;
}

function getEventWindowHeight() {
	return 585;
}

function setupEventWindow(event, propertyMap, windowData) {
	var baseX = windowData.windowSpr.x + 20;
	windowData.state.add(new UIText(baseX, windowData.curY, 0, getDisplayName(event), 24));
	windowData.curY += 42;

	windowData.state.add(new UIText(baseX, windowData.curY, 0, "GIF asset (songs/<song>/images/modchart/)", 15));
	windowData.curY += 24;
	var gifPaths = getGifPaths();
	var options = gifPaths.length > 0 ? gifPaths : ["No GIFs found - add one to the folder above"];
	var selected = gifPaths.indexOf(event.asset);
	var assetDropdown = new UIDropDown(baseX, windowData.curY, 700, 32, options, selected < 0 ? 0 : selected);
	propertyMap.set("asset", assetDropdown);
	propertyMap.set("gifPaths", gifPaths);
	windowData.state.add(assetDropdown);

	var rowY = windowData.curY + 48;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("x", "Position X", event.x, 10, 100);
	windowData.curX = baseX + 370;
	windowData.curY = rowY;
	windowData.addStepper("y", "Position Y", event.y, 10, 100);

	rowY += 84;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("width", "Width (pixels)", event.width, 10, 100);
	windowData.curX = baseX + 370;
	windowData.curY = rowY;
	windowData.addStepper("height", "Height (pixels)", event.height, 10, 100);

	rowY += 84;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("angle", "Rotation (degrees)", event.angle, 5, 45);
	windowData.curX = baseX + 370;
	windowData.curY = rowY;
	windowData.addStepper("alpha", "Opacity", event.alpha, 0.05, 0.25);

	rowY += 84;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("duration", "Duration (steps, 0 = song end)", event.duration, 1, 4);
	windowData.curX = baseX + 370;
	windowData.curY = rowY;
	windowData.addStepper("fadeIn", "Fade in (steps)", event.fadeIn, 1, 4);

	rowY += 84;
	windowData.curX = baseX + 64;
	windowData.curY = rowY;
	windowData.addStepper("fadeOut", "Fade out (steps)", event.fadeOut, 1, 4);
	var layerDropdown = new UIDropDown(baseX + 370, rowY + 26, 240, 32, layerList, Math.max(0, layerList.indexOf(event.layer)));
	propertyMap.set("layer", layerDropdown);
	windowData.state.add(layerDropdown);
}

function saveEventWindow(event, propertyMap) {
	for (name in ["x", "y", "width", "height", "angle", "alpha", "duration", "fadeIn", "fadeOut"]) {
		var stepper = propertyMap.get(name);
		stepper.__onChange(stepper.label.text);
	}
	var gifPaths = propertyMap.get("gifPaths");
	if (gifPaths.length > 0) event.asset = gifPaths[propertyMap.get("asset").index];
	event.x = propertyMap.get("x").value;
	event.y = propertyMap.get("y").value;
	event.width = FlxMath.bound(propertyMap.get("width").value, 1, 4096);
	event.height = FlxMath.bound(propertyMap.get("height").value, 1, 4096);
	event.angle = propertyMap.get("angle").value;
	event.alpha = FlxMath.bound(propertyMap.get("alpha").value, 0, 1);
	event.duration = Math.max(0, propertyMap.get("duration").value);
	event.fadeIn = Math.max(0, propertyMap.get("fadeIn").value);
	event.fadeOut = Math.max(0, propertyMap.get("fadeOut").value);
	event.layer = layerList[propertyMap.get("layer").index];
}
