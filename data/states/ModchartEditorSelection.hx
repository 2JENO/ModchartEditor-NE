import funkin.ui.options.type.TextOption;
import funkin.ui.components.codename.UIState;
import funkin.backend.Difficulty;
import funkin.backend.modding.Mods;
import funkin.play.song.Song;
import funkin.ui.debug.editors.EditorTreeMenu;
import funkin.ui.debug.editors.EditorTreeMenu.EditorTreeMenuScreen;

function postCreate() {
	// EditorTreeMenu가 스크립트를 두 번 붙이는 경우를 방지
	if (tree.length != 0) {
		bgType = 'charter';
		return;
	}

	var screen = new EditorTreeMenuScreen('Modchart Editor', 'Select a song to edit', 'modchartEditorSelection.');
	addMenu(screen);

	bgType = 'charter';
}

function refreshFirstMenuContent(menu) {
	for (item in EditorTreeMenu.getSongDirsWithMod())
		menu.add(makeSongOption(item.song, item.fullPath, menu));
}

function makeSongOption(song:String, songPath:String, parentScreen) {
	var opt = new TextOption(song, "Press ACCEPT to select difficulty", " >", () -> {
		var screen = new EditorTreeMenuScreen(song, parentScreen.getID('selectDifficulty'));
		parentScreen.parent.addMenu(screen);
		for (d in EditorTreeMenu.getSongDifficulties(song)) screen.add(makeChartOption(d, song, songPath, parentScreen));
	});
	opt.editorFlashColor = 0xFFFFFFFF;
	return opt;
}

function makeChartOption(d:String, name:String, songPath:String, parentScreen) {
	return new TextOption(d, parentScreen.getID('acceptDifficulty'), "", function() {
		var songDiffs = EditorTreeMenu.getSongDifficulties(name);
		Difficulty.copyFrom(songDiffs);

		var diffIndex:Int = EditorTreeMenu.getDifficultyIndex(d);
		PlayState.storyDifficulty = diffIndex;

		if (songPath.length > 0)
			PlayState.SONG = Song.loadFromPath(songPath, name, d);
		else {
			var modDir = EditorTreeMenu.getModDirectoryForSong(name);
			#if MODS_ALLOWED
			if (modDir != null && modDir.length > 0) Mods.currentModDirectory = modDir;
			#end
			PlayState.SONG = Song.loadFromJson(name + Difficulty.getFilePath(diffIndex), name);
		}

		// state 스크립트 로딩 중에는 우리 모드가 현재 모드여야 한다.
		// ModchartEditor.postCreate()에서 원래 값으로 복구한다.
		setVar("MODCHART_ORIG_MOD", Mods.currentModDirectory);
		Mods.currentModDirectory = "_ModchartEditor";

		var s = new UIState();
		s.scriptName = "ModchartEditor";
		FlxG.switchState(s);
	});
}
