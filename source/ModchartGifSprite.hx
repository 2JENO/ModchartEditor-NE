import flxgif.FlxGifSprite;
import funkin.backend.Paths;
import sys.io.File;

// Thin wrapper around flxgif's animated GIF sprite, reading the file through
// NightEngine's Paths so mod-relative assets resolve.
class ModchartGifSprite extends FlxGifSprite
{
	public function new(asset:String)
	{
		super(0, 0, File.getBytes(Paths.getPath(asset)));
	}
}
