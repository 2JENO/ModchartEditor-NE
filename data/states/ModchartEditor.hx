//
import funkin.ui.components.codename.UISliceSprite;
import funkin.play.components.HudCamera;
import funkin.ui.freeplay.FreeplayState;
import funkin.ui.components.codename.UIText;
import funkin.ui.components.codename.UINumericStepper;
import funkin.ui.components.codename.UIDropDown;
import funkin.ui.components.codename.UIButton;
import funkin.ui.components.codename.UICheckbox;
import funkin.ui.components.codename.UIFileExplorer;
import funkin.ui.components.codename.UIWindow;
import funkin.ui.components.codename.UISprite;
import funkin.ui.components.codename.UISlider;
import funkin.ui.components.codename.UIUtil;
import funkin.ui.components.codename.UIContextMenu;
import funkin.ui.components.codename.UIState;
import funkin.ui.components.codename.notifications.UIBaseNotification;
import haxe.io.Path;
import funkin.ui.components.codename.UITopMenu;
import funkin.ui.components.codename.UISubstateWindow;
import funkin.backend.util.SortedArrayUtil;
import flixel.input.keyboard.FlxKey;
import funkin.backend.util.ShaderResizeFix;
import flixel.addons.display.FlxBackdrop;
import funkin.ui.debug.editors.charter.CharterQuantButton;
import openfl.ui.MouseCursor;
import flixel.group.FlxGroup;
import flixel.group.FlxSpriteGroup;
import haxe.xml.Printer;
import funkin.play.stage.Stage;
import funkin.ui.MusicBeatGroup;
import funkin.ui.debug.editors.EditorTreeMenu;
import funkin.ui.options.Options;
import funkin.backend.Difficulty;
import funkin.backend.data.stage.StageData;
import funkin.graphics.shaders.CustomShader;
import Xml;
import haxe.Json;
import ModchartTimelineEventRenderer;
import ModchartTimelineHorizontalScrollBar;
import ModchartGifSprite;

public static var CURRENT_EVENT = null; //event used by edit substate
public static var EVENT_EDIT_EVENT_SCRIPT = null;
public static var EVENT_EDIT_CALLBACK:Void->Void = null;
public static var EVENT_EDIT_CANCEL_CALLBACK:Void->Void = null;
public static var EVENT_DELETE_CALLBACK:Void->Void = null;

public static var ITEM_EDIT_LOADED_SCRIPTS = ["" => null];
public static var ITEM_EDIT_SAVE_CALLBACK:Void->Void = null;
public static var ITEM_EDIT_SAVED_INIT_EVENTS = null;

public static var CURRENT_XML:Xml;
var dragStartPos = null;
var isDragging = false;
var timelineDragEvents:Array<Dynamic> = null;
var timelineDragStartSteps:Array<Float> = [];
var timelineDragHistory:Array<Dynamic> = null;
var timelineDragStartX:Float = 0;
var timelineDragDidMove:Bool = false;
var timelineDragClickedEvent:Dynamic = null;
var timelineDragWasMultiSelect:Bool = false;
var undoHistory:Array<Array<Dynamic>> = [];
var redoHistory:Array<Array<Dynamic>> = [];

var sceneTransformPreviewTransform:Dynamic = {scale: 1.0, x: 0.0, y: 0.0, angle: 0.0};
var sceneTransformMouseEvent:Dynamic = null;
var sceneTransformMouseMode:String = null;
var sceneTransformMouseStartX:Float = 0;
var sceneTransformMouseStartY:Float = 0;
var sceneTransformMouseStartTransform:Dynamic = null;
var editorCamZoom:Float = 1;
inline static var EDITOR_CAM_ZOOM_MIN:Float = 0.25;
inline static var EDITOR_CAM_ZOOM_MAX:Float = 3;
function destroy() {
	clearSceneTransformPreview();
	clearSceneCopiesPreview();
	clearShaderEffectPreview();
	for (event in events) removeGifPreview(event);
	CURRENT_EVENT = null;
	EVENT_EDIT_EVENT_SCRIPT = null;
	EVENT_EDIT_CALLBACK = null;
	EVENT_EDIT_CANCEL_CALLBACK = null;
	EVENT_DELETE_CALLBACK = null;
	ITEM_EDIT_SAVE_CALLBACK = null;
	ITEM_EDIT_SAVED_INIT_EVENTS = null;
	ITEM_EDIT_LOADED_SCRIPTS = null;
	CURRENT_XML = null;
}

public var eventScripts = ["" => null];
public var itemScripts = ["" => null];

public function callItemScriptFromItem(item, func, args) {
	var script = itemScripts.get(item.type);
	if (script != null) {
		script.call(func, args);
	}
}

public function callEventScriptFromItem(item, func, args) {
	//items could technically support multiple types of event based on the name
	var script = eventScripts.get(callItemScriptFromItem(item, "getEventNameFromItem", [item]));
	if (script != null) {
		script.call(func, args);
	}
}

public function callEventScriptFromEvent(e, func, args) {
	var script = eventScripts.get(e.type);
	if (script != null) {
		script.call(func, args);
	}
}

/*
{
	name: "",
	type: "",
	defaultValue: 0,
	currentValue: 0,
	lastValue: -9999
	property: "",
	object: null //shader/modifier/whatever idk
}
*/
public var timelineItems = [];
public var timelineIndexMap = ["" => -1];
// true when the opened modchart used the old NE format; saving keeps it legacy
// so the gameplay-side ModchartLoader keeps working.
var wasLegacyModchart:Bool = false;
// old-format event nodes the new item system could not represent; re-emitted on save
var legacyKeptEventNodes = [];
public function createTimelineItem(name, type, object) {
	if (timelineIndexMap.exists(name)) {
		trace("duplicate timeline item?");
	}
	var timelineItem = {
		name: name,
		type: type,
		defaultValue: 0,
		currentValue: 0,
		lastValue: Math.NEGATIVE_INFINITY,
		property: "",
		object: object
	}
	timelineItems.push(timelineItem);
	timelineList.push(name);
	timelineIndexMap.set(name, timelineItems.length-1);
	return timelineItem;
}
var timelineEventRenderer:ModchartTimelineEventRenderer;
var eventIndexList = [0];
var events = [];

//array<String>
public var timelineList = [];

/*
{
	bg: null,
	nameText: null,
	valueText: null
}
*/
public var timelineUIList = [];

/*
{
	startIndex: -1,
	endIndex: 0,
	color: -1,
	bg: null
}
*/
public var timelineGroups = [];

public var timelineUIBG = new MusicBeatGroup();
public var timelineUINameText = new MusicBeatGroup();
public var timelineUIValueText = new MusicBeatGroup();

var conductorSprY:Float = 0.0;
var vocals:FlxSound;

var songPosInfo:UIText;

public var camGame:FlxCamera;
public var camHUD:HudCamera;
public var camOther:FlxCamera;

var camEditor:FlxCamera;
var camEditorTop:FlxCamera;
var camTimelineList:FlxCamera;
var camTimelineValueList:FlxCamera;
var camTimeline:FlxCamera;

var timelineScrollBar:ModchartTimelineHorizontalScrollBar;

var timelineWindow:UIWindow;
var eventBrowserButton:UIButton;
var beatSeparator:FlxBackdrop;
var sectionSeparator:FlxBackdrop;

var hoverBox:FlxSprite;

var stage:Stage;
var defaultCamZoom:Float = 1;
var stagePreviewMode = false;
var sceneTransformPreviewShaders:Array<Dynamic> = [];
var sceneCopiesPreviewShaders:Array<Dynamic> = [];
var shaderEffectPreview:Dynamic = null;

var xml:Xml;

var ROW_SIZE_X = 20.0;
var ROW_SIZE_Y = 20.0;
var targetRowSizeX = 20.0;
var targetRowSizeY = 20.0;

function updateSize() {
	hoverBox.setGraphicSize(ROW_SIZE_Y,ROW_SIZE_Y);
	hoverBox.updateHitbox();

	for (i => ui in timelineUIList) {
		ui.bg.y = ROW_SIZE_Y*i;
		ui.nameText.y = ROW_SIZE_Y*i;
		ui.valueText.y = ROW_SIZE_Y*i;
	}
}

var topMenu = [];
var topMenuSpr = null;
var selectionBox:UISliceSprite;
var selectedEvents = [];
var clipboard = [];

var snapIndex:Int = 7;
public var quantButtons:Array<CharterQuantButton> = [];
public var quant:Int = 16;
public var quants:Array<Int> = [4, 8, 12, 16, 20, 24, 32, 48, 64, 192]; // different quants

public var strumLines = [];
public var downscroll = Options.downscroll;
var arrowNotePreviews:Array<Dynamic> = [];
var showPlayerArrowPreview:Bool = true;
var showOpponentArrowPreview:Bool = true;

function addStageImage(img:String, ?scroll:Float = 0.9, ?zoom:Float = 1.0) {
	var spr = new FlxSprite().loadGraphic(Paths.image(img));
	if (spr == null) return;
	spr.scrollFactor.set(scroll, scroll);
	if (zoom != 1.0) {
		spr.setGraphicSize(Std.int(spr.width * zoom));
		spr.updateHitbox();
	}
	spr.cameras = [camGame];
	add(spr);
}

// NE: Stage needs a live PlayState to build its objects, so the editor previews
// the stage by stacking the images declared in the stage JSON instead.
function loadStagePreview() {
	var stageName:String = "mainStage";
	if (PlayState.SONG != null && PlayState.SONG.stage != null && PlayState.SONG.stage != "")
		stageName = PlayState.SONG.stage;

	var stageFile:Dynamic = null;
	try {
		stageFile = StageData.getStageFile(stageName);
	} catch (e:Dynamic) {}
	if (stageFile != null) {
		var zoom:Dynamic = Reflect.field(stageFile, "defaultZoom");
		if (zoom != null) defaultCamZoom = zoom;
	}

	var preload:Dynamic = (stageFile == null) ? null : Reflect.field(stageFile, "preload");
	var picks:Array<String> = [];
	if (preload != null) {
		try {
			for (key in Reflect.fields(preload)) {
				if (key.indexOf("images/") != 0) continue;
				var img = key.substr(7);
				if (img.length == 0 || img.lastIndexOf("/") == img.length - 1) continue; // folder
				if (img.indexOf("lightmap") >= 0 || img.indexOf("smoke") >= 0 || img.indexOf("crowd") >= 0) continue;
				if (img.indexOf("sky") >= 0 || img.indexOf("bg") >= 0 || img.indexOf("back") >= 0
					|| img.indexOf("street") >= 0 || img.indexOf("city") >= 0 || img.indexOf("highway") >= 0
					|| img.indexOf("foreground") >= 0 || img == "stagefront" || img == "stagecurtains") {
					if (!picks.contains(img)) picks.push(img);
				}
			}
		} catch (e:Dynamic) {}
	}

	stage = null;
	if (stageName == "mainStage" || picks.length == 0) {
		var bg = new FlxSprite(-600, -200).loadGraphic(Paths.image('stageback'));
		bg.scrollFactor.set(0.9, 0.9);
		bg.cameras = [camGame];
		add(bg);

		var stageFront = new FlxSprite(-650, 600).loadGraphic(Paths.image('stagefront'));
		stageFront.scrollFactor.set(0.9, 0.9);
		stageFront.setGraphicSize(Std.int(stageFront.width * 1.1));
		stageFront.updateHitbox();
		stageFront.cameras = [camGame];
		add(stageFront);

		var stageLight1 = new FlxSprite(-125, -100).loadGraphic(Paths.image('stage_light'));
		stageLight1.scrollFactor.set(0.9, 0.9);
		stageLight1.setGraphicSize(Std.int(stageLight1.width * 1.1));
		stageLight1.updateHitbox();
		stageLight1.cameras = [camGame];
		add(stageLight1);

		var stageLight2 = new FlxSprite(1225, -100).loadGraphic(Paths.image('stage_light'));
		stageLight2.scrollFactor.set(0.9, 0.9);
		stageLight2.setGraphicSize(Std.int(stageLight2.width * 1.1));
		stageLight2.updateHitbox();
		stageLight2.flipX = true;
		stageLight2.cameras = [camGame];
		add(stageLight2);

		var stageCurtains = new FlxSprite(-500, -300).loadGraphic(Paths.image('stagecurtains'));
		stageCurtains.scrollFactor.set(1.3, 1.3);
		stageCurtains.setGraphicSize(Std.int(stageCurtains.width * 0.9));
		stageCurtains.updateHitbox();
		stageCurtains.cameras = [camGame];
		add(stageCurtains);
	} else {
		for (img in picks)
			addStageImage(img);
	}
}

function postCreate() {
	// NE selection state temporarily switched the active mod so this script could
	// be found. Restore the original mod directory before loading any assets.
	var origMod = getVar("MODCHART_ORIG_MOD");
	if (origMod != null) Mods.currentModDirectory = origMod;

	eventScripts.clear();
	for (path in Paths.getFolderContent('data/scripts/modchartEvents/', true, null)) {
		if (Path.extension(path) == "hx") {
			var file = CoolUtil.getFilename(path);
			eventScripts.set(file, importScript("data/scripts/modchartEvents/" + file + ".hx"));
		}
	}

	itemScripts.clear();
	for (path in Paths.getFolderContent('data/scripts/modchartTimelineItems/', true, null)) {
		if (Path.extension(path) == "hx") {
			var file = CoolUtil.getFilename(path);
			itemScripts.set(file, importScript("data/scripts/modchartTimelineItems/" + file + ".hx"));
		}
	}

	topMenu = [
		{
			label: "File",
			childs: [
				{
					label: "Save",
					keybind: [FlxKey.CONTROL, FlxKey.S],
					onSelect: _save
				},
				/*{
					label: "Save (Optimized)",
					onSelect: _save_opt
				},*/
				null,
				{
					label: "Export Packaged Modchart",
					onSelect: _export_package
				},
				null,
				{
					label: "Exit",
					onSelect: _exit
				}
			]
		},
		{
			label: "Edit",
			childs: [
				{
					label: "Undo",
					keybind: [FlxKey.CONTROL, FlxKey.Z],
					onSelect: _edit_undo
				},
				{
					label: "Redo",
					keybinds: [[FlxKey.CONTROL, FlxKey.Y], [FlxKey.CONTROL, FlxKey.SHIFT, FlxKey.Z]],
					onSelect: _edit_redo
				},
				null,
				{
					label: "Copy",
					keybind: [FlxKey.CONTROL, FlxKey.C],
					onSelect: _edit_copy
				},
				{
					label: "Paste",
					keybind: [FlxKey.CONTROL, FlxKey.V],
					onSelect: _edit_paste
				},
				null,
				{
					label: "Cut",
					keybind: [FlxKey.CONTROL, FlxKey.X],
					onSelect: _edit_cut
				},
				{
					label: "Delete",
					keybind: [FlxKey.DELETE],
					onSelect: _edit_delete
				},
				null,
				{
					label: "Shift Selection Left",
					keybind: [FlxKey.SHIFT, FlxKey.LEFT],
					onSelect: _edit_shiftleft
				},
				{
					label: "Shift Selection Right",
					keybind: [FlxKey.SHIFT, FlxKey.RIGHT],
					onSelect: _edit_shiftright
				}
			]
		},
		{
			label: "Modchart",
			childs: [
				{
					label: "Edit Timeline Items",
					onSelect: _modchart_edititems
				}
			]
		},
		{
			label: "View",
			childs: [
				{
					label: "Fullscreen",
					keybind: [FlxKey.F],
					onSelect: _view_fullscreen
				},
				{
					label: "Swap Scroll",
					onSelect: _view_downscroll
				},
				{
					label: "Player Falling Notes: On",
					onSelect: makeArrowPreviewToggle(true)
				},
				{
					label: "Opponent Falling Notes: On",
					onSelect: makeArrowPreviewToggle(false)
				},
				null,
				{
					label: "Reset Stage View",
					onSelect: _view_resetStage
				},
				{
					label: "Reset Timeline View",
					onSelect: _view_resetTimeline
				}
			]
		},
		{
			label: "Song",
			childs: [
				{
					label: "Go back to the start",
					keybind: [FlxKey.HOME],
					onSelect: _song_start
				},
				{
					label: "Go to the end",
					keybind: [FlxKey.END],
					onSelect: _song_end
				},
				null,
				{
					label: "Mute instrumental",
					onSelect: _song_muteinst
				},
				{
					label: "Mute voices",
					onSelect: _song_mutevoices
				}
			]
		},
		{
			label: "Playback",
			childs: [
				{
					label: "Play/Pause",
					keybind: [FlxKey.SPACE],
					onSelect: _playback_play
				},
				null,
				{
					label: "↑ Speed 25%",
					onSelect: _playback_speed_raise
				},
				{
					label: "Reset Speed",
					onSelect: _playback_speed_reset
				},
				{
					label: "↓ Speed 25%",
					onSelect: _playback_speed_lower
				},
				null,
				{
					label: "Go back a section",
					keybind: [FlxKey.A],
					onSelect: _playback_back
				},
				{
					label: "Go forward a section",
					keybind: [FlxKey.D],
					onSelect: _playback_forward
				}
			]
		},
		{
			label: "Help",
			childs: [
				{
					label: "Mouse Controls",
					onSelect: _help_mouseControls
				},
				{
					label: "Keyboard Shortcuts",
					onSelect: _help_keyboardShortcuts
				}
			]
		},
		{
			label: "Snap >",
			childs: [
				{
					label: "wha",
					onSelect: function() {}
				}
			]
		}
	];

	camGame = FlxG.camera;

	camHUD = new HudCamera();
	camHUD.bgColor = 0;
	camHUD.downscroll = downscroll;
	FlxG.cameras.add(camHUD);

	camOther = new FlxCamera();
	camOther.bgColor = 0;
	FlxG.cameras.add(camOther);

	camEditor = new FlxCamera();
	camEditor.bgColor = 0;
	FlxG.cameras.add(camEditor);

	camEditorTop = new FlxCamera();
	camEditorTop.bgColor = 0;
	FlxG.cameras.add(camEditorTop);

	topMenuSpr = new UITopMenu(topMenu);
	topMenuSpr.scrollFactor.set(1,1);
	topMenuSpr.cameras = [camEditorTop];
	add(topMenuSpr);

	quants.reverse();
	for (quant in quants) {
		var button = new CharterQuantButton(0, 0, quant);
		button.cameras = [camEditorTop];
		button.onClick = () -> {setquant(button.quant);};
		add(button);
		quantButtons.push(button);
	}
	quants.reverse();
	
	buildSnapsUI();

	camTimelineList = new FlxCamera(0, 720/2, 200, 720/2);
	camTimelineList.bgColor = 0;
	FlxG.cameras.add(camTimelineList);

	camTimelineValueList = new FlxCamera(200, 720/2, 50, 720/2);
	camTimelineValueList.bgColor = 0;
	FlxG.cameras.add(camTimelineValueList);

	camTimeline = new FlxCamera(250, 720/2, 1280-250, 720/2);
	camTimeline.bgColor = 0;
	FlxG.cameras.add(camTimeline);

	//bg = new FlxSprite();
	//bg.loadGraphic(Paths.image('menus/menuBG'));
	//bg.color = 0xFF777777;
	//add(bg);
	//bg.cameras = [camGame];

	if (PlayState.SONG.stage == null) PlayState.SONG.stage = "mainStage";
	loadStagePreview();
	editorCamZoom = defaultCamZoom;
	initEditorCamera();

	FlxG.mouse.visible = true;

	createStrumlines();

	songPosInfo = new UIText(FlxG.width - 30 - 400, 35, 400, "00:00\nBeat: 0\nStep: 0\nMeasure: 0\nBPM: 0\nTime Signature: 4/4");
	songPosInfo.alignment = "right";
	songPosInfo.cameras = [camEditor];
	songPosInfo.scrollFactor.set(0,0);
	if (!stagePreviewMode) add(songPosInfo);

	timelineWindow = new UIWindow(0,720-320, 1280,320, "Timeline");
	timelineWindow.cameras = [camEditor];
	add(timelineWindow);
	
	timelineScrollBar = new ModchartTimelineHorizontalScrollBar(250, timelineWindow.y+5, 1000, 0, 10, 1280-270, 20);
	timelineScrollBar.cameras = [camEditor];
	timelineScrollBar.onChange = function(v) {
		if (!FlxG.sound.music.playing)
			Conductor.songPosition = Conductor.stepToMs(v) + Conductor.offset;
	}
	add(timelineScrollBar);

	hoverBox = new FlxSprite(-100,0);
	hoverBox.makeGraphic(1,1);
	hoverBox.setGraphicSize(ROW_SIZE_X,ROW_SIZE_Y);
	hoverBox.updateHitbox();
	hoverBox.cameras = [camTimeline];
	
	loadSong();
	loadEvents(false);
	buildXMLFromEvents();

	var valueBG = new FlxSprite(0,0);
	valueBG.makeGraphic(1,1);
	valueBG.setGraphicSize(50,1280);
	valueBG.updateHitbox();
	valueBG.color = 0xff302e32;
	valueBG.cameras = [camTimelineValueList];
	valueBG.scrollFactor.set();
	add(valueBG);

	timelineUIBG.cameras = [camTimeline, camTimelineList, camTimelineValueList];
	timelineUIBG.scrollFactor.set(0, 1);
	add(timelineUIBG);
	timelineUINameText.cameras = [camTimelineList];
	add(timelineUINameText);
	timelineUIValueText.cameras = [camTimelineValueList];
	add(timelineUIValueText);
	createTimelineUI();
	createEventBrowser();

	var line = new FlxSprite(200-2,0);
	line.makeGraphic(1,1);
	line.setGraphicSize(2,1280);
	line.updateHitbox();
	line.cameras = [camTimelineList];
	line.scrollFactor.set();
	add(line);

	var line2 = new FlxSprite(50-2,0);
	line2.makeGraphic(1,1);
	line2.setGraphicSize(2,1280);
	line2.updateHitbox();
	line2.cameras = [camTimelineValueList];
	line2.scrollFactor.set();
	add(line2);

	sectionSeparator = new FlxBackdrop(null, FlxAxes.X, 0, 0);
	sectionSeparator.x = -2;

	beatSeparator = new FlxBackdrop(null, FlxAxes.X, 0, 0);
	beatSeparator.x = -1;

	for(sep in [sectionSeparator, beatSeparator]) {
		sep.makeSolid(1, 1, -1);
		sep.alpha = 0.5;
		sep.scrollFactor.set(1, 0);
		sep.scale.set(sep == sectionSeparator ? 4 : 2, 720/2);
		sep.cameras = [camTimeline];
		sep.updateHitbox();
	}
	add(beatSeparator);
	add(sectionSeparator);

	add(hoverBox);

	timelineEventRenderer = new ModchartTimelineEventRenderer();
	add(timelineEventRenderer);
	timelineEventRenderer.cameras = [camTimeline];

	selectionBox = new UISliceSprite(0, 0, 2, 2, 'editors/ui/selection');
	selectionBox.visible = false;
	selectionBox.scrollFactor.set(1, 1);
	selectionBox.incorporeal = true;
	selectionBox.cameras = [camTimeline];
	add(selectionBox);
}

function createTimelineUI() {
	timelineUIBG.clear();
	timelineUINameText.clear();
	timelineUIValueText.clear();
	timelineUIList = [];

	for (i => name in timelineList) {
		var bg = new FlxSprite(0,(ROW_SIZE_Y*i));
		bg.makeGraphic(1,1);
		bg.setGraphicSize(1280,ROW_SIZE_Y);
		bg.updateHitbox();
		bg.cameras = [camTimeline, camTimelineList, camTimelineValueList];
		bg.scrollFactor.set(0, 1);
		bg.color = i % 2 == 1 ? 0xFF272727 : 0xFF545454;
		timelineUIBG.add(bg);

		var text = new UIText(10, (ROW_SIZE_Y*i),0, name, 15);
		text.cameras = [camTimelineList];
		timelineUINameText.add(text);

		var valueText = new UIText(10, (ROW_SIZE_Y*i),0, "-", 15);
		valueText.cameras = [camTimelineValueList];
		timelineUIValueText.add(valueText);

		timelineUIList.push({
			bg: bg,
			nameText: text,
			valueText: valueText
		});
	}

	for (grp in timelineGroups) {
		grp.bg = new FlxSprite(0, ROW_SIZE_Y * grp.startIndex);
		grp.bg.makeGraphic(1,1);
		grp.bg.setGraphicSize(1280, ROW_SIZE_Y * (grp.endIndex - grp.startIndex));
		grp.bg.updateHitbox();
		grp.bg.cameras = [camTimeline, camTimelineList, camTimelineValueList];
		grp.bg.scrollFactor.set(0, 1);
		grp.bg.color = grp.color;
		grp.bg.alpha = 0.15;
		timelineUIBG.add(grp.bg);
	}
}

function createEventBrowser() {
	if (eventBrowserButton != null) {
		remove(eventBrowserButton);
		eventBrowserButton.destroy();
	}

	var options:Array<Dynamic> = [];
	for (i in 0...timelineItems.length) {
		var item = timelineItems[i];
		if (item.type != "shaderEffect")
			options.push(makeEventBrowserOption(timelineList[i], item));
	}
	var shaderScript = eventScripts.get("shaderEffect");
	if (shaderScript != null) {
		var shaderOptions:Array<Dynamic> = [];
		for (shaderName in shaderScript.call("getShaderNames", [])) {
			shaderOptions.push(makeShaderEventOption(shaderName));
		}
		if (shaderOptions.length > 0)
			options.push({label: "Shaders", childs: shaderOptions});
	}
	if (options.length == 0)
		options.push({label: "No timeline events available"});

	eventBrowserButton = new UIButton(110, timelineWindow.y + 3, "Add Event", function() {
		var mouse = FlxG.mouse.getScreenPosition(camEditorTop);
		UIState.state.openContextMenu(options, null, mouse.x, mouse.y);
	}, 110);
	eventBrowserButton.cameras = [camEditorTop];
	add(eventBrowserButton);
}

function ensureShaderTimelineItem(shaderName:String) {
	if (timelineIndexMap.exists(shaderName))
		return timelineItems[timelineIndexMap.get(shaderName)];

	var item = createTimelineItem(shaderName, "shaderEffect", null);
	item.shaderName = shaderName;
	return item;
}

function addShaderEvent(shaderName:String) {
	var item = ensureShaderTimelineItem(shaderName);
	createTimelineUI();
	addEvent(quantStep(curStepFloat), item, shaderName);
}

function makeShaderEventOption(shaderName:String):Dynamic {
	return {
		label: shaderName,
		onSelect: (_) -> addShaderEvent(shaderName)
	};
}

function makeEventBrowserOption(label:String, item:Dynamic, ?shaderName:String):Dynamic {
	return {
		label: label,
		onSelect: (_) -> addEvent(quantStep(curStepFloat), item, shaderName)
	};
}

// NE: the CNE multikeyData layout does not exist here. Receptors use
// NightEngine's default note skin and 4 directions (StrumNote), mirroring the
// play state, while the falling-note preview reads the chart notes directly.
public var strumNoteColors:Array<String> = ["purple", "blue", "green", "red"];
var receptorHitAt:Array<Array<Float>> = [];
var _songStrumlines:Dynamic = null;

function createStrumlines() {
	strumLines = [];
	arrowNotePreviews = [];
	receptorHitAt = [];

	_songStrumlines = PlayState.SONG.strumLines;
	if (_songStrumlines == null) _songStrumlines = Reflect.field(PlayState.SONG, "strumines");
	if (_songStrumlines == null) return;

	for (i in 0..._songStrumlines.length) {
		var strumLine = _songStrumlines[i];
		strumLines.push([]);
		receptorHitAt.push([]);
		if (strumLine == null) continue;

		var strumScale:Float = strumLine.strumScale == null ? 1 : strumLine.strumScale;
		var strOffset:Float = strumLine.strumLinePos == null
			? (strumLine.type == 1 ? 0.75 : 0.25)
			: strumLine.strumLinePos;
		var startingPos:FlxPoint = strumLine.strumPos == null ?
			FlxPoint.get(
				(FlxG.width * strOffset) - ((Note.swagWidth * strumScale) * 2),
				50
			) :
			FlxPoint.get(
				strumLine.strumPos[0] == 0
					? ((FlxG.width * strOffset) - ((Note.swagWidth * strumScale) * 2))
					: strumLine.strumPos[0],
				strumLine.strumPos[1]
			);

		var player:Int = strumLine.type == 1 ? 1 : 0;
		var lineVisible:Bool = strumLine.visible != false;

		for (dir in 0...4) {
			var babyArrow = new StrumNote(startingPos.x + (Note.swagWidth * strumScale * dir), startingPos.y, dir, player);
			babyArrow.setGraphicSize(Std.int(babyArrow.width * strumScale));
			babyArrow.updateHitbox();
			babyArrow.scrollFactor.set();
			babyArrow.cameras = [camHUD];
			babyArrow.visible = lineVisible;
			if (!stagePreviewMode)
				add(babyArrow);
			strumLines[i].push(babyArrow);
			receptorHitAt[i].push(-100000.0);
		}

		if (!stagePreviewMode && lineVisible && strumLine.notes != null) {
			var scrollSpeed:Float = strumLine.scrollSpeed != null
				? strumLine.scrollSpeed
				: (PlayState.SONG.speed != null ? PlayState.SONG.speed : 1);
			for (note in strumLine.notes) {
				if (note == null || note.time == null) continue;
				var lane:Dynamic = note.noteData != null ? note.noteData : note.id;
				if (lane == null) continue;
				if (lane < 0 || lane >= strumLines[i].length) continue;

				var noteArrow = new FlxSprite();
				noteArrow.frames = Paths.getFrames(Note.defaultNoteSkin);
				noteArrow.antialiasing = true;
				noteArrow.animation.addByPrefix("scroll", strumNoteColors[lane] + "0");
				noteArrow.animation.play("scroll");
				noteArrow.setGraphicSize(Std.int(noteArrow.width * strumScale));
				noteArrow.updateHitbox();
				noteArrow.scrollFactor.set();
				noteArrow.cameras = [camHUD];
				add(noteArrow);
				arrowNotePreviews.push({
					sprite: noteArrow,
					receptor: strumLines[i][lane],
					strumIndex: i,
					lane: lane,
					time: note.time,
					scrollSpeed: scrollSpeed,
					strumType: strumLine.type,
					hit: false
				});
			}
		}
	}
	updateArrowPreview();
}

function makeArrowPreviewToggle(player:Bool):Dynamic {
	return function(option:Dynamic) {
		if (player) {
			showPlayerArrowPreview = !showPlayerArrowPreview;
			option.label = "Player Falling Notes: " + (showPlayerArrowPreview ? "On" : "Off");
		} else {
			showOpponentArrowPreview = !showOpponentArrowPreview;
			option.label = "Opponent Falling Notes: " + (showOpponentArrowPreview ? "On" : "Off");
		}
		if (option.button != null && option.button.label != null) option.button.label.text = option.label;
		updateArrowPreview();
	};
}

function updateArrowPreview() {
	var currentTime = Conductor.songPosition;
	var hitWindow = Conductor.stepCrochet * 0.5;

	if (_songStrumlines != null) {
		for (i in 0...strumLines.length) {
			if (i >= _songStrumlines.length) continue;
			var strumLine = _songStrumlines[i];
			if (strumLine == null) continue;
			var strumType = strumLine.type;
			var visible = strumType == 1 ? showPlayerArrowPreview : (strumType == 0 ? showOpponentArrowPreview : true);
			for (j in 0...strumLines[i].length) {
				var arrow = strumLines[i][j];
				arrow.visible = visible;
				if (receptorHitAt[i] != null && receptorHitAt[i][j] != null
					&& currentTime - receptorHitAt[i][j] > 200)
					arrow.playAnim("static");
			}
		}
	}

	for (preview in arrowNotePreviews) {
		var sprite:FlxSprite = preview.sprite;
		var receptor:Dynamic = preview.receptor;
		var strumType = preview.strumType;
		var enabled = strumType == 1 ? showPlayerArrowPreview : (strumType == 0 ? showOpponentArrowPreview : true);
		var delta = preview.time - currentTime;
		sprite.x = receptor.x + (receptor.width - sprite.width) * 0.5;
		sprite.y = receptor.y + (receptor.height - sprite.height) * 0.5
			+ delta * 0.45 * preview.scrollSpeed;
		var screenY = downscroll ? camHUD.height - sprite.y - sprite.height : sprite.y;
		sprite.visible = enabled && delta > 0 && screenY >= -sprite.height && screenY <= camHUD.height;

		if (currentTime < preview.time) preview.hit = false;
		if (enabled && !preview.hit && currentTime >= preview.time && currentTime <= preview.time + hitWindow) {
			receptor.playAnim("confirm");
			if (receptorHitAt[preview.strumIndex] != null)
				receptorHitAt[preview.strumIndex][preview.lane] = currentTime;
			preview.hit = true;
		}
	}
}
var _fullscreen = false;
var _timelineScrollY = 0;
var __crochet:Float = 0;
var __firstFrame:Bool = true;
var curStepFloat:Float = 0;
var curStep:Int = 0;
var curBeat:Int = 0;
var curMeasure:Int = 0;
// NE Conductor has no time-signature fields; keep the editor's 4/4 defaults.
var beatsPerMeasure:Int = 4;
var stepsPerBeat:Int = 4;
function update(elapsed) {
	// NE: Conductor has no curStepFloat/curBeatFloat fields; mirror them locally.
	curStepFloat = Conductor.curDecStep;
	curStep = Conductor.curStep;
	curBeat = Conductor.curBeat;
	curMeasure = Math.floor(Conductor.curDecBeat / 4);

	ROW_SIZE_X = CoolUtil.fpsLerp(ROW_SIZE_X, targetRowSizeX, 0.2);
	ROW_SIZE_Y = CoolUtil.fpsLerp(ROW_SIZE_Y, targetRowSizeY, 0.2);

	if (FlxG.sound.music.playing || __firstFrame) {
		conductorSprY = curStepFloat * ROW_SIZE_X;
	} else {
		conductorSprY = CoolUtil.fpsLerp(conductorSprY, curStepFloat * ROW_SIZE_X, __firstFrame ? 1 : 1/3);
	}
	timelineEventRenderer.currentStep = conductorSprY/ROW_SIZE_X;

	updateUI();
	updateInputs();

	__crochet = ((60 / Conductor.bpm) * 1000);
	if (timelineWindow.hovered) {
		if (FlxG.keys.pressed.CONTROL) {
			if (FlxG.mouse.wheel != 0.0) {
				targetRowSizeX += FlxG.mouse.wheel * 2;
				if (targetRowSizeX < 4) targetRowSizeX = 4;
				if (targetRowSizeX > 100) targetRowSizeX = 100;
			}
		} else {
			_timelineScrollY += (FlxG.keys.pressed.SHIFT ? 8.0 : 1.0) * -FlxG.mouse.wheel * ROW_SIZE_Y;
			_timelineScrollY = FlxMath.bound(_timelineScrollY, 0, Math.max(0, 30 + (ROW_SIZE_Y*timelineList.length) - 720/2.25));
			camTimelineValueList.scroll.y = camTimeline.scroll.y = camTimelineList.scroll.y = CoolUtil.fpsLerp(camTimelineList.scroll.y, _timelineScrollY, 0.15);
		}
	} else if (!timelineWindow.hovered) {
		if (FlxG.keys.pressed.CONTROL && FlxG.mouse.wheel != 0) {
			editorCamZoom += FlxG.mouse.wheel * 0.1 * editorCamZoom;
			editorCamZoom = FlxMath.bound(editorCamZoom, EDITOR_CAM_ZOOM_MIN, EDITOR_CAM_ZOOM_MAX);
		} else if (!FlxG.sound.music.playing) {
			Conductor.songPosition -= __crochet*0.25 * (FlxG.keys.pressed.SHIFT ? 8.0 : 1.0) * FlxG.mouse.wheel;
		}
	}

	//trace(_timelineScrollY);

	var songLength = FlxG.sound.music.length;
	if (FlxG.sound.music.playing) {
		// NE's Conductor only advances songPosition inside PlayState; the editor
		// has to follow the music itself so the timeline keeps scrolling.
		Conductor.songPosition = FlxG.sound.music.time + Conductor.offset;
	} else {
		Conductor.songPosition = FlxMath.bound(Conductor.songPosition, 0, songLength);
	}
	if (FlxG.sound.music.time >= songLength) {
		FlxG.sound.music.pause();
		vocals.pause();
		//for (strumLine in strumLines.members) strumLine.vocals.pause();
	}

	songPosInfo.text = CoolUtil.timeToStr(Conductor.songPosition) + '/' + CoolUtil.timeToStr(songLength)
		+ '\nStep: ' + curStep
		+ '\nBeat: ' + curBeat
		+ '\nMeasure: ' + curMeasure
		+ '\nBPM: ' + Conductor.bpm;


	camGame.zoom = CoolUtil.fpsLerp(camGame.zoom, editorCamZoom, 0.15);
	camHUD.zoom = CoolUtil.fpsLerp(camHUD.zoom, 1, 0.05);

	updateEvents();
	updateArrowPreview();

	timelineEventRenderer.events = events;
	timelineEventRenderer.timelineItems = timelineItems;
}

function updateUI() {
	camTimeline.scroll.x = conductorSprY;
	sectionSeparator.spacing.x = ((ROW_SIZE_X/4) * beatsPerMeasure * stepsPerBeat) - 1;
	beatSeparator.spacing.x = ((ROW_SIZE_X/2) * stepsPerBeat) - 1;
	
	var lastCamScale = camGame.flashSprite.scaleX;
	var camScale = _fullscreen ? 1.0 : 0.5;
	var newScale = CoolUtil.fpsLerp(camGame.flashSprite.scaleX, camScale, 0.15);
	if (Math.abs(camScale-newScale) < 0.01) newScale = camScale;
	camGame.flashSprite.scaleX = camGame.flashSprite.scaleY = camOther.flashSprite.scaleX = camOther.flashSprite.scaleY = camHUD.flashSprite.scaleX = camHUD.flashSprite.scaleY = newScale;
	

	if (camGame.flashSprite.scaleX != lastCamScale) {
		ShaderResizeFix.fixSpriteShaderSize(camGame.flashSprite);
		ShaderResizeFix.fixSpriteShaderSize(camHUD.flashSprite);
		ShaderResizeFix.fixSpriteShaderSize(camOther.flashSprite);
	}

	camGame.y = camHUD.y = camOther.y = ((-720/4)+32) * (-((camGame.flashSprite.scaleX-0.5)*2)+1);
	camEditor.scroll.y = CoolUtil.fpsLerp(camEditor.scroll.y, _fullscreen ? -720/2 : 0, 0.15);
	camEditorTop.scroll.y = CoolUtil.fpsLerp(camEditorTop.scroll.y, _fullscreen ? 100 : 0, 0.15);
	camTimelineValueList.y = camTimelineList.y = camTimeline.y = ((-camEditor.scroll.y) + 720/2) + 30 + 40;

	timelineScrollBar.visibleRange = (1280-250)/ROW_SIZE_X;
	timelineScrollBar.scrollStart = curStepFloat - (timelineScrollBar.visibleRange / 2);

	if (topMenuSpr.members[snapIndex] != null) {
		var snapButton = topMenuSpr.members[snapIndex];
		var lastButtonX = snapButton.x + snapButton.bWidth + 100;

		var buttonI:Int = 0;
		for (button in quantButtons) {
			button.visible = ((button.quant == quant) ||
				(button.quant == quants[FlxMath.wrap(quants.indexOf(quant)-1, 0, quants.length-1)]) ||
				(button.quant == quants[FlxMath.wrap(quants.indexOf(quant)+1, 0, quants.length-1)]));
			button.selectable = button.visible;
			if (!button.visible) continue;

			button.x = lastButtonX -= button.bWidth;
			button.framesOffset = button.quant == quant ? 9 : 0;
			button.alpha = button.quant == quant ? 1 : (button.hovered ? 0.4 : 0);
		}
		//snapButton.x = (lastButtonX -= snapButton.bWidth)-10;
	}
	
}
function initEditorCamera() {
	if (stage == null) {
		// NE preview stages have no Stage object; keep the stage XML camera hints.
		var focusX:Null<Float> = null;
		var focusY:Null<Float> = null;
		var stageXML:Dynamic = Reflect.field(PlayState, "stageXML");
		if (stageXML != null) {
			if (stageXML.exists("startCamPosX")) focusX = Std.parseFloat(stageXML.get("startCamPosX"));
			if (stageXML.exists("startCamPosY")) focusY = Std.parseFloat(stageXML.get("startCamPosY"));
		}
		editorCamZoom = defaultCamZoom;
		camGame.zoom = editorCamZoom;
		if (focusX != null && focusY != null) camGame.focusOn(FlxPoint.get(focusX, focusY));
		return;
	}

	var focusX:Null<Float> = null;
	var focusY:Null<Float> = null;

	if (stage.stageXML != null) {
		if (stage.stageXML.exists("startCamPosX"))
			focusX = Std.parseFloat(stage.stageXML.get("startCamPosX"));
		if (stage.stageXML.exists("startCamPosY"))
			focusY = Std.parseFloat(stage.stageXML.get("startCamPosY"));
	}

	if (focusX != null && focusY != null)
		camGame.focusOn(FlxPoint.get(focusX, focusY));

	editorCamZoom = defaultCamZoom;
	camGame.zoom = editorCamZoom;
}

function updateInputs() {
	var handledTimelineEventRelease = false;

	if(FlxG.keys.justPressed.ANY && currentFocus == null)
		UIUtil.processShortcuts(topMenu);

	timelineEventRenderer.visible = !_fullscreen;
	if (_fullscreen) return;

	if (FlxG.mouse.justPressedRight && timelineWindow.hovered) {
		var nameMouse = FlxG.mouse.getWorldPosition(camTimelineList);
		var lineIndex = Math.floor(nameMouse.y / ROW_SIZE_Y);
		if (nameMouse.x >= 0 && nameMouse.x < camTimelineList.width
			&& lineIndex >= 0 && lineIndex < timelineItems.length
			&& timelineItems[lineIndex].type == "shaderEffect") {
			openShaderLineDeleteConfirmation(timelineItems[lineIndex].name);
			return;
		}
	}

	updateSceneTransformMouseInput();
	timelineScrollBar.active = !isDragging && sceneTransformMouseEvent == null && timelineDragEvents == null;
	

	//if (timelineWindow.hovered) {
		var mousePos = FlxG.mouse.getWorldPosition(camTimeline);
		if (FlxG.mouse.justPressed && timelineWindow.hovered) {
			dragStartPos = FlxG.mouse.getWorldPosition(camTimeline);
			timelineDragClickedEvent = getTimelineEventAt(mousePos);
			timelineDragWasMultiSelect = FlxG.keys.pressed.CONTROL;
			isDragging = false;
			timelineDragEvents = null;
			if (timelineDragClickedEvent != null) {
				if (FlxG.keys.pressed.CONTROL) {
					if (!selectedEvents.contains(timelineDragClickedEvent))
						selectEvent(timelineDragClickedEvent, false);
				} else if (!selectedEvents.contains(timelineDragClickedEvent)) {
					selectEvent(timelineDragClickedEvent, true);
				}
				timelineDragEvents = selectedEvents.copy();
				timelineDragStartSteps = [];
				for (event in timelineDragEvents)
					timelineDragStartSteps.push(event.step);
				timelineDragHistory = captureEventHistory();
				timelineDragStartX = mousePos.x;
				timelineDragDidMove = false;
			}
		} else if (FlxG.mouse.justReleased) {
			if (timelineDragEvents != null) {
				handledTimelineEventRelease = true;
				if (timelineDragDidMove) {
					recordEventHistory(timelineDragHistory);
					sortAllEvents();
					refreshEventTimings();
				} else if (timelineDragClickedEvent != null && !timelineDragWasMultiSelect) {
					editEvent(timelineDragClickedEvent, false);
				}
				timelineDragEvents = null;
				timelineDragStartSteps = [];
				timelineDragHistory = null;
				timelineDragClickedEvent = null;
				timelineDragWasMultiSelect = false;
			} else if (isDragging) {
				resetSelection();
				for (e in events) {
					if (!selectedEvents.contains(e)) {
						var x = e.step * ROW_SIZE_X;
						var y = e.timelineIndex * ROW_SIZE_Y;
						if ((selectionBox.x + selectionBox.bWidth > x) && (selectionBox.x < x + 20) && 
							(selectionBox.y + selectionBox.bHeight > y) && (selectionBox.y < y + 20)) {
							selectEvent(e, false);
						}
					}
				}
			}
			dragStartPos = null;
		}

		hoverBox.x = quantStep(mousePos.x / ROW_SIZE_X) * ROW_SIZE_X;
		hoverBox.y = Math.floor(mousePos.y / ROW_SIZE_Y) * ROW_SIZE_Y;

		selectionBox.visible = false;

		if (dragStartPos != null) {
			if (timelineDragEvents == null && FlxG.mouse.pressed && (Math.abs(mousePos.x - dragStartPos.x) > 20 || Math.abs(mousePos.y - dragStartPos.y) > 20)) {
				isDragging = true;
			}
		}
		if (timelineDragEvents != null && FlxG.mouse.pressed) {
			var deltaX = mousePos.x - timelineDragStartX;
			if (Math.abs(deltaX) > 4) timelineDragDidMove = true;
			if (timelineDragDidMove) {
				var deltaSteps = quantStep(deltaX / ROW_SIZE_X);
				for (i in 0...timelineDragEvents.length)
					timelineDragEvents[i].step = Math.max(0, quantStep(timelineDragStartSteps[i] + deltaSteps));
			}
		}
		if (FlxG.mouse.pressed && dragStartPos != null && isDragging) {
			selectionBox.visible = true;
			selectionBox.x = Math.min(mousePos.x, dragStartPos.x);
			selectionBox.y = Math.min(mousePos.y, dragStartPos.y);
			selectionBox.bWidth = Std.int(Math.abs(mousePos.x - dragStartPos.x));
			selectionBox.bHeight = Std.int(Math.abs(mousePos.y - dragStartPos.y));
		}

		timelineEventRenderer.stepWidth = ROW_SIZE_X;
		timelineEventRenderer.rowHeight = ROW_SIZE_Y;
		timelineEventRenderer.timelineScrollY = camTimeline.scroll.y;


		if (FlxG.mouse.justReleased && !handledTimelineEventRelease && timelineDragEvents == null && !isDragging && timelineWindow.hovered) {
			var clickedEvent = getTimelineEventAt(mousePos);
			if (FlxG.keys.pressed.CONTROL) {
				if (clickedEvent != null) {
					selectEvent(clickedEvent, false);
				}
			} else {
				if (clickedEvent == null) {
					var step = quantStep((mousePos.x)/ROW_SIZE_X);
					var timelineIndex = Math.floor(mousePos.y / ROW_SIZE_Y);
					if (timelineIndex > -1 && timelineIndex < timelineList.length) {
						addEvent(step, timelineItems[timelineIndex]);
					}
				}
			}
		}

		if (FlxG.mouse.justReleased) {
			isDragging = false;
		}
	//}

	
}

function openShaderLineDeleteConfirmation(lineName:String) {
	var mouse = FlxG.mouse.getScreenPosition(camEditorTop);
	UIState.state.openContextMenu([{
		label: '¿Seguro que quieres borrar la línea "$lineName"?',
		childs: [
			{
				label: "Sí, borrar línea y eventos",
				onSelect: (_) -> deleteShaderTimelineLine(lineName)
			},
			{label: "Cancelar"}
		]
	}], null, mouse.x, mouse.y);
}

function deleteShaderTimelineLine(lineName:String) {
	if (!timelineIndexMap.exists(lineName)) return;
	var lineIndex = timelineIndexMap.get(lineName);
	var item = timelineItems[lineIndex];
	if (item == null || item.type != "shaderEffect") return;

	for (event in events.copy()) {
		if (callEventScriptFromEvent(event, "getItemName", [event]) != lineName) continue;
		removeGifPreview(event);
		events.remove(event);
	}

	timelineItems.splice(lineIndex, 1);
	timelineList.splice(lineIndex, 1);
	timelineIndexMap.clear();
	timelineIndexMap.set("", -1);
	for (i in 0...timelineItems.length)
		timelineIndexMap.set(timelineItems[i].name, i);

	for (group in timelineGroups) {
		if (lineIndex < group.startIndex) {
			group.startIndex--;
			group.endIndex--;
		} else if (lineIndex < group.endIndex) {
			group.endIndex--;
		}
	}
	timelineGroups = [for (group in timelineGroups) if (group.startIndex < group.endIndex) group];

	resetSelection();
	sortAllEvents();
	refreshEventTimings();
	createTimelineUI();
	updateSceneCopiesPreview(conductorSprY / ROW_SIZE_X);
	updateSceneTransformPreview(conductorSprY / ROW_SIZE_X);
	updateGifLayerPreview(conductorSprY / ROW_SIZE_X);
	updateShaderEffectPreview(conductorSprY / ROW_SIZE_X);
	var lineEventFilter = (event) -> callEventScriptFromEvent(event, "getItemName", [event]) != lineName;
	undoHistory = [for (snapshot in undoHistory) snapshot.filter(lineEventFilter)];
	redoHistory = [for (snapshot in redoHistory) snapshot.filter(lineEventFilter)];
}

function quantStep(step:Float):Float {
	var stepMulti:Float = 1/(quant/16);
	return Math.floor(step/stepMulti) * stepMulti;
}

function getTimelineEventAt(mousePos:FlxPoint) {
	for (i in timelineEventRenderer.getVisibleEventStartIndex()...timelineEventRenderer.getVisibleEventEndIndex()) {
		var event = events[i];
		var x = event.step * ROW_SIZE_X;
		var y = event.timelineIndex * ROW_SIZE_Y;
		if (mousePos.x >= x && mousePos.x < x + 20 && mousePos.y >= y && mousePos.y < y + 20)
			return event;
	}
	return null;
}

function quantStepRounded(step:Float, ?roundRatio:Float = 0.5):Float {
	var stepMulti:Float = 1/(quant/16);
	return ratioRound(step/stepMulti, roundRatio) * stepMulti;
}

function addEvent(step, item, ?shaderName:String) {
	var historyBefore = captureEventHistory();
	updateEvents(step);
	var e = callEventScriptFromItem(item, "createEventEditor", [item.name, step, item]);
	if (e != null) {
		if (shaderName != null && e.type == "shaderEffect") e.shaderName = shaderName;
		SortedArrayUtil.addSorted(events, e, function(n){return n.step;});
		refreshEventTimings();

		editEvent(e, true, historyBefore);
	}
	resetSelection();
}

function editEvent(e, justPlaced:Bool, ?historyBefore:Array<Dynamic>) {
	if (historyBefore == null) historyBefore = captureEventHistory();
	CURRENT_EVENT = e;
	EVENT_EDIT_EVENT_SCRIPT = eventScripts.get(e.type);
	EVENT_EDIT_CALLBACK = function() {
		recordEventHistory(historyBefore);
		removeGifPreview(e);
		refreshEventTimings();
	}
	EVENT_EDIT_CANCEL_CALLBACK = function() {
		if (justPlaced) {
			removeGifPreview(e);
			events.remove(e);
			e = null;
		}
		
		refreshEventTimings();
	}
	EVENT_DELETE_CALLBACK = function() {
		recordEventHistory(historyBefore);
		removeGifPreview(e);
		if (selectedEvents.contains(e)) selectedEvents.remove(e);
		events.remove(e);
		e = null;
		
		refreshEventTimings();
	}
	var win = new UISubstateWindow(true, 'ModchartEventEditSubstate');
	FlxG.sound.music.pause();
	vocals.pause();
	UIUtil.openSubState(win);
}

function loadSong() {
	// CNE Conductor.setupSong -> NE mapBPMChanges + bpm
	Conductor.mapBPMChanges(PlayState.SONG);
	Conductor.bpm = PlayState.SONG.bpm;

	// CNE CoolUtil.setMusic -> NE manual FlxSound load
	var musicSound = new FlxSound();
	musicSound.loadEmbedded(Paths.inst(PlayState.SONG.song, true, Difficulty.getString(null, false)));
	if (FlxG.sound.music != null) FlxG.sound.music.stop();
	FlxG.sound.music = musicSound;
	FlxG.sound.list.add(musicSound);
	if (PlayState.SONG.needsVoices != false) { // null or true
		vocals = new FlxSound();
		vocals.loadEmbedded(Paths.voices(PlayState.SONG.song, 'Player', true, Difficulty.getString(null, false)));
	} else
		vocals = new FlxSound();
	vocals.group = FlxG.sound.defaultMusicGroup;

	// The editor is entered from menus whose music position is still in the
	// Conductor; start the edited song from the beginning.
	Conductor.songPosition = 0;

	timelineScrollBar.timelineLength = Conductor.getStep(FlxG.sound.music.length);
}

function loadDefaults() {
	for (name => script in itemScripts) {
		script.call("setupDefaultsEditor", []);
	}
}

// Converts the old NE modchart format (Init events: initShader/setCameraShader/
// setShaderProperty) into the Shader/Property nodes the shader item scripts read.
function migrateLegacyModchartXML() {
	if (xml == null) return;

	var legacy = false;
	for (list in xml.elementsNamed("Init")) {
		for (event in list.elementsNamed("Event")) {
			var type = event.get("type");
			if (type == "initShader" || type == "setCameraShader" || type == "setShaderProperty") {
				legacy = true;
				break;
			}
		}
	}
	if (!legacy) return;
	wasLegacyModchart = true;

	var names = [];
	var files = [];
	var camGameList = [];
	var camHUDList = [];
	var camOtherList = [];
	var propNames = [];
	var propValues = [];

	for (list in xml.elementsNamed("Init")) {
		for (event in list.elementsNamed("Event")) {
			var type = event.get("type");
			var name = event.get("name");
			if (name == null) continue;
			if (type != "initShader" && type != "setCameraShader" && type != "setShaderProperty") continue;

			var i = names.indexOf(name);
			if (i < 0) {
				names.push(name);
				files.push(null);
				camGameList.push(false);
				camHUDList.push(false);
				camOtherList.push(false);
				propNames.push([]);
				propValues.push([]);
				i = names.length - 1;
			}

			switch (type) {
				case "initShader":
					files[i] = event.get("shader");
				case "setCameraShader":
					switch (event.get("camera")) {
						case "game": camGameList[i] = true;
						case "hud": camHUDList[i] = true;
						case "other": camOtherList[i] = true;
					}
				case "setShaderProperty":
					var prop = event.get("property");
					if (prop == null) continue;
					var pi = propNames[i].indexOf(prop);
					if (pi < 0) {
						propNames[i].push(prop);
						propValues[i].push(event.get("value"));
					} else {
						propValues[i][pi] = event.get("value");
					}
			}
		}
	}

	for (list in xml.elementsNamed("Events")) {
		for (event in list.elementsNamed("Event")) {
			var type = event.get("type");
			if (type != "setShaderProperty" && type != "tweenShaderProperty") continue;
			var i = names.indexOf(event.get("name"));
			if (i < 0) continue;
			var prop = event.get("property");
			if (prop != null && !propNames[i].contains(prop)) {
				propNames[i].push(prop);
				propValues[i].push("0");
			}

			if (type == "setShaderProperty") {
				// instant set -> zero-length tween, so it stays editable
				event.set("type", "tweenShaderProperty");
				event.set("time", "0");
				event.set("ease", "linear");
				if (event.get("value") != null) event.set("startValue", event.get("value"));
			} else {
				if (!event.exists("startValue")) event.set("startValue", "0");
				if (!event.exists("time")) event.set("time", "0");
				if (!event.exists("ease")) event.set("ease", "linear");
			}
		}
	}

	var initList = null;
	for (list in xml.elementsNamed("Init")) {
		initList = list;
		break;
	}
	if (initList == null) {
		initList = Xml.createElement("Init");
		xml.addChild(initList);
	}

	var oldNodes = [];
	for (node in initList.elementsNamed("Shader")) oldNodes.push(node);
	for (node in oldNodes) initList.removeChild(node);

	for (i in 0...names.length) {
		var node = Xml.createElement("Shader");
		node.set("name", names[i]);
		node.set("shader", files[i] != null ? files[i] : names[i]);
		node.set("color", "#FF00FF");
		node.set("camGame", camGameList[i] ? "true" : "false");
		node.set("camHUD", camHUDList[i] ? "true" : "false");
		node.set("camOther", camOtherList[i] ? "true" : "false");
		for (j in 0...propNames[i].length) {
			var prop = Xml.createElement("Property");
			prop.set("name", propNames[i][j]);
			prop.set("value", propValues[i][j] != null ? propValues[i][j] : "0");
			node.addChild(prop);
		}
		initList.addChild(node);
	}
}

function loadEvents(reload) {

	if (!reload) {
		var song = Paths.formatToSongPath(PlayState.SONG.song);
		var diff = Difficulty.getString().toLowerCase();
		var xmlPath = "data/songs/" + song + "/modchart.xml";
		if (Paths.fileExists("data/songs/" + song + "/modchart-" + diff + ".xml", TEXT, false))
			xmlPath = "data/songs/" + song + "/modchart-" + diff + ".xml";
		if (!Paths.fileExists(xmlPath, TEXT, false)) {
			xmlPath = "data/" + song + "/modchart.xml";
			if (Paths.fileExists("data/" + song + "/modchart-" + diff + ".xml", TEXT, false))
				xmlPath = "data/" + song + "/modchart-" + diff + ".xml";
		}
		if (Paths.fileExists(xmlPath, TEXT, false)) {
			xml = Xml.parse(Paths.getTextFromFile(xmlPath)).firstElement();
			if (xml == null) {
				trace('Modchart XML "$xmlPath" has no root element. Opening an empty modchart.');
				xml = Xml.createElement("Modchart");
			}
		} else {
			xml = Xml.createElement("Modchart");
		}
		migrateLegacyModchartXML();
		loadDefaults();
	} else {
		//clear stuff for reload
		for (event in events) removeGifPreview(event);
		timelineGroups = [];
		timelineItems = [];
		timelineList = [];
		timelineIndexMap.clear();
		for (name => script in itemScripts) {
			script.call("reloadItems", []);
		}
		loadDefaults();
	}

	for (list in xml.elementsNamed("Init")) {
		for (name => script in itemScripts) {
			script.call("setupItemsFromXMLEditor", [list]);
		}
	}
	for (item in timelineItems) {
		item.currentValue = item.defaultValue;
	}
	if (!reload) {
		var skippedEvents = 0;
		legacyKeptEventNodes = [];
		for (list in xml.elementsNamed("Events")) {
			for (event in list.elementsNamed("Event")) {

				var eventType = event.get("type");
				if (eventScripts.exists(eventType)) {
					var e = eventScripts.get(eventType).call("eventFromXMLEditor", [event]);
					if (e != null && e.type == "shaderEffect" && e.shaderName != null)
						ensureShaderTimelineItem(e.shaderName);
					var n = callEventScriptFromEvent(e, "getItemName", [e]);
					if (timelineIndexMap.exists(n)) {
						events.push(e);
					} else {
						legacyKeptEventNodes.push(event);
						skippedEvents++;
					}
				} else {
					legacyKeptEventNodes.push(event);
				}
			}
		}
		if (skippedEvents > 0)
			trace('Skipped $skippedEvents modchart event(s) without a matching timeline item.');
	}
	for (event in events) {
		if (event.type == "shaderEffect" && event.shaderName != null)
			ensureShaderTimelineItem(event.shaderName);
	}
	for (name => script in itemScripts) {
		script.call("postXMLLoad", [xml]);
	}

	resetValuesToDefault();
	refreshEventTimings();

	if (reload) {
		createTimelineUI();
		createEventBrowser();
	}
}

function resetValuesToDefault() {
	for (item in timelineItems) {
		item.currentValue = item.defaultValue;
	}
}

function refreshEventTimings() {
	eventIndexList = [];

	for (item in timelineItems) {
		item.currentValue = item.defaultValue;
		item.lastValue = Math.NEGATIVE_INFINITY;
		eventIndexList.push(-1);
	}
	lastStep = Math.NEGATIVE_INFINITY;

	for (i in 0...events.length) {
		var e = events[i];
		e.lastIndex = -1;
		e.nextIndex = -1;
		
		var n = callEventScriptFromEvent(e, "getItemName", [e]);
		var itemIndex = timelineIndexMap.get(n);
		e.lastValue = timelineItems[itemIndex].currentValue;
		e.timelineIndex = itemIndex;
		if (e.time != null) e.easeIndex = shaderEaseList.indexOf(e.ease);
		if (e.selected == null) e.selected = false;

		if (eventIndexList[itemIndex] == -1) {
			eventIndexList[itemIndex] = i;
		} else {
			var lastIndex = eventIndexList[itemIndex];

			events[lastIndex].nextIndex = i;
			e.lastIndex = lastIndex;
			e.lastValue = events[lastIndex].value;
			if (events[lastIndex].DI_value != null && events[lastIndex].DI_value)
				e.lastValue = -e.lastValue;

			eventIndexList[itemIndex] = i;
		}
	}

	//force update current event indexes
	var currentStep = curStepFloat;
	if (!FlxG.sound.music.playing) {
		currentStep = conductorSprY / ROW_SIZE_X;
	}
	for (itemIndex => index in eventIndexList) {
		var i = index;
		if (events[i] == null) continue;

		if (events[i].nextIndex != -1) {
			while(true) {
				var nextIndex = events[i].nextIndex;
				if (currentStep >= events[nextIndex].step) {
					i = nextIndex;
					if (events[i].nextIndex == -1) {
						break;
					}
				} else {
					break;
				}
			}
		}
		if (events[i].lastIndex != -1) {
			while(true) {
				var lastIndex = events[i].lastIndex;
				if (currentStep < events[lastIndex].step + (events[lastIndex].time != null ? events[lastIndex].time : 0.0)) {
					i = lastIndex;
					if (events[i].lastIndex == -1) {
						break;
					}
				} else {
					break;
				}
			}
		}
		if (i != index) {
			eventIndexList[itemIndex] = i;
		}
	}
}
function setShaderValue(obj, property:String, value:Float) {
	if (obj == null || property == null || property == "") return;

	try {
		if (Reflect.hasField(obj, "hset")) {
			Reflect.callMethod(obj, Reflect.field(obj, "hset"), [property, value]);
		} else {
			Reflect.setProperty(obj, property, value);
		}
	} catch(e:Dynamic) {
	}
}

function getShaderFloat(obj, property:String, fallback:Float = 0):Float {
	if (obj == null || property == null || property == "") return fallback;

	try {
		var value = Reflect.getProperty(obj, property);
		if (value == null) value = Reflect.field(obj, property);
		if (value == null) return fallback;

		var parsed = Std.parseFloat(Std.string(value));
		if (Math.isNaN(parsed)) return fallback;

		return parsed;
	} catch(e:Dynamic) {
		return fallback;
	}
}
function isITimeItem(item):Bool {
	if (item == null) return false;

	if (item.property == "iTime")
		return true;

	if (item.name != null) {
		var parts = Std.string(item.name).split(".");
		if (parts.length > 0 && parts[parts.length - 1] == "iTime")
			return true;
	}

	return false;
}

function updateShaderITime() {
	for (i => item in timelineItems) {
		if (!isITimeItem(item)) continue;
		if (item.object == null) continue;

		var value:Float = Conductor.songPosition * 0.001;

		try {
			item.object.hset("iTime", value);
		} catch(e:Dynamic) {
			try {
				Reflect.callMethod(item.object, Reflect.field(item.object, "hset"), ["iTime", value]);
			} catch(e2:Dynamic) {
			}
		}

		item.currentValue = value;
		item.lastValue = value;

		if (timelineUIList[i] != null && timelineUIList[i].valueText != null) {
			timelineUIList[i].valueText.text = Std.string(FlxMath.roundDecimal(value, 2));
		}
	}
}

var lastStep = Math.NEGATIVE_INFINITY;
function updateEvents(?forceStep:Float = null) {

	var currentStep = curStepFloat;
	if (!FlxG.sound.music.playing) {
		currentStep = conductorSprY / ROW_SIZE_X;
	}
	if (forceStep != null) currentStep = forceStep;

	for (itemIndex => index in eventIndexList) {
		var i = index;
		if (events[i] == null) continue;

		if (lastStep != currentStep) {

			if (currentStep > lastStep) {
				//check for next event
				if (events[i].nextIndex != -1) {
					while(true) {
						var nextIndex = events[i].nextIndex;
						if (currentStep >= events[nextIndex].step) {
							i = nextIndex;
							if (events[i].nextIndex == -1) {
								break;
							}
						} else {
							break;
						}
					}
				}
			} else {
				//check for last (for rewinding)
				if (events[i].lastIndex != -1) {
					while(true) {
						var lastIndex = events[i].lastIndex;
						if (currentStep < events[lastIndex].step + (events[lastIndex].time != null ? events[lastIndex].time : 0.0)) {
							i = lastIndex;
							if (events[i].lastIndex == -1) {
								break;
							}
						} else {
							break;
						}
					}
				}
			}
		}

		if (i != index) {
			eventIndexList[itemIndex] = i;
		}

		var e = events[i];
		if (currentStep >= e.step) {
			var item = timelineItems[itemIndex];
			callEventScriptFromItem(item, "updateEventEditor", [currentStep, e, item]);
		} else {
			timelineItems[itemIndex].currentValue = e.lastValue;
		}
	}

	for (i => item in timelineItems) {
		if (item.currentValue != item.lastValue) {
			item.lastValue = item.currentValue;
			callItemScriptFromItem(item, "updateItem", [item, i]);
		}
	}
	updateShaderITime();
	updateSceneTransformPreview(currentStep);
	updateSceneCopiesPreview(currentStep);
	updateGifLayerPreview(currentStep);
	updateShaderEffectPreview(currentStep);
	lastStep = currentStep;


}

function recordSceneTransformPoint(event, step:Float, x:Float, y:Float, scale:Float) {
	if (event.points == null) event.points = [];
	var sampleStep = FlxMath.bound(step, event.step, event.step + Math.max(0, event.time));
	var point = {step: sampleStep, x: x, y: y, scale: scale};
	if (event.points.length > 0 && sampleStep - event.points[event.points.length - 1].step < 0.01) {
		event.points[event.points.length - 1] = point;
	} else if (event.points.length < 4096) {
		event.points.push(point);
	}
}

function updateSceneTransformMouseInput() {
	var displayScale = Math.max(camGame.flashSprite.scaleX, 0.01);
	var mouseX = FlxG.mouse.screenX;
	var mouseY = FlxG.mouse.screenY;
	var currentStep = FlxG.sound.music.playing ? curStepFloat : conductorSprY / ROW_SIZE_X;

	if (sceneTransformMouseEvent != null) {
		var event = sceneTransformMouseEvent;
		var released = sceneTransformMouseMode == "resize" ? FlxG.mouse.justReleasedRight : FlxG.mouse.justReleased;
		var held = sceneTransformMouseMode == "resize" ? FlxG.mouse.pressedRight : FlxG.mouse.pressed;
		if (held || released) {
			var dx = (mouseX - sceneTransformMouseStartX) / displayScale;
			var dy = (mouseY - sceneTransformMouseStartY) / displayScale;
			var transform = sceneTransformMouseStartTransform;
			if (sceneTransformMouseMode == "resize") {
				event.scale = FlxMath.bound(transform.scale + dx / camGame.width, 0.1, 3);
			} else {
				event.x = transform.x + dx;
				event.y = transform.y + dy;
			}
			recordSceneTransformPoint(event, currentStep, event.x, event.y, event.scale);
		}
		if (released) {
			event.recordingMouse = false;
			sceneTransformMouseEvent = null;
			sceneTransformMouseMode = null;
			sceneTransformMouseStartTransform = null;
		}
		return;
	}

	if (timelineWindow.hovered) return;

	var event = null;
	for (candidate in events) {
		if (candidate.type != "sceneTransform" || !candidate.recordMouse) continue;
		if (currentStep < candidate.step || currentStep > candidate.step + Math.max(0, candidate.time)) continue;
		event = candidate;
	}
	if (event == null) return;

	var transform = sceneTransformPreviewTransform;
	var centerX = camGame.flashSprite.x + (camGame.width * 0.5 + transform.x) * displayScale;
	var centerY = camGame.flashSprite.y + (camGame.height * 0.5 + transform.y) * displayScale;
	var halfWidth = camGame.width * transform.scale * displayScale * 0.5;
	var halfHeight = camGame.height * transform.scale * displayScale * 0.5;
	var radians = transform.angle * Math.PI / 180;
	var relativeX = mouseX - centerX;
	var relativeY = mouseY - centerY;
	var localX = Math.cos(radians) * relativeX + Math.sin(radians) * relativeY;
	var localY = -Math.sin(radians) * relativeX + Math.cos(radians) * relativeY;
	var insideOutput = Math.abs(localX) <= halfWidth && Math.abs(localY) <= halfHeight;
	if (FlxG.mouse.justPressed && insideOutput) {
		sceneTransformMouseEvent = event;
		sceneTransformMouseMode = "move";
	} else if (FlxG.mouse.justPressedRight && insideOutput) {
		sceneTransformMouseEvent = event;
		sceneTransformMouseMode = "resize";
	} else {
		return;
	}

	sceneTransformMouseStartX = mouseX;
	sceneTransformMouseStartY = mouseY;
	sceneTransformMouseStartTransform = {
		scale: transform.scale,
		x: transform.x,
		y: transform.y
	};
	event.recordingMouse = true;
	recordSceneTransformPoint(event, currentStep, transform.x, transform.y, transform.scale);
}

function updateSceneTransformPreview(currentStep:Float) {
	var transformEvents = [];
	for (event in events) {
		if (event.type == "sceneTransform") transformEvents.push(event);
	}
	if (transformEvents.length == 0) {
		if (sceneTransformPreviewShaders.length > 0) {
			applySceneTransformPreview({scale: 1.0, x: 0.0, y: 0.0, angle: 0.0});
		}
		return;
	}

	var starts = [];
	for (i in 0...transformEvents.length) {
		var event = transformEvents[i];
		var start = {scale: 1.0, x: 0.0, y: 0.0, angle: 0.0};

		for (j in 0...i) {
			var previous = transformEvents[j];
			var previousStart = starts[j];
			var progress = previous.time <= 0 ? 1 : FlxMath.bound((event.step - previous.step) / previous.time, 0, 1);
			var easeFunc:Dynamic = CoolUtil.flxeaseFromString(previous.ease, "");
			var eased = easeFunc(progress);
			var recordedPosition = callEventScriptFromEvent(previous, "getRecordedPosition", [previous, event.step, previousStart.x, previousStart.y, previousStart.scale]);
			start = {
				scale: recordedPosition == null ? FlxMath.lerp(previousStart.scale, previous.scale, eased) : recordedPosition.scale,
				x: recordedPosition == null ? FlxMath.lerp(previousStart.x, previous.x, eased) : recordedPosition.x,
				y: recordedPosition == null ? FlxMath.lerp(previousStart.y, previous.y, eased) : recordedPosition.y,
				angle: FlxMath.lerp(previousStart.angle, previous.angle + previous.turns * 360, eased)
			};
		}
		starts.push(start);
	}

	var transform = {scale: 1.0, x: 0.0, y: 0.0, angle: 0.0};
	for (i in 0...transformEvents.length) {
		var event = transformEvents[i];
		if (currentStep < event.step) break;

		var progress = event.time <= 0 ? 1 : FlxMath.bound((currentStep - event.step) / event.time, 0, 1);
		var easeFunc:Dynamic = CoolUtil.flxeaseFromString(event.ease, "");
		var eased = easeFunc(progress);
		var start = starts[i];
		var recordedPosition = callEventScriptFromEvent(event, "getRecordedPosition", [event, currentStep, start.x, start.y, start.scale]);
		transform = {
			scale: recordedPosition == null ? FlxMath.lerp(start.scale, event.scale, eased) : recordedPosition.scale,
			x: recordedPosition == null ? FlxMath.lerp(start.x, event.x, eased) : recordedPosition.x,
			y: recordedPosition == null ? FlxMath.lerp(start.y, event.y, eased) : recordedPosition.y,
			angle: FlxMath.lerp(start.angle, event.angle + event.turns * 360, eased)
		};
	}

	if (sceneTransformMouseEvent != null) {
		transform = {
			scale: sceneTransformMouseEvent.scale,
			x: sceneTransformMouseEvent.x,
			y: sceneTransformMouseEvent.y,
			angle: sceneTransformMouseEvent.angle
		};
	}
	applySceneTransformPreview(transform);
}

function applySceneTransformPreview(transform) {
	if (sceneTransformPreviewShaders.length == 0) {
		for (camera in [camGame, camHUD, camOther]) {
			var shader = new CustomShader("modcharts/sceneScale");
			camera.addShader(shader);
			sceneTransformPreviewShaders.push({camera: camera, shader: shader});
		}
		reorderScenePreviewShaders();
	}

	var scale = FlxMath.bound(transform.scale, 0.1, 3.0);
	var x = FlxMath.bound(transform.x, -camGame.width, camGame.width);
	var y = FlxMath.bound(transform.y, -camGame.height, camGame.height);

	for (sceneShader in sceneTransformPreviewShaders) {
		sceneShader.shader.sceneScale = scale;
		sceneShader.shader.sceneX = x;
		sceneShader.shader.sceneY = y;
		sceneShader.shader.sceneAngle = transform.angle;
	}
	sceneTransformPreviewTransform = {scale: scale, x: x, y: y, angle: transform.angle};
}

function clearSceneTransformPreview() {
	for (sceneShader in sceneTransformPreviewShaders) {
		sceneShader.camera.removeShader(sceneShader.shader);
	}
	sceneTransformPreviewShaders = [];
}

function updateSceneCopiesPreview(currentStep:Float) {
	var config = {columns: 1, rows: 1, shape: "Rectangle", scale: 1.0, mirror: false, layout: "Grid", rotation: 0.0, progress: 0.0};
	var hasEvents = false;
	var copyEvents = [];
	for (event in events) {
		if (event.type != "sceneCopies") continue;
		hasEvents = true;
		copyEvents.push(event);
	}
	var startScales = [];
	for (i in 0...copyEvents.length) {
		var event = copyEvents[i];
		var startScale = 1.0;
		for (j in 0...i) {
			var previous = copyEvents[j];
			var previousDuration = Math.max(0, previous.time);
			var progressAtStart = previousDuration <= 0 ? 1 : FlxMath.bound((event.step - previous.step) / previousDuration, 0, 1);
			var easeAtStart:Dynamic = CoolUtil.flxeaseFromString(previous.ease, "");
			startScale = FlxMath.lerp(startScales[j], previous.scale, easeAtStart(progressAtStart));
		}
		startScales.push(startScale);
	}

	for (i in 0...copyEvents.length) {
		var event = copyEvents[i];
		if (currentStep < event.step) break;
		var transitionDuration = Math.max(0, event.time);
		var transitionProgress = transitionDuration <= 0 ? 1 : FlxMath.bound((currentStep - event.step) / transitionDuration, 0, 1);
		var easeFunc:Dynamic = CoolUtil.flxeaseFromString(event.ease, "");
		var returnStart = event.step + transitionDuration + Math.max(0, event.hold);
		var amount = easeFunc(transitionProgress);
		if (i == copyEvents.length - 1 && currentStep >= returnStart) {
			var returnProgress = event.returnTime <= 0
				? 1
				: FlxMath.bound((currentStep - returnStart) / event.returnTime, 0, 1);
			amount = 1 - easeFunc(returnProgress);
		}
		config = {
			columns: event.columns,
			rows: event.rows,
			shape: event.shape,
			scale: FlxMath.lerp(startScales[i], event.scale, amount),
			mirror: event.mirror,
			layout: event.layout,
			rotation: event.rotation,
			progress: amount
		};
	}

	if (!hasEvents && sceneCopiesPreviewShaders.length == 0) return;
	if (sceneCopiesPreviewShaders.length == 0) {
		for (camera in [camGame, camHUD, camOther]) {
			var shader = new CustomShader("modcharts/sceneCopies");
			camera.addShader(shader);
			sceneCopiesPreviewShaders.push({camera: camera, shader: shader});
		}
		reorderScenePreviewShaders();
	}

	var shapeIndex = ["Rectangle", "Circle", "Diamond", "Triangle", "Hexagon"].indexOf(config.shape);
	var layoutIndex = ["Grid", "X Corners", "Diagonal"].indexOf(config.layout);
	for (sceneShader in sceneCopiesPreviewShaders) {
		sceneShader.shader.layoutColumns = config.columns;
		sceneShader.shader.layoutRows = config.rows;
		sceneShader.shader.layoutScale = config.scale;
		sceneShader.shader.layoutShape = shapeIndex < 0 ? 0 : shapeIndex;
		sceneShader.shader.layoutMirror = config.mirror ? 1 : 0;
		sceneShader.shader.layoutMode = layoutIndex < 0 ? 0 : layoutIndex;
		sceneShader.shader.layoutProgress = config.progress;
		sceneShader.shader.layoutRotation = config.rotation;
		sceneShader.shader.layoutChromaKey = 0;
	}
}

function clearSceneCopiesPreview() {
	for (sceneShader in sceneCopiesPreviewShaders) {
		sceneShader.camera.removeShader(sceneShader.shader);
	}
	sceneCopiesPreviewShaders = [];
}

function reorderScenePreviewShaders() {
	for (camera in [camGame, camHUD, camOther]) {
		var transformShader = null;
		var copiesShader = null;
		for (entry in sceneTransformPreviewShaders) {
			if (entry.camera == camera) transformShader = entry.shader;
		}
		for (entry in sceneCopiesPreviewShaders) {
			if (entry.camera == camera) copiesShader = entry.shader;
		}

		if (transformShader != null) camera.removeShader(transformShader);
		if (copiesShader != null) camera.removeShader(copiesShader);
		if (transformShader != null) camera.addShader(transformShader);
		if (copiesShader != null) camera.addShader(copiesShader);
	}
}

function removeGifPreview(event) {
	if (event == null || event.previewSprite == null) return;
	var sprite = event.previewSprite;
	if (members.contains(sprite)) remove(sprite);
	sprite.destroy();
	event.previewSprite = null;
}

function updateGifLayerPreview(currentStep:Float) {
	for (event in events) {
		if (event.type != "gifOverlay") continue;
		var active = currentStep >= event.step && (event.duration <= 0 || currentStep < event.step + event.duration);
		if (!active || event.asset == null || event.asset == "") {
			removeGifPreview(event);
			continue;
		}

		if (event.previewSprite == null) {
			var sprite = new ModchartGifSprite(event.asset);
			sprite.scrollFactor.set();
			sprite.cameras = [event.layer == "Overlay" ? camHUD : camGame];
			if (event.layer == "Overlay") add(sprite);
			else insert(getGifPreviewBackgroundIndex(), sprite);
			event.previewSprite = sprite;
			sprite.x = event.x;
			sprite.y = event.y;
			sprite.angle = event.angle;
			sprite.setGraphicSize(Std.int(Math.max(1, event.width)), Std.int(Math.max(1, event.height)));
			sprite.updateHitbox();
		}

		var sprite = event.previewSprite;
		sprite.alpha = event.alpha;
		var elapsed = currentStep - event.step;
		if (event.fadeIn > 0) sprite.alpha *= FlxMath.bound(elapsed / event.fadeIn, 0, 1);
		if (event.duration > 0 && event.fadeOut > 0) {
			var fadeStart = Math.max(0, event.duration - event.fadeOut);
			if (elapsed > fadeStart) sprite.alpha *= FlxMath.bound((event.duration - elapsed) / event.fadeOut, 0, 1);
		}
	}
}

function getGifPreviewBackgroundIndex():Int {
	var index = 0;
	if (stage != null) {
		for (stageSprite in stage.stageSprites) {
			var stageIndex = members.indexOf(stageSprite);
			if (stageIndex >= index) index = stageIndex + 1;
		}
	}
	return index;
}

function updateShaderEffectPreview(currentStep:Float) {
	var activeEvent = null;
	for (event in events) {
		if (event.type != "shaderEffect" || currentStep < event.step) continue;
		if (event.duration > 0 && currentStep >= event.step + event.duration) continue;
		if (activeEvent == null || event.step >= activeEvent.step) activeEvent = event;
	}

	var shaderName = activeEvent == null ? null : activeEvent.shaderName;
	var layer = activeEvent == null ? null : activeEvent.layer;
	var shaderScript = eventScripts.get("shaderEffect");
	if (shaderName != null && (shaderScript == null || shaderScript.call("getShaderNames", []).indexOf(shaderName) < 0))
		shaderName = null;
	if (shaderEffectPreview != null
		&& (shaderEffectPreview.name != shaderName || shaderEffectPreview.layer != layer)) {
		shaderEffectPreview.camera.removeShader(shaderEffectPreview.shader);
		shaderEffectPreview = null;
	}
	if (shaderName != null && shaderName != "" && shaderEffectPreview == null) {
		var camera = layer == "HUD" ? camHUD : camGame;
		shaderEffectPreview = {
			name: shaderName,
			layer: layer,
			camera: camera,
			shader: new CustomShader("modcharts/" + shaderName)
		};
		camera.addShader(shaderEffectPreview.shader);
	}
}

function clearShaderEffectPreview() {
	if (shaderEffectPreview == null) return;
	shaderEffectPreview.camera.removeShader(shaderEffectPreview.shader);
	shaderEffectPreview = null;
}


// Writes the edited modchart back in the old NE format when it was loaded in
// that format, so external gameplay loaders keep understanding the file.
function convertXMLToLegacyFormat(root) {
	var newInit = null;
	for (list in root.elementsNamed("Init")) {
		newInit = list;
		break;
	}
	var newEvents = null;
	for (list in root.elementsNamed("Events")) {
		newEvents = list;
		break;
	}

	var shaderCount = 0;
	if (newInit != null) {
		var shaderEvents = [];
		var shaderNodes = [];
		for (node in newInit.elementsNamed("Shader")) shaderNodes.push(node);
		shaderCount = shaderNodes.length;

		for (node in shaderNodes) {
			var name = node.get("name");
			var shaderFile = node.get("shader");
			if (shaderFile == null) shaderFile = name;

			var initEv = Xml.createElement("Event");
			initEv.set("type", "initShader");
			initEv.set("name", name);
			initEv.set("shader", shaderFile);
			shaderEvents.push(initEv);

			for (cam in ["game", "hud", "other"]) {
				var attr = cam == "game" ? "camGame" : (cam == "hud" ? "camHUD" : "camOther");
				if (node.get(attr) == "true") {
					var camEv = Xml.createElement("Event");
					camEv.set("type", "setCameraShader");
					camEv.set("name", name);
					camEv.set("camera", cam);
					shaderEvents.push(camEv);
				}
			}

			for (prop in node.elementsNamed("Property")) {
				var propEv = Xml.createElement("Event");
				propEv.set("type", "setShaderProperty");
				propEv.set("name", name);
				propEv.set("property", prop.get("name"));
				propEv.set("value", prop.get("value"));
				shaderEvents.push(propEv);
			}
		}

		for (node in shaderNodes) newInit.removeChild(node);
		for (ev in shaderEvents) newInit.addChild(ev);
	}

	// keep original Init data the new item system does not represent
	if (newInit != null && xml != null) {
		var existingInit = [];
		for (ev in newInit.elementsNamed("Event")) existingInit.push(ev.toString());
		for (oldList in xml.elementsNamed("Init")) {
			for (ev in oldList.elementsNamed("Event")) {
				var type = ev.get("type");
				if (shaderCount > 0 && (type == "initShader" || type == "setCameraShader" || type == "setShaderProperty")) continue;
				if (!existingInit.contains(ev.toString())) newInit.addChild(ev);
			}
		}
	}

	if (newEvents != null) {
		for (event in newEvents.elementsNamed("Event")) {
			if (event.get("type") == "tweenShaderProperty" && Std.parseFloat(event.get("time")) == 0)
				event.set("type", "setShaderProperty");
		}

		var existingEvents = [];
		for (ev in newEvents.elementsNamed("Event")) existingEvents.push(ev.toString());
		for (node in legacyKeptEventNodes) {
			if (!existingEvents.contains(node.toString())) newEvents.addChild(node);
		}
	}
}

function buildXMLFromEvents(?newInitEvents = null, ?packaged = false) {
	if (packaged == null) packaged = false;
	var newXml = Xml.createElement("Modchart");
	var initEvents = newInitEvents == null ? Xml.createElement("Init") : newInitEvents;
	var xmlEvents = Xml.createElement("Events");
	
	//copy init events
	if (xml != null && newInitEvents == null) {
		for (list in xml.elementsNamed("Init")) {
			for (name => script in itemScripts) {
				script.call("copyXMLItems", [list, initEvents, packaged]);
			}
		}
	}

	for (i in 0...events.length) {
		var e = events[i];
		var node = Xml.createElement("Event");
		node.set("type", e.type);
		node.set("step", e.step);
		callEventScriptFromEvent(e, "eventToXMLEditor", [node, e]);

		xmlEvents.addChild(node);
	}

	newXml.addChild(initEvents);
    newXml.addChild(xmlEvents);
	if (wasLegacyModchart && !packaged) convertXMLToLegacyFormat(newXml);
	refreshEventTimings();
	return newXml;
}



function _modchartFileName() {
	var song = Paths.formatToSongPath(PlayState.SONG.song);
	var diff = Difficulty.getString().toLowerCase();
	var fileName = "modchart.xml";
	if (Paths.fileExists("data/songs/" + song + "/modchart-" + diff + ".xml", TEXT, false))
		fileName = "modchart-" + diff + ".xml";
	return fileName;
}
function _modchartFSPath(fileName:String):String {
	var song = Paths.formatToSongPath(PlayState.SONG.song);
	var rel = 'data/songs/' + song + '/' + fileName;
	if (Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
		return Paths.mods(Mods.currentModDirectory + '/' + rel);
	return Paths.getSharedPath(rel);
}

function _save() {
	xml = buildXMLFromEvents();
	CoolUtil.safeSaveFile(_modchartFSPath(_modchartFileName()), Printer.print(xml, true));
}
function _save_opt() {
	xml = buildXMLFromEvents();
	CoolUtil.safeSaveFile(_modchartFSPath(_modchartFileName()), Printer.print(xml, false));
}
function _export_package() {
	var packagedXML = buildXMLFromEvents(null, true);
	CoolUtil.safeSaveFile("testpackage.xml", Printer.print(packagedXML, true));
}
function _exit() {
	// NE: returning straight to FreeplayState crashes, go back to the picker.
	var state = new EditorTreeMenu();
	state.scriptName = "ModchartEditorSelection";
	Mods.currentModDirectory = "";
	FlxG.switchState(state);
}
function _modchart_edititems() {
	CURRENT_XML = xml;
	ITEM_EDIT_LOADED_SCRIPTS = itemScripts;
	ITEM_EDIT_SAVE_CALLBACK = function() {
		xml = buildXMLFromEvents(ITEM_EDIT_SAVED_INIT_EVENTS);
		xml = buildXMLFromEvents(); //do twice just in case

		loadEvents(true);
		clearSceneTransformPreview();
		updateSceneTransformPreview(conductorSprY / ROW_SIZE_X);
	}
	var win = new UISubstateWindow(true, 'ModchartEditDataSubstate');
	FlxG.sound.music.pause();
	vocals.pause();
	UIUtil.openSubState(win);
}

function _view_fullscreen() {
	_fullscreen = !_fullscreen;
	for (name => script in itemScripts) {
		script.call("onFullscreen", [_fullscreen]);
	}
}
function _view_downscroll() {
	downscroll = !downscroll;
	camHUD.downscroll = downscroll;
	refreshEventTimings();

	for (name => script in itemScripts) {
		script.call("onFlipScroll", [downscroll]);
	}
}

function _view_resetStage(_) {
	initEditorCamera();
}

function _view_resetTimeline(_) {
	targetRowSizeX = 20;
	_timelineScrollY = 0;
	camTimelineValueList.scroll.y = camTimeline.scroll.y = camTimelineList.scroll.y = 0;
}

function _help_mouseControls(_) {
	UIState.state.displayNotification(new UIBaseNotification(
		"Drag events to move them; Ctrl+click to select multiple.\n"
		+ "Timeline: wheel scrolls rows, Shift+wheel scrolls faster,\n"
		+ "Ctrl+wheel zooms. Outside it: wheel seeks; Ctrl+wheel\n"
		+ "zooms the stage. Right-drag or Alt+drag pans the stage.",
		10
	));
}

function _help_keyboardShortcuts(_) {
	UIState.state.displayNotification(new UIBaseNotification(
		"Ctrl+S save | Ctrl+Z undo | Ctrl+Y / Ctrl+Shift+Z redo\n"
		+ "Ctrl+C copy | Ctrl+V paste | Ctrl+X cut | Delete remove\n"
		+ "Shift+Left/Right move selection | Space play/pause\n"
		+ "F fullscreen | Home/End song start/end | A/D section seek",
		10
	));
}

function _song_start(_) {
	if (FlxG.sound.music.playing) return;
	Conductor.songPosition = 0;
}
function _song_end(_) {
	if (FlxG.sound.music.playing) return;
	Conductor.songPosition = FlxG.sound.music.length;
}

function _song_muteinst(t) {
	FlxG.sound.music.volume = FlxG.sound.music.volume > 0 ? 0 : 1;
	t.icon = 1 - Std.int(Math.ceil(FlxG.sound.music.volume));
}
function _song_mutevoices(t) {
	vocals.volume = vocals.volume > 0 ? 0 : 1;
	//for (strumLine in strumLines.members) strumLine.vocals.volume = strumLine.vocals.volume > 0 ? 0 : 1;
	t.icon = 1 - Std.int(Math.ceil(vocals.volume));
}

function _playback_speed_change(change) {
	// NE's FlxSound only exposes `pitch` when FLX_PITCH is enabled.
	try {
		var v = FlxG.sound.music.pitch + change;
		if (v < 0.25) v = 0.25;
		if (v > 2.0) v = 2.0;
		FlxG.sound.music.pitch = vocals.pitch = v;
	} catch (e:Dynamic) {}
}

function _playback_speed_raise(_) _playback_speed_change(0.25);
function _playback_speed_reset(_) try { FlxG.sound.music.pitch = vocals.pitch = 1; } catch (e:Dynamic) {}
function _playback_speed_lower(_) _playback_speed_change(-0.25);

function _playback_play() {
	if (FlxG.sound.music.time >= FlxG.sound.music.length) return;

	if (FlxG.sound.music.playing) {
		FlxG.sound.music.pause();
		vocals.pause();
		//for (strumLine in strumLines.members) strumLine.vocals.pause();
	} else {
		FlxG.sound.music.play(true, Math.max(0, Conductor.songPosition - Conductor.offset));
		if (vocals.length > 0) vocals.play(true, FlxG.sound.music.time);
		//vocals.time = FlxG.sound.music.time = Conductor.songPosition + Conductor.offset * 2;
		//for (strumLine in strumLines.members) {
		//	strumLine.vocals.play();
		//	strumLine.vocals.time = vocals.time;
		//}
	}
}
function _playback_back(_) {
	if (FlxG.sound.music.playing) return;
	Conductor.songPosition -= (beatsPerMeasure * __crochet);
}
function _playback_forward(_) {
	if (FlxG.sound.music.playing) return;
	Conductor.songPosition += (beatsPerMeasure * __crochet);
}

function selectEvent(e, reset:Bool) {
	if (reset) {
		resetSelection();
	}
	SortedArrayUtil.addSorted(selectedEvents, e, function(n){return n.step;});
	e.selected = true;
}
function resetSelection() {
	for (event in selectedEvents) {
		event.selected = false;
	}
	selectedEvents = [];
}


function _edit_undo() {
	if (undoHistory.length == 0) return;
	redoHistory.push(captureEventHistory());
	restoreEventHistory(undoHistory.pop());
}
function _edit_redo() {
	if (redoHistory.length == 0) return;
	undoHistory.push(captureEventHistory());
	restoreEventHistory(redoHistory.pop());
}

function copyEventWithRepeat(event) {
	var script = eventScripts.get(event.type);
	var copy = script != null && Reflect.isFunction(script.get("copyEventEditor"))
		? script.call("copyEventEditor", [event])
		: Reflect.copy(event);
	return copy;
}

function captureEventHistory():Array<Dynamic> {
	var snapshot:Array<Dynamic> = [];
	for (event in events)
		snapshot.push(copyEventWithRepeat(event));
	return snapshot;
}

function recordEventHistory(before:Array<Dynamic>) {
	if (before == null) return;
	var after = captureEventHistory();
	if (Json.stringify(before) == Json.stringify(after)) return;
	undoHistory.push(before);
	if (undoHistory.length > 100) undoHistory.shift();
	redoHistory = [];
}

function restoreEventHistory(snapshot:Array<Dynamic>) {
	resetSelection();
	for (event in events)
		removeGifPreview(event);
	events = [];
	for (event in snapshot) {
		var copy = copyEventWithRepeat(event);
		copy.selected = false;
		events.push(copy);
	}
	sortAllEvents();
	refreshEventTimings();
	updateSceneCopiesPreview(conductorSprY / ROW_SIZE_X);
	updateSceneTransformPreview(conductorSprY / ROW_SIZE_X);
	updateGifLayerPreview(conductorSprY / ROW_SIZE_X);
	updateShaderEffectPreview(conductorSprY / ROW_SIZE_X);
}

function _edit_copy() {
	clipboard = [];
	for (event in selectedEvents) {
		clipboard.push(copyEventWithRepeat(event));
	}
	clipboard.sort(function(a, b) {
		if(a.step < b.step) return -1;
		else if(a.step > b.step) return 1;
		else return 0;
	});
}
function _edit_paste() {
	var historyBefore = captureEventHistory();
	resetSelection();
	if (clipboard.length > 0) {
		var diff = curStep - clipboard[0].step; //TODO: maybe switch to use mouse pos instead?

		//trace(clipboard[0].step);
		//trace(diff);

		for (event in clipboard) {
			var e = copyEventWithRepeat(event);
			e.step += diff;
			SortedArrayUtil.addSorted(events, e, function(n){return n.step;});
			selectEvent(e, false);
		}

		refreshEventTimings();
		recordEventHistory(historyBefore);
	}
}
function _edit_cut() {
	_edit_copy();
	_edit_delete();
}
function _edit_delete() {
	var historyBefore = captureEventHistory();
	for (e in selectedEvents) {
		removeGifPreview(e);
		events.remove(e);
	}
	selectedEvents = [];
	refreshEventTimings();
	recordEventHistory(historyBefore);
}
function _edit_shiftleft() {
	var historyBefore = captureEventHistory();
	for (event in selectedEvents) {
		event.step -= 1;
		if (event.step < 0) event.step = 0;
	}
	sortAllEvents();
	refreshEventTimings();
	recordEventHistory(historyBefore);
}
function _edit_shiftright() {
	var historyBefore = captureEventHistory();
	for (event in selectedEvents) {
		event.step += 1;
	}
	sortAllEvents();
	refreshEventTimings();
	recordEventHistory(historyBefore);
}

function sortAllEvents() {
	events.sort(function(a, b) {
		if(a.step < b.step) return -1;
		else if(a.step > b.step) return 1;
		else return 0;
	});
}


inline function _snap_increasesnap(_) changequant(1);
inline function _snap_decreasesnap(_) changequant(-1);
inline function _snap_resetsnap(_) setquant(16);

inline function changequant(change:Int) {quant = quants[FlxMath.wrap(quants.indexOf(quant) + change, 0, quants.length-1)]; buildSnapsUI();};
inline function setquant(newquant:Int) {quant = newquant; buildSnapsUI();}

function buildSnapsUI() {
	var snapsTopButton = topMenuSpr.members[snapIndex];
	var newChilds:Array<Dynamic> = [
		{
			label: "↑ Grid Snap",
			keybind: [FlxKey.X],
			onSelect: _snap_increasesnap
		},
		{
			label: "Reset Grid Snap",
			onSelect: _snap_resetsnap
		},
		{
			label: "↓ Grid Snap",
			keybind: [FlxKey.Z],
			onSelect: _snap_decreasesnap
		},
		null
	];

	for (_quant in quants)
		newChilds.push({
			label: _quant + 'x Grid Snap',
			onSelect: (_) -> {setquant(_quant); buildSnapsUI();},
			icon: _quant == quant ? 1 : 0
		});

	topMenu[snapIndex].childs = newChilds;

	if (snapsTopButton != null) snapsTopButton.contextMenu = newChilds;
	return newChilds;
}
