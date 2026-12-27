import 'dart:ui';

/// Keeps what a painter drew for its last [capacity] sets of inputs as
/// pictures, so that a repaint replays the drawing and does not build it.
///
/// A key must hold everything the drawing depends on, with value equality.
/// On the web a path is built anew in every frame that draws it, which a kept
/// path would not spare; a picture is recorded once.
class PictureCache<K extends Object> {
  PictureCache(this.capacity) : assert(capacity > 0);
  final int capacity;
  final _pictures = <K, Picture>{};

  /// Draws on [canvas] what [draw] draws for [key].
  void paint(Canvas canvas, K key, void Function(Canvas canvas) draw) {
    // Taken out and put back, so that the map stays in order of last use.
    var picture = _pictures.remove(key);
    if (picture == null) {
      final recorder = PictureRecorder();
      draw(Canvas(recorder));
      picture = recorder.endRecording();
    }
    _pictures[key] = picture;
    // The oldest is let go, not disposed: a frame that drew it may still be
    // on its way to the screen, and on the web a disposed picture drops out
    // of that frame. The collector frees it once nothing draws it.
    if (_pictures.length > capacity) _pictures.remove(_pictures.keys.first);
    canvas.drawPicture(picture);
  }
}
