function getItemTypeName() {
	return "sceneTransform";
}

function getEventNameFromItem(item) {
	return "sceneTransform";
}

function setupDefaultsEditor() {
	var item = createTimelineItem("Scenario + Arrows", getItemTypeName(), null);
	item.defaultValue = 1;
}

function setupDefaultsGame() {
	createModchartItem("Scenario + Arrows", "scale", getItemTypeName(), 1, null);
}

function updateItem(item, i) {
	var text = timelineUIList[i].valueText;
	if (text != null) text.text = Std.string(FlxMath.roundDecimal(item.currentValue, 2));
}
