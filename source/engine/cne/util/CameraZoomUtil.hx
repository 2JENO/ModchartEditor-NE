package source.engine.cne.util;

class CameraZoomUtil { // Camera tweens are easier to cancel from scripts than through events.
  static function makeCamera(x:Float = 0, y:Float = 0, width:Float = 0, height:Float = 0, zoom:Float = 1, color:Int = 0x00000000):FlxCamera {
    var camera:FlxCamera = new FlxCamera(x, y, width, height);
    camera.bgColor = color;
    camera.zoom = zoom;

    return camera;
  }
  
  static function zoom(camera:FlxCamera, reference:Float, zoom:Float, time:Float = 0, ease:FlxEase):Dynamic {
    if (camera == null) return;
    
    FlxTween.cancelTweensOf(camera, ["zoom"]);
    
    if (time > 0) {
      return FlxTween.tween(camera, {zoom: zoom}, MiscUtil.step * time, {ease: ease, onUpdate: function() {
        if (reference != null) {
          reference = camera.zoom;
        }
      }});
    } else {
      camera.zoom = zoom;
      
      if (reference != null) {
        reference = camera.zoom;
      }
    }
  }
}
