import funkin.ui.options.type.TextOption;
import funkin.ui.components.codename.UIState;
import funkin.backend.Difficulty;
import funkin.backend.modding.Mods;
import funkin.play.song.Song;
import funkin.ui.debug.editors.EditorTreeMenu;
import funkin.ui.debug.editors.EditorTreeMenu.EditorTreeMenuScreen;

function postCreate() {
	// Guard against the script being attached more than once.
	if (tree.length != 0) {
		bgType = 'charter';
		return;
	}

	var screen = new EditorTreeMenuScreen('Modchart Events Editor', 'Select a song to edit', 'modchartEditorSelection.');
	addMenu(screen);

	bgType = 'charter';
	// Items are added by refreshFirstMenuContent(), which EditorTreeMenu
	// calls from createPost() once the state is fully created.
}

// Called by EditorTreeMenu when the mod directory is switched,
// and once from createPost() for the initial population.
function refreshFirstMenuContent(menu) {
	for (item in EditorTreeMenu.getSongDirsWithMod()) {
		menu.add(makeSongOption(item.song, item.fullPath, menu));
	}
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
		// Set the difficulty list to match this song's actual difficulties
		var songDiffs = EditorTreeMenu.getSongDifficulties(name);
		Difficulty.copyFrom(songDiffs);

		var diffIndex:Int = EditorTreeMenu.getDifficultyIndex(d);
		PlayState.storyDifficulty = diffIndex;

		// Load directly from the exact path we found
		if (songPath.length > 0) {
			PlayState.SONG = Song.loadFromPath(songPath, name, d);
		} else {
			// Fallback to mod directory switching
			var modDir = EditorTreeMenu.getModDirectoryForSong(name);
			#if MODS_ALLOWED
			if (modDir != null && modDir.length > 0) {
				Mods.currentModDirectory = modDir;
			}
			#end

			var diffSuffix = Difficulty.getFilePath(diffIndex);
			PlayState.SONG = Song.loadFromJson(name + diffSuffix, name);
		}

		var _df = sys.io.File.append("modchart_sel_debug.txt");
		_df.writeString("selected song=" + name + " diff=" + d + " path=" + songPath + " SONG=" + PlayState.SONG + "\n");
		_df.close();

		// 현재 모드에 data/states/가 있으면 Paths.modFolders()가 거기서 검색을 멈춰
		// 우리 모드의 ModchartEditor.hx를 못 찾는다. state 스크립트 로딩 동안만
		// 우리 모드를 현재 모드로 바꾸고, postCreate에서 원래 모드로 복구한다.
		setVar("MODCHART_ORIG_MOD", Mods.currentModDirectory);
		Mods.currentModDirectory = "_ModchartEditor";

		var s = new UIState();
		s.scriptName = "ModchartEditor";
		FlxG.switchState(s);

		var _df2 = sys.io.File.append("modchart_sel_debug.txt");
		_df2.writeString("switchState done\n");
		_df2.close();
	});
}
