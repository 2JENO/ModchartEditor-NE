function getItemTypeName() {
	return "gifOverlay";
}

function getEventNameFromItem(item) {
	return "gifOverlay";
}

function setupDefaultsEditor() {
	createTimelineItem("Animated GIF Layers", getItemTypeName(), null);
}

function setupDefaultsGame() {
	createModchartItem("Animated GIF Layers", "visible", getItemTypeName(), 0, null);
}

function updateItem(item, i) {
	var text = timelineUIList[i].valueText;
	if (text != null) text.text = item.currentValue >= 0.5 ? "Visible" : "Hidden";
}
