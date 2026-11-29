import funkin.ui.components.codename.UISubstateWindow;
import funkin.ui.components.codename.UIButton;
import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UINumericStepper;
import funkin.ui.components.codename.UIDropDown;
import funkin.ui.components.codename.UICheckbox;

function create() {
	winTitle = "Edit Modchart Data";
	winWidth = 960;
}

function postCreate() {
	var saveButton = new UIButton(windowSpr.x + windowSpr.bWidth - 20, windowSpr.y + windowSpr.bHeight - 16 - 32, "Save & Close", function() {
		close();
	});
	saveButton.x -= saveButton.bWidth;
	add(saveButton);

	var closeButton = new UIButton(saveButton.x - 10, saveButton.y, "Close", function() {
		close();
	});
	closeButton.color = 0xFFFF0000;
	closeButton.x -= closeButton.bWidth;
	add(closeButton);
}
