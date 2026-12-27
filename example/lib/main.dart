import 'dart:ui' show FramePhase;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import 'pages/gallery.dart';
import 'shared/deferred_fonts.dart';
import 'shared/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // `--dart-define=ISLAND_GALLERY_FRAME_TIMINGS=true` prints the engine's
  // start, build and raster time of each frame for
  // tool/measure_frame_cost.mjs; off, the callback is not compiled in.
  if (const bool.fromEnvironment('ISLAND_GALLERY_FRAME_TIMINGS')) {
    WidgetsBinding.instance.addTimingsCallback((timings) {
      // The measuring script reads this line from the console.
      // ignore: avoid_print
      print(
        'FT ${[for (final timing in timings) '${timing.timestampInMicroseconds(FramePhase.buildStart)}:${timing.buildDuration.inMicroseconds}:${timing.rasterDuration.inMicroseconds}'].join(' ')}',
      );
    });
  }
  LicenseRegistry.addLicense(() async* {
    for (final item in <(String, String)>[
      ('Nunito', 'packages/animal_island_ui/assets/licenses/nunito.txt'),
      ('Noto Sans SC', 'assets/fonts/OFL.txt'),
      ('Fira Code', 'packages/animal_island_ui/assets/licenses/firacode.txt'),
      ('Arimo', 'packages/animal_island_ui/assets/licenses/arimo.txt'),
      (
        'Naive Icons',
        'packages/animal_island_ui/assets/licenses/naive-icons.txt',
      ),
      (
        'Animal Island reference',
        'packages/animal_island_ui/assets/licenses/reference-gallery.txt',
      ),
    ]) {
      yield LicenseEntryWithLineBreaks([
        item.$1,
      ], await rootBundle.loadString(item.$2));
    }
  });
  runApp(const IslandGallery());
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => loadDeferredGalleryFonts(),
  );
  if (kIsWeb) {
    // A browser page has no status or navigation bar to restyle. Left on, the
    // framework searches the layer tree for an overlay style after every
    // frame, and on the web each clip path it passes is rebuilt for the test.
    // The view exists once the app is attached.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final view in WidgetsBinding.instance.renderViews) {
        view.automaticSystemUiAdjustment = false;
      }
    });
  }
}

class IslandGallery extends StatefulWidget {
  const IslandGallery({super.key});
  @override
  State<IslandGallery> createState() => _IslandGalleryState();
}

class _IslandGalleryState extends State<IslandGallery> {
  final _router = _GalleryRouter();
  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Animal Island UI',
    debugShowCheckedModeBanner: false,
    theme: galleryTheme(),
    // The reference Gallery is Chinese; `--dart-define=ISLAND_GALLERY_LOCALE=en`
    // shows the library's English copy for review.
    locale: const Locale(
      String.fromEnvironment('ISLAND_GALLERY_LOCALE', defaultValue: 'zh'),
    ),
    supportedLocales: IslandLocalizations.supportedLocales,
    localizationsDelegates: IslandLocalizations.delegates,
    routerDelegate: _router,
    routeInformationParser: const _GalleryParser(),
  );
}

class _GalleryParser extends RouteInformationParser<String> {
  const _GalleryParser();
  @override
  Future<String> parseRouteInformation(RouteInformation route) async =>
      route.uri.path;
  @override
  RouteInformation restoreRouteInformation(String path) =>
      RouteInformation(uri: Uri.parse(path));
}

class _GalleryRouter extends RouterDelegate<String>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<String> {
  @override
  final navigatorKey = GlobalKey<NavigatorState>();
  String path = '/';
  @override
  String get currentConfiguration => path;
  void go(String value) {
    if (path == value) return;
    path = value;
    notifyListeners();
  }

  @override
  Future<void> setNewRoutePath(String value) async {
    path = value;
  }

  @override
  Widget build(BuildContext context) => Navigator(
    key: navigatorKey,
    pages: [
      MaterialPage<void>(
        key: const ValueKey('gallery'),
        child: GalleryPage(path: path, onNavigate: go),
      ),
    ],
    onDidRemovePage: (_) {},
  );
}
