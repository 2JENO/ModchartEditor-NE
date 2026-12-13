function getItemTypeName() {
	return "modchartText";
}

function getEventNameFromItem(item) {
	return "modchartText";
}

function setupDefaultsEditor() {
	var item = createTimelineItem("Modchart Text", getItemTypeName(), null);
	item.property = "visible";
	item.defaultValue = 0;
}

function setupDefaultsGame() {
	createModchartItem("Modchart Text", "visible", getItemTypeName(), 0, null);
}

function updateItem(item, i) {
	var text = timelineUIList[i].valueText;
	if (text != null) {
		text.text = item.currentValue >= 0.5 ? "Visible" : "Hidden";
	}
}
