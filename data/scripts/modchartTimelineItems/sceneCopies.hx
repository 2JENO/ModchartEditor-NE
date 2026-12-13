function getItemTypeName() {
	return "sceneCopies";
}

function getEventNameFromItem(item) {
	return "sceneCopies";
}

function setupDefaultsEditor() {
	createTimelineItem("Scene Copies", getItemTypeName(), null);
}

function setupDefaultsGame() {
	createModchartItem("Scene Copies", "layout", getItemTypeName(), 0, null);
}

function updateItem(item, i) {
	var text = timelineUIList[i].valueText;
	if (text != null) text.text = item.currentValue >= 0.5 ? "Active" : "Off";
}
