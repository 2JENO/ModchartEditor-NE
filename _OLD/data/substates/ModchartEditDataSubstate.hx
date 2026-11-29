//
import funkin.ui.components.codename.UISubstateWindow;
import funkin.ui.components.codename.UIButton;
import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UINumericStepper;
import funkin.ui.components.codename.UIDropDown;
import funkin.ui.components.codename.UIButton;
import funkin.ui.components.codename.UISprite;
import haxe.io.Path;
import funkin.ui.components.codename.UICheckbox;
import funkin.ui.components.codename.UIColorwheel;
import funkin.ui.components.codename.UIWindow;
import funkin.ui.components.codename.UIUtil;
import funkin.ui.components.codename.UITextBox;
import funkin.ui.components.codename.UIAutoCompleteTextBox;
import funkin.backend.util.IniUtil;

import flixel.FlxCamera;
import flixel.math.FlxPoint;
import flixel.util.FlxSort;
import flixel.math.FlxMath;
import haxe.xml.Printer;
import haxe.xml.Xml;

import funkin.ui.MusicBeatGroup;


//edit of UIButtonList
class ModchartEditUIButtonList extends UIWindow {
	public var buttons:MusicBeatGroup = new MusicBeatGroup();

	public var addButtons = [];
	public function setupAddButton(text, callback) {
		// hscript custom class는 언래핑되면 스크립트의 update()가 안 돌아간다.
		// 버튼 위치를 생성 시점에 바로 계산해서 겹치지 않게 배치한다.
		var yPos:Float = 0;
		for (data in addButtons)
			yPos += (data.button.bHeight + buttonSpacing);

		var addButton = new UIButton(25, yPos, text, null, Std.int(this.buttonSize.x));
		addButton.autoAlpha = false;
		addButton.selectable = true;
		// 클릭은 substate 스크립트의 update()에서 직접 처리한다(중복 방지).
		addButton.shouldPress = false;
		addButton.color = 0xFF00FF00;
		addButton.cameras = [buttonCameras];
		addButton.callback = callback;

		addButton.field.fieldWidth = 0;
		addButton.field.offset.x = -(addButton.bWidth / 2 - addButton.field.width / 2);

		var addIcon = new FlxSprite().loadGraphic(Paths.image('editors/charter/add-button'));
		addIcon.antialiasing = false;
		addButton.members.push(addIcon);
		members.push(addButton);

		addIcon.x = (addButton.x + addButton.bWidth / 2 - addIcon.width / 2) - (addButton.field.width / 2) - 12;
		addIcon.y = addButton.y + addButton.bHeight / 2 - addIcon.height / 2;

		addButtons.push({
			button: addButton,
			icon: addIcon
		});
	}

	public var buttonCameras:FlxCamera;
	public var cameraSpacing = 30;

	public var buttonSpacing:Float = 16;
	public var buttonSize:FlxPoint = FlxPoint.get();
	public var buttonOffset:FlxPoint = FlxPoint.get();

	public function new(x:Float, y:Float, width:Int, height:Int, windowName:String, buttonSize:FlxPoint, buttonOffset:FlxPoint, buttonSpacing:Float) {
		this.buttonSpacing = buttonSpacing;
		this.buttonSize = buttonSize;
		if (buttonOffset != null) this.buttonOffset = buttonOffset;
		super(x, y, width, height, windowName);

		buttonCameras = new FlxCamera(Std.int(x), Std.int(y+cameraSpacing), width, height-cameraSpacing-1);
		FlxG.cameras.add(buttonCameras, false);
		buttonCameras.bgColor = 0;

		members.push(buttons);
		nextscrollY = buttonCameras.scroll.y = -this.buttonSpacing;
	}

	public function add(button:T) {
		button.ID = buttons.members.length-1;
		buttons.add(button);
		nextscrollY += button.bHeight;
	}

	public function insert(button:T, position:Int) {
		button.ID = position;
		buttons.insert(position, button);
		nextscrollY += button.bHeight;
	}

	public function remove(button:T) {
		nextscrollY -= button.bHeight;
		buttons.members.remove(button);
		//button.destroy();
	}

	public function updateButtonsPos(elapsed:Float) {
		var yVal = 0;
		for (i => button in buttons.members) {
			if (button == null) continue;

			button.cameras = [buttonCameras];

			button.setPosition(
				(bWidth/2) - (buttonSize.x/2) + buttonOffset.x,
				CoolUtil.fpsLerp(button.y, yVal + buttonOffset.y, 0.25));

			yVal += (button.bHeight+buttonSpacing);
		}

		for (data in addButtons) {

			data.button.setPosition(
				(bWidth/2) - (buttonSize.x/2) + buttonOffset.x,
				CoolUtil.fpsLerp(data.button.y, yVal + buttonOffset.y, 0.25));

			data.button.field.offset.x = -(data.button.bWidth / 2 - data.button.field.width / 2);
			data.icon.x = (data.button.x + data.button.bWidth / 2 - data.icon.width / 2) - (data.button.field.width/2) - 12;
			data.icon.y = data.button.y + data.button.bHeight / 2 - data.icon.height / 2;

			data.button.selectable = (hovered);

			yVal += (data.button.bHeight+buttonSpacing);
		}


	}
	public var nextscrollY:Float = 0;
	public override function update(elapsed:Float) {
		updateButtonsPos(elapsed);

		super.update(elapsed);

		var maxY = 0;
		if (addButtons.length > 0) {
			maxY = (addButtons[addButtons.length-1].button.y + 32 + (buttonSpacing*1.5));
		} else {
			for (i => button in buttons.members) {
				if (button == null) continue;

				maxY += (button.bHeight+buttonSpacing);
			}
		}

		nextscrollY = FlxMath.bound(buttonCameras.scroll.y - (hovered ? FlxG.mouse.wheel : 0) * 32, -buttonSpacing, Math.max(maxY - buttonCameras.height, -buttonSpacing));

		buttonCameras.scroll.y = nextscrollY;
		

		if (__lastDrawCameras[0] != null) {
			buttonCameras.height = bHeight - cameraSpacing - 1; // -1 for the little gap at the bottom of the window
			buttonCameras.x = __lastDrawCameras[0].x + x - __lastDrawCameras[0].scroll.x;
			buttonCameras.y = __lastDrawCameras[0].y + y + cameraSpacing - __lastDrawCameras[0].scroll.y;
			buttonCameras.zoom = __lastDrawCameras[0].zoom;
		}
	}

	//custom class workaround
	public function actuallydestroy() {

		if(buttonCameras != null) {
			if (FlxG.cameras.list.contains(buttonCameras))
				FlxG.cameras.remove(buttonCameras);
			buttonCameras = null;
		}
	}
}

class ModchartEditButton extends UIButton {
	public var topText:UIText;
	public var itemDisplayName:String = "";
	public var expandButton:UIButton;

	public var nameInput:UITextBox;
	public var fileInput:UIAutoCompleteTextBox;
	public var descText:UIText;

	public var menuObjects = ["" => null];
	
	public var colorInput:UIColorwheel;

	public var shiftUpButton:UIButton;
	public var shiftDownButton:UIButton;

	public var deleteButton:UIButton;
	public var deleteIcon:FlxSprite;

	public var labels = [];

	public var xml = null;

	public var expanded = false;

	public var __updErrCount = 0;

	public var itemData = {
		name: "",
		type: "modifier",
		color: 0xFF545454,		
		file: ""
	}
	public var modList = [];

	public function addLabelOn(ui:UISprite, text:String, ?size:Int):UIText {
		var uiText:UIText = new UIText(ui.x, ui.y - 24, 0, text, size);
		members.push(uiText); labels.push([ui, uiText]);
		return uiText;
	}

	public var script = null;
	public var itemList = null;

	public function new(id, modType, node, list, scr) {
		super(0, 0, '', function () {}, 928, 280);
		script = scr;
		itemList = list;

		if (node != null) {
			itemData.name = node.get("name");
			itemData.type = modType;

			script.call("setupItemData", [itemData, node]);

			itemData.color = FlxColor.fromString(node.get("color"));
		} else {
			itemData.type = modType;
			script.call("setupDefaultItemData", [itemData]);
		}
		
		field.text = "";
		resize(928, 280);

		autoAlpha = false; 
		frames = Paths.getFrames('editors/ui/inputbox');

		modList = script.call("getAvailableFiles", []);

		itemDisplayName = script.call("getEditDisplayName", []);
		var folderDisplayName = script.call("getFolderDisplayName", []);

		topText = new UIText(16, 12, 0, itemData.name + " (" + itemDisplayName + ")");
		members.push(topText);

		expandButton = new UIButton(16, 12, "↑", function () {
			expanded = !expanded;
			updateExpand();
		}, 32, 24);
		members.push(expandButton);

		shiftDownButton = new UIButton(16, 12, "↓", function () {
			var currentIndex = itemList.buttons.members.indexOf(this);
			if (currentIndex < itemList.buttons.members.length-1) {
				itemList.buttons.remove(this);
				itemList.buttons.insert(currentIndex + 1, this);
			}
		}, 32, 24);
		members.push(shiftDownButton);

		shiftUpButton = new UIButton(16, 12, "↑", function () {
			var currentIndex = itemList.buttons.members.indexOf(this);
			if (currentIndex > 0) {
				itemList.buttons.remove(this);
				itemList.buttons.insert(currentIndex - 1, this);
			}
		}, 32, 24);
		members.push(shiftUpButton);


		nameInput = new UITextBox(16, 34, itemData.name, 200);
		addLabelOn(nameInput, itemDisplayName + " Name");
		members.push(nameInput);

		fileInput = new UIAutoCompleteTextBox(16 + 216, 34, itemData.file, 200, 32, modList);
		fileInput.suggestItems = modList;
		addLabelOn(fileInput, itemDisplayName + " File " + folderDisplayName);
		members.push(fileInput);

		fileInput.onChange = function(newfile) {
			if (itemData.file != newfile) {
				itemData.file = newfile;
				updateMod();
			}
		}

		descText = new UIText(16 + 216, 100, 300, "test");
		members.push(descText);

		menuObjects.clear();
		script.call("setupEditMenu", [itemData, this]);

		colorInput = new UIColorwheel(560, 34, itemData.color);
		addLabelOn(colorInput, "Editor Color");
		members.push(colorInput);

		deleteButton = new UIButton(16, 280-32-11, "", function () {
			itemList.buttons.remove(this);
			this.destroy();
		}, 64);
		deleteButton.color = 0xFFFF0000;
		deleteButton.autoAlpha = false;
		members.push(deleteButton);

		deleteIcon = new FlxSprite(deleteButton.x + ((deleteButton.bWidth/2)-(15/2)), deleteButton.y + ((deleteButton.bHeight/2)-(16/2))).loadGraphic(Paths.image('editors/delete-button'));
		deleteIcon.antialiasing = false;
		members.push(deleteIcon);

		updateMod();
	}

	public function follow(parent, obj, X, Y) {
		obj.x = parent.x + X;
		obj.y = parent.y + Y;
	}

	public override function update(elapsed:Float) {
		try {
			// 서브스테이트가 닫힌 뒤(FlxG.state가 UIState가 아님)에는
			// UIState.state가 null이라 네이티브 updateButton()이 죽는다.
			if (funkin.ui.components.codename.UIState.state != null) super.update(elapsed);
		} catch (e:Dynamic) {
			if (__updErrCount < 3) {
				var _de = sys.io.File.append("modchart_click_debug.txt");
				_de.writeString("item upd ERR " + e + " state=" + Type.getClassName(Type.getClass(FlxG.state)) + " uiStateNull=" + (funkin.ui.components.codename.UIState.state == null) + " fieldNull=" + (field == null) + "\n");
				_de.close();
			}
		}
		__updErrCount++;

		follow(this, topText, 16, 10);
		follow(this, expandButton, 880, 8);

		if (expanded) {
			follow(this, nameInput, 16, 34);
			follow(this, fileInput, 232, 34);
			follow(this, descText, 232, 100-24);

			var lastHeight = script.call("getMenuHeight", []);
			script.call("updateMenuPositions", [this]);

			for (obj in extraValues) {
				follow(this, obj, 16, lastHeight);
				lastHeight += 66;
			}

			follow(this, colorInput, 560, 34);
			fixColorWheelPos(colorInput);

			follow(this, deleteButton, 16, bHeight-32-11);
			follow(this, deleteIcon, 16 + ((deleteButton.bWidth/2)-(15/2)), (bHeight-32-11) + ((deleteButton.bHeight/2)-(16/2)));

			for (shit in labels) {
				follow(shit[0], shit[1], 0, -24);
				shit[1].visible = expanded;
			}
			for (i => label in extraLabels) {
				follow(extraValues[i], label, 0, -24);
				label.visible = expanded;
			}
		} else {
			shiftDownButton.visible = shiftUpButton.visible = this.hoveredByChild;
			if (hoveredByChild) {
				follow(this, shiftDownButton, 880-80, 8);
				follow(this, shiftUpButton, 880-120, 8);
				shiftDownButton.selectable = itemList.buttons.members.indexOf(this) < itemList.buttons.members.length-1;
				shiftUpButton.selectable = itemList.buttons.members.indexOf(this) > 0;
			}
		}
	}

	public var extraValuesList = []; //make sure order is correct
	public var extraValues = [];
	public var extraLabels = [];

	public function updateMod() {
		script.call("updateEditItem", [itemData, this]);
		updateExpand();
	}

	public function getHeight() {
		var h = script.call("getBaseWindowHeight", []);
		h += extraValuesList.length * 66;
		return h;
	}

	public function updateExpand() {
		if (expanded) {
			resize(bWidth, getHeight());
		} else {
			resize(bWidth, 40);
		}

		var expandedItems = [nameInput, fileInput, descText, colorInput, deleteButton, deleteIcon];
		for (name => obj in menuObjects) {
			expandedItems.push(obj);
		}
		for (obj in extraValues) {
			expandedItems.push(obj);
		}
		for (obj in extraLabels) {
			expandedItems.push(obj);
		}

		for (item in expandedItems) {
			if (item is UISprite) {
				item.selectable = expanded;
			}
			if (item is UIColorwheel) {
				for (thing in item.rgbNumSteppers) thing.selectable = expanded;
				item.colorHexTextBox.selectable = expanded;
			}
			item.visible = expanded;
		}

		expandButton.field.text = expanded ? "↑" : "<";
		topText.visible = shiftDownButton.visible = shiftUpButton.visible = shiftDownButton.selectable = shiftUpButton.selectable = !expanded;
		topText.text = nameInput.label.text + " (" + itemDisplayName + ")";

		for (shit in labels) {
			shit[1].visible = expanded;
		}
	}

	public function fixColorWheelPos(wheel) {
		wheel.colorPicker.setPosition(wheel.x + 12.5, (wheel.y + 125/2) - (100/2));
		wheel.colorSlider.setPosition(wheel.colorPicker.x + 100 + 12.5, wheel.colorPicker.y);
		wheel.colorHexTextBox.setPosition(wheel.colorSlider.x + 16 + 12.5, wheel.colorSlider.y + 16);

		for (i in 0...3) { //numStepper
			wheel.members[i].setPosition(wheel.colorSlider.x + 18 + 12.5 + (i * 44), wheel.colorHexTextBox.y + 28 + 6 + 13 + 6 + 0.5);
		}
		wheel.updateColorPickerSelector();
		wheel.updateColorSliderPickerSelector();

		wheel.members[wheel.members.length-2].setPosition(wheel.colorHexTextBox.x - 2, wheel.colorHexTextBox.y - 18); //hexlabel
		wheel.members[wheel.members.length-1].setPosition(wheel.rgbNumSteppers[0].x - 2, wheel.rgbNumSteppers[0].y - 18); //rgblabel
	}

	public function saveToNode() {
		itemData.name = nameInput.label.text;
		itemData.file = fileInput.label.text;
		itemData.color = colorInput.curColor;
		itemData.colorString = colorInput.curColorString;
		script.call("setDataValues", [itemData, this]);

		return script.call("createNodeFromData", [itemData]);
	}
}

var itemList = null;

// hscript는 paccNever라서 cameras 프로퍼티 setter에 도달하지 못한다.
// 네이티브 UIUtil.forceCameras()가 _cameras를 직접 강제한다.
function forceCameraTree(obj, cam, depth:Int) {
	UIUtil.forceCameras(obj, cam);
}

function placeWidget(obj, x:Float, y:Float) {
	if (obj == null) return;
	obj.x = x;
	obj.y = y;
	// 검증된 위젯 필드에 직접 카메라를 지정한다.
	// button.members는 스크립트 클래스 경로에서 실제 배열이 아닐 수 있다.
	UIUtil.forceCameras(obj, itemList.buttonCameras);
}

function fixWheelPos(wheel) {
	if (wheel == null) return;
	try {
		wheel.colorPicker.setPosition(wheel.x + 12.5, (wheel.y + 125 / 2) - (100 / 2));
		wheel.colorSlider.setPosition(wheel.colorPicker.x + 100 + 12.5, wheel.colorPicker.y);
		wheel.colorHexTextBox.setPosition(wheel.colorSlider.x + 16 + 12.5, wheel.colorSlider.y + 16);
		for (i in 0...3)
			wheel.members[i].setPosition(wheel.colorSlider.x + 18 + 12.5 + (i * 44), wheel.colorHexTextBox.y + 28 + 6 + 13 + 6 + 0.5);
		wheel.updateColorPickerSelector();
		wheel.updateColorSliderPickerSelector();
		wheel.members[wheel.members.length - 2].setPosition(wheel.colorHexTextBox.x - 2, wheel.colorHexTextBox.y - 18);
		wheel.members[wheel.members.length - 1].setPosition(wheel.rgbNumSteppers[0].x - 2, wheel.rgbNumSteppers[0].y - 18);
	} catch (e:Dynamic) {}
}

// 스크립트 커스텀 클래스의 update()는 네이티브 FlxGroup 경로에서 호출되지 않으므로
// 아이템 내부 위젯 배치를 여기서 직접 수행한다.
function layoutItemButton(b) {
	if (b == null) return;
	var bx:Float = b.x;
	var by:Float = b.y;
	placeWidget(b.topText, bx + 16, by + 10);
	placeWidget(b.expandButton, bx + 880, by + 8);

	if (b.expanded) {
		placeWidget(b.nameInput, bx + 16, by + 34);
		placeWidget(b.fileInput, bx + 232, by + 34);
		placeWidget(b.descText, bx + 232, by + 76);

		var lastHeight:Float = 0;
		try {
			lastHeight = b.script.call("getMenuHeight", []);
		} catch (e:Dynamic) {
			lastHeight = 160;
		}
		try {
			b.script.call("updateMenuPositions", [b]);
		} catch (e:Dynamic) {}

		if (b.extraValues != null) {
			for (obj in b.extraValues) {
				placeWidget(obj, bx + 16, by + lastHeight);
				lastHeight += 66;
			}
		}

		placeWidget(b.colorInput, bx + 560, by + 34);
		fixWheelPos(b.colorInput);

		placeWidget(b.deleteButton, bx + 16, by + b.bHeight - 32 - 11);
		placeWidget(b.deleteIcon, bx + 16 + ((b.deleteButton.bWidth / 2) - (15 / 2)),
			by + b.bHeight - 32 - 11 + ((b.deleteButton.bHeight / 2) - (16 / 2)));

		if (b.labels != null)
			for (shit in b.labels) {
				placeWidget(shit[1], shit[0].x, shit[0].y - 24);
				shit[1].visible = true;
			}
		if (b.extraValues != null && b.extraLabels != null)
			for (i => label in b.extraLabels) {
				if (i < b.extraValues.length)
					placeWidget(label, b.extraValues[i].x, b.extraValues[i].y - 24);
				label.visible = true;
			}
	} else {
		// 원본은 hoveredByChild일 때만 표시하지만, 커스텀 클래스 update가 안 돌아
		// 항상 표시해도 순서 변경 버튼을 쓸 수 있게 한다.
		placeWidget(b.shiftDownButton, bx + 880 - 80, by + 8);
		placeWidget(b.shiftUpButton, bx + 880 - 120, by + 8);
		b.shiftDownButton.visible = b.shiftUpButton.visible = true;
		b.shiftDownButton.selectable = itemList.buttons.members.indexOf(b) < itemList.buttons.members.length - 1;
		b.shiftUpButton.selectable = itemList.buttons.members.indexOf(b) > 0;
	}
}

function relayout() {
	if (itemList == null) return;
	var cam = itemList.buttonCameras;
	// 그룹 자체까지 고정해야 FlxSpriteGroup이 자식 카메라를 되돌리지 않는다.
	forceCameraTree(itemList.buttons, cam, 0);
	for (data in itemList.addButtons) forceCameraTree(data.button, cam, 0);

	var y:Float = 0;
	for (button in itemList.buttons.members) {
		if (button == null) continue;
		button.setPosition(
			(itemList.bWidth / 2) - (button.bWidth / 2) + itemList.buttonOffset.x,
			y + itemList.buttonOffset.y);
		y += (button.bHeight + itemList.buttonSpacing);
		layoutItemButton(button);
		forceCameraTree(button, cam, 0);
		// hscript의 `button.members`는 일반 필드라 여기선 읽히지만,
		// 네이티브 헬퍼 내부의 Reflect.getProperty로는 못 읽는다.
		try {
			if (button.members != null)
				for (m in button.members) UIUtil.forceCameras(m, cam);
			if (__camDbg == "") __camDbg = "len=" + (button.members == null ? "null" : button.members.length) + ":ok";
		} catch (e:Dynamic) {
			if (__camDbg == "") __camDbg = "ERR:" + e;
		}
	}
	for (data in itemList.addButtons) {
		data.button.setPosition(
			(itemList.bWidth / 2) - (data.button.bWidth / 2) + itemList.buttonOffset.x,
			y + itemList.buttonOffset.y);
		data.button.field.offset.x = -(data.button.bWidth / 2 - data.button.field.width / 2);
		data.icon.x = (data.button.x + data.button.bWidth / 2 - data.icon.width / 2) - (data.button.field.width / 2) - 12;
		data.icon.y = data.button.y + data.button.bHeight / 2 - data.icon.height / 2;
		forceCameraTree(data.button, cam, 0);
		UIUtil.forceCameras(data.button, cam);
		UIUtil.forceCameras(data.button.field, cam);
		UIUtil.forceCameras(data.icon, cam);
		if (data.button.members != null)
			for (m in data.button.members) UIUtil.forceCameras(m, cam);
		y += (data.button.bHeight + itemList.buttonSpacing);
	}
}

// 스크립트 update()는 ScriptableSubstate.update()에서 매 프레임 호출된다.
// 아이템 버튼 위치 갱신과 애드온 Add 버튼 클릭 처리를 여기서 담당한다.
var __addPoint = null;
var __updCount = 0;
var __dbgTick = 0;
var __camDbg = "";

function update(elapsed:Float) {
	if (itemList == null) return;
	if (__updCount == 0) {
		__updCount = 1;
		var _du = sys.io.File.append("modchart_click_debug.txt");
		_du.writeString("update running addButtons=" + itemList.addButtons.length + " cam=" + (itemList.buttonCameras == null ? "null" : "ok")
			+ " state=" + Type.getClassName(Type.getClass(FlxG.state)) + " uiStateNull=" + (funkin.ui.components.codename.UIState.state == null) + "\n");
		_du.close();
	}
	relayout();
	handleAddButtonInput();
	__dbgTick++;
	if (__dbgTick >= 60 && itemList.buttons.members.length > 0) {
		__dbgTick = 0;
		var _ib = itemList.buttons.members[0];
		var _tc:Dynamic = null;
		var _tr:Dynamic = null;
		var _br:Dynamic = null;
		try {
			_tc = Reflect.getProperty(_ib.topText, "cameras");
		} catch (e:Dynamic) {
			_tc = null;
		}
		try {
			_tr = Reflect.field(_ib.topText, "_cameras");
			_br = Reflect.field(_ib, "_cameras");
		} catch (e:Dynamic) {
			_tr = "ERR:" + e;
		}
		var _dz = sys.io.File.append("modchart_click_debug.txt");
		_dz.writeString("item0 x=" + _ib.x + " y=" + _ib.y + " h=" + _ib.bHeight
			+ " camOK=" + (_ib.cameras[0] == itemList.buttonCameras)
			+ " bcam=" + itemList.buttonCameras.x + "," + itemList.buttonCameras.y
			+ " topText=" + (_ib.topText == null ? "null" : (_ib.topText.x + "," + _ib.topText.y))
			+ " topTextCamOK=" + (_tc == null ? "null" : (_tc.length + ":" + (_tc.length > 0 && _tc[0] == itemList.buttonCameras)))
			+ " rawTop=" + (_tr == null ? "null" : (_tr.length + ":" + (_tr.length > 0 && _tr[0] == itemList.buttonCameras)))
			+ " rawBtn=" + (_br == null ? "null" : (_br.length + ":" + (_br.length > 0 && _br[0] == itemList.buttonCameras)))
			+ " camDbg=" + __camDbg
			+ "\n");
		_dz.close();
	}
}

function handleAddButtonInput() {
	if (itemList == null || itemList.addButtons.length == 0) return;
	var cam = itemList.buttonCameras;
	if (cam == null) return;
	if (__addPoint == null) __addPoint = FlxPoint.get();
	var pos = FlxG.mouse.getScreenPosition(cam, __addPoint);

	var pressed = FlxG.mouse.justPressed;
	var released = FlxG.mouse.justReleased;
	if (pressed || released) {
		var info = "";
		for (data in itemList.addButtons)
			info += " [" + data.button.x + "," + data.button.y + " " + data.button.bWidth + "x" + data.button.bHeight + "]";
		var _di = sys.io.File.append("modchart_click_debug.txt");
		_di.writeString((pressed ? "press" : "release") + " mouse=" + pos.x + "," + pos.y + " cam=" + cam.x + "," + cam.y
			+ " scroll=" + cam.scroll.x + "," + cam.scroll.y + " zoom=" + cam.zoom + " btns=" + info + "\n");
		_di.close();
	}
	for (data in itemList.addButtons) {
		var b = data.button;
		var rx = b.x - cam.scroll.x * b.scrollFactor.x;
		var ry = b.y - cam.scroll.y * b.scrollFactor.y;
		var hit = (pos.x > rx && pos.x < rx + b.bWidth && pos.y > ry && pos.y < ry + b.bHeight);
		if (hit) {
			if (pressed) {
				b.hasBeenPressed = true;
				var _dp = sys.io.File.append("modchart_click_debug.txt");
				_dp.writeString("add press btn=" + b.x + "," + b.y + " mouse=" + pos.x + "," + pos.y + "\n");
				_dp.close();
			}
			if (released && b.hasBeenPressed) {
				b.hasBeenPressed = false;
				var _dr = sys.io.File.append("modchart_click_debug.txt");
				_dr.writeString("add release\n");
				_dr.close();
				if (b.callback != null) b.callback();
			}
			break;
		}
	}
}

function create() {
	winTitle = "Edit Modchart Data";
	winWidth = 960;
}

function postCreate() {
	itemList = new ModchartEditUIButtonList(windowSpr.x + 16, windowSpr.y + 64, 928, 420, "", FlxPoint.get(928, 280), FlxPoint.get(0, 0), 0);
	itemList.frames = Paths.getFrames('editors/ui/inputbox');
	itemList.cameraSpacing = 0;

	for (name => script in ITEM_EDIT_LOADED_SCRIPTS) {
		if (script.call("isEditable", []) == true) {
			var itemScript = script;
			var itemName = name;
			itemList.setupAddButton(script.call("getEditButtonText", []), function() {
				var _df = sys.io.File.append("modchart_click_debug.txt");
				_df.writeString("add clicked: " + itemName + "\n");
				_df.close();
				itemList.buttons.add(new ModchartEditButton(itemList.buttons.length, itemName, null, itemList, itemScript));
				var _df2 = sys.io.File.append("modchart_click_debug.txt");
				_df2.writeString("item created: " + itemName + "\n");
				_df2.close();
				relayout();
				var _df3 = sys.io.File.append("modchart_click_debug.txt");
				_df3.writeString("relayout done\n");
				_df3.close();
			});
		}
	}

	// modchart.xml이 없는 곡은 CURRENT_XML이 null이다. 그대로 elementsNamed()를
	// 부르면 예외가 나서 postCreate가 중단되고 Save/Close 버튼까지 사라진다.
	if (CURRENT_XML != null) {
		for (list in CURRENT_XML.elementsNamed("Init")) {
			for (name => script in ITEM_EDIT_LOADED_SCRIPTS) {
				if (script.call("isEditable", []) == true) {
					for (node in list.elementsNamed(script.call("getXMLNodeName", []))) {
						itemList.buttons.add(new ModchartEditButton(itemList.buttons.length, name, node, itemList, script));
					}
				}
			}
		}
	}
	relayout();

	add(itemList);

	var saveButton = new UIButton(windowSpr.x + windowSpr.bWidth - 20, windowSpr.y + windowSpr.bHeight - 16 - 32, "Save & Close", function() {
		var _df = sys.io.File.append("modchart_click_debug.txt");
		_df.writeString("save clicked, items=" + itemList.buttons.members.length + "\n");
		_df.close();
		save();
		close();
		ITEM_EDIT_SAVE_CALLBACK();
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

function save() {
	var initEvents = Xml.createElement("Init");
	for (button in itemList.buttons.members) {
		initEvents.addChild(button.saveToNode());
	}
	ITEM_EDIT_SAVED_INIT_EVENTS = initEvents;
}

function destroy() {
	itemList.actuallydestroy();
}