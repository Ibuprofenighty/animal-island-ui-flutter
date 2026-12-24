import 'package:flutter/services.dart';

/// Loads the Gallery fonts its first frame does not need.
///
/// `IslandGallerySansFull`, the second family of `galleryCjkFallback`: the
/// application starts with a layer that holds only the characters the Gallery
/// shows, so its first frame does not wait for every GB2312 glyph.
/// `IslandGalleryControls` (Arimo): only the Cursor page's native-control
/// labels use it.
///
/// Text laid out before a font arrives is laid out again by the framework
/// when it does. A failed load leaves the fallback rendering in place.
Future<void> loadDeferredGalleryFonts() async {
  final full = FontLoader('IslandGallerySansFull');
  for (final weight in const [400, 500, 900]) {
    full.addFont(
      rootBundle.load('assets/fonts/IslandGallerySansFull-$weight.ttf'),
    );
  }
  final controls = FontLoader('IslandGalleryControls')
    ..addFont(rootBundle.load('assets/fonts/Arimo-Variable.ttf'));
  for (final loader in [controls, full]) {
    try {
      await loader.load();
    } on Object {
      // The fallback families still render the text.
    }
  }
}
