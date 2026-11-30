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
import funkin.ui.components.codename.UITextBox;
import funkin.ui.components.codename.UIAutoCompleteTextBox;
import funkin.backend.util.IniUtil;
import haxe.xml.Xml;

// funkin-modchart 라이브러리가 없는 빌드에서는 스크립트를 건너뛴다.
// (CNE 원본은 DefinesMacro.defines를 검사하지만 NightEngine에는 라이브러리가 없다)
if (getVar("FUNKIN_MODCHART_AVAILABLE") != true) {
    trace("FunkinModchart not found, skipping Item Script for: funkinModifier");
    return;
}

import modchart.Manager;
import modchart.Config;
import modchart.engine.modifiers.ModifierGroup;
import modchart.backend.standalone.Adapter;
import EditorAdapter;

trace("Loaded Item Script: funkinModifier");

function getItemTypeName() {
    return "funkinModifier";
}
function getEventNameFromItem(item) {
    return "tweenModPercent";
}

var setup = false;

function setupItemsFromXMLGame(xml) {
    for (node in xml.elementsNamed("FunkinModifier")) {
        if (!setup) {
            Adapter.instance = new Codename();
            var funkin_modchart_instance = new Manager();
            add(funkin_modchart_instance);
            setup = true;
        }
    
        var item = createModchartItem(node.get("name"), node.get("mod"), "funkinModifier", Std.parseFloat(node.get("value")), node.get("mod"));
        item.strumLineID = Std.parseInt(node.get("strumLineID"));
        item.playFieldID = Std.parseInt(node.get("playFieldID"));

        if (StringTools.trim(node.get("modClass")) != "") {
            Manager.instance.addModifier(node.get("modClass"), item.playFieldID);
            Manager.instance.setPercent(item.object, item.value, item.strumLineID, item.playFieldID);
        }
    }
}

function setupItemsFromXMLEditor(xml) {
    for (node in xml.elementsNamed("FunkinModifier")) {
         if (!setup) {
			Adapter.instance = new EditorAdapter().superClass;
			var funkin_modchart_instance = new Manager();
			
			Adapter.instance.downscroll = downscroll;
        	Adapter.instance.strumLines = strumLines;
        	Adapter.instance.camHUD = camHUD;
        	Adapter.instance.scrollSpeed = PlayState.SONG.scrollSpeed;

			funkin_modchart_instance.playfieldCount = 0; //need to recreate the playfield, stops it from crashing for now
			funkin_modchart_instance.addPlayfield();
           
            //Config.RENDER_ARROW_PATHS = true; //TODO: add option for this
            add(funkin_modchart_instance);
            setup = true;
        }
        var tlStartIndex = timelineList.length;

        var item = createTimelineItem(node.get("name"), "funkinModifier", node.get("mod"));
        item.strumLineID = Std.parseInt(node.get("strumLineID"));
        item.playFieldID = Std.parseInt(node.get("playFieldID"));
        item.modClass = node.get("modClass");
        item.defaultValue = Std.parseFloat(node.get("value"));

        if (StringTools.trim(item.modClass) != "") {
            Manager.instance.addModifier(item.modClass, item.playFieldID);
            Manager.instance.setPercent(item.object, item.defaultValue, item.strumLineID, item.playFieldID);
        }

        timelineGroups.push({
            startIndex: tlStartIndex,
            endIndex: timelineList.length,
            color: FlxColor.fromString(node.get("color")),
            bg: null
        });
    }
}

function copyXMLItems(xml, output, package) {
    for (e in xml.elementsNamed("FunkinModifier")) {

        var event = Xml.createElement("FunkinModifier");
        for (att in e.attributes()) {
            event.set(att, e.get(att));
        }

        output.addChild(event);
    }
}

function updateItem(item, i) {
    var text = timelineUIList[i].valueText;
    if (text != null) {
        text.text = Std.string(FlxMath.roundDecimal(item.currentValue, 2));
    }

    Manager.instance.setPercent(item.object, item.currentValue, item.strumLineID, item.playFieldID);
}

function reloadItems() {
    
}

function postXMLLoad(xml) {
    
}
function postXMLLoadGame(xml) {
    
}
function onFlipScroll(isDownscroll) {
    Adapter.instance.downscroll = downscroll;
}

//edit menu stuff
function isEditable() { return true; }
function getXMLNodeName() {return "FunkinModifier";}
function getEditButtonText() { return "Add FunkinModchart Modifier"; }

function setupItemData(data, node) {
    data.file = node.get("modClass");
    data.mod = node.get("mod");
    data.value = Std.parseFloat(node.get("value"));
    data.strumLineID = Std.parseInt(node.get("strumLineID"));
    data.playFieldID = Std.parseInt(node.get("playFieldID"));
}
function setupDefaultItemData(data) {
    data.value = 0;
    data.strumLineID = -1;
    data.playFieldID = -1;
    data.mod = "";
}

function getAvailableFiles() {
    var files = [];

    for (name => cl in ModifierGroup.COMPILED_MODIFIERS) {
        files.push(name);
    }
    
    return files;
}

function getEditDisplayName() { return "FunkinModifier"; }
function getFolderDisplayName() { return ""; }

function setupEditMenu(data, itemButton) {
    for (shit in itemButton.labels) {
        if (shit[0] == itemButton.fileInput) {
            shit[1].text = "Registered Mod Class (if needed)";
        }
    }

    itemButton.descText.text = "";

    var modInput = new UIAutoCompleteTextBox(16 + 216, 34, data.mod, 200, 32, []);
    itemButton.addLabelOn(modInput, "Mod Name");
    itemButton.members.push(modInput);
    itemButton.menuObjects.set("modInput", modInput);

    var valueInput = new UINumericStepper(16, 100, data.value, 0, 6, null, null, 200);
    itemButton.addLabelOn(valueInput, "Default Value");
    itemButton.members.push(valueInput);
    itemButton.menuObjects.set("valueInput", valueInput);

    var strumLineIDInput = new UINumericStepper(16, 166, data.strumLineID, 0, 0, -1, null, 200);
    itemButton.addLabelOn(strumLineIDInput, "StrumLine ID");
    itemButton.members.push(strumLineIDInput);
    itemButton.menuObjects.set("strumLineIDInput", strumLineIDInput);

    var playFieldIDInput = new UINumericStepper(16, 166 + 66, data.playFieldID, 0, 0, -1, null, 200);
    itemButton.addLabelOn(playFieldIDInput, "PlayField ID");
    itemButton.members.push(playFieldIDInput);
    itemButton.menuObjects.set("playFieldIDInput", playFieldIDInput);
}

function updateMenuPositions(itemButton) {
    itemButton.follow(itemButton, itemButton.menuObjects.get("modInput"), 16 + 216, 100);
    itemButton.follow(itemButton, itemButton.menuObjects.get("valueInput"), 16, 100);
    itemButton.follow(itemButton, itemButton.menuObjects.get("strumLineIDInput"), 16, 166);
    itemButton.follow(itemButton, itemButton.menuObjects.get("playFieldIDInput"), 16, 166 + 66);
}
function getMenuHeight() {
    return 166 + 66 + 66;
}
function getBaseWindowHeight() {
    return 320;
}

function updateEditItem(data, itemButton) {

}

function setDataValues(data, itemButton) {
    for (name in ["valueInput", "strumLineIDInput", "playFieldIDInput"]) {
        var stepper = itemButton.menuObjects.get(name);
        stepper.__onChange(stepper.label.text);
    }

    data.mod = itemButton.menuObjects.get("modInput").label.text;
    data.value = itemButton.menuObjects.get("valueInput").value;
    data.strumLineID = itemButton.menuObjects.get("strumLineIDInput").value;
    data.playFieldID = itemButton.menuObjects.get("playFieldIDInput").value;
}

function createNodeFromData(data) {
    var node = Xml.createElement("FunkinModifier");
    node.set("name", data.name);
    node.set("modClass", data.file);
    node.set("color", data.colorString);

    node.set("mod", data.mod);
    node.set("value", data.value);
    node.set("strumLineID", data.strumLineID);
    node.set("playFieldID", data.playFieldID);

    return node;
}