function getItemTypeName() {
	return "shaderEffect";
}

function getEventNameFromItem(item) {
	return "shaderEffect";
}

function setupDefaultsEditor() {
}

function setupDefaultsGame() {
	for (shaderName in eventScripts.get("shaderEffect").call("getShaderNames", [])) {
		createModchartItem(shaderName, "active", getItemTypeName(), 0, null);
	}
}

function updateItem(item, i) {
	var text = timelineUIList[i].valueText;
	if (text != null) text.text = item.currentValue >= 0.5 ? "Active" : "Off";
}
