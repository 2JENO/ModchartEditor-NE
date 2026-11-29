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

		var s = new UIState();
		s.scriptName = "ModchartEditor";
		FlxG.switchState(s);
	});
}
