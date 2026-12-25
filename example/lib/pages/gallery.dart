import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter, PointMode;

import 'package:flutter/material.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import '../shared/catalog.dart';
import '../shared/background_preview.dart';
import 'stories/registry.dart';
import 'stories/skill_story.dart';
import 'home.dart';
import '../shared/palette.dart';
import '../shared/static_paint.dart';
import '../shared/theme.dart';

class GalleryPage extends StatefulWidget {
  const GalleryPage({
    super.key,
    required this.path,
    required this.onNavigate,
    this.wallpaperSeed,
  });
  final String path;
  final ValueChanged<String> onNavigate;
  final int? wallpaperSeed;
  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  /// Reference `menuBadgePulse` period.
  static const _pulsePeriod = Duration(milliseconds: 1800);

  /// The pulse moves a badge edge by at most about 0.14px in 50 ms. It
  /// advances in steps of that length: on the web every frame rasterizes the
  /// whole page again, so a step per display frame would make a still page
  /// cost at least three times as many frames.
  static const _pulseStep = Duration(milliseconds: 50);
  static final _pulseSteps =
      _pulsePeriod.inMilliseconds ~/ _pulseStep.inMilliseconds;

  /// Shared pulse phase, 0 to 1, of every sidebar NEW badge.
  final _badgePulse = ValueNotifier<double>(0);
  Timer? _pulseTimer;
  var _pulseIndex = 0;

  void _syncBadgePulse() {
    if (!mounted) return;
    final active =
        !MediaQuery.disableAnimationsOf(context) &&
        (widget.path != '/' || _drawerOpen);
    if (active) {
      _pulseTimer ??= Timer.periodic(_pulseStep, (_) {
        _pulseIndex = (_pulseIndex + 1) % _pulseSteps;
        _badgePulse.value = _pulseIndex / _pulseSteps;
      });
    } else {
      _pulseTimer?.cancel();
      _pulseTimer = null;
      _pulseIndex = 0;
      _badgePulse.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBadgePulse();
  }

  /// Easter-egg wallpaper. [_preview] stays set while it fades out so the
  /// reference 0.45s opacity transition has a layer to fade.
  IslandBackgroundType? _preview;
  bool _previewOn = false;
  final _content = ScrollController(), _menu = ScrollController();

  void _showPreview(IslandBackgroundType? type) {
    if (type == null) {
      if (!_previewOn) return;
      setState(() {
        _previewOn = false;
        if (MediaQuery.disableAnimationsOf(context)) _preview = null;
      });
    } else if (_preview != type || !_previewOn) {
      setState(() {
        _preview = type;
        _previewOn = true;
      });
    }
  }

  /// Reference mobile drawer: `{isMobile && drawerOpen && (...)}` mounts the
  /// overlay and aside with no transition, so it opens and closes at once.
  /// The drawer keeps a route-local history entry (system back closes it),
  /// Escape and a scrim tap close it, and its focus scope holds traversal.
  bool _drawerOpen = false;
  LocalHistoryEntry? _drawerHistory;
  FocusNode? _drawerReturnFocus;
  final _drawerScope = FocusScopeNode(
    debugLabel: 'Gallery drawer',
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  );

  void _openDrawer() {
    if (_drawerOpen) return;
    _drawerReturnFocus = FocusManager.instance.primaryFocus;
    setState(() => _drawerOpen = true);
    _syncBadgePulse();
    // Move focus into the drawer scope once it is mounted, as the Material
    // drawer does, so traversal stays inside it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _drawerOpen) _drawerScope.requestFocus();
    });
    final route = ModalRoute.of(context);
    if (route != null) {
      late final LocalHistoryEntry entry;
      entry = LocalHistoryEntry(
        onRemove: () => _drawerHistoryRemoved(entry),
        impliesAppBarDismissal: false,
      );
      _drawerHistory = entry;
      route.addLocalHistoryEntry(entry);
    }
  }

  void _restoreDrawerFocus() {
    final target = _drawerReturnFocus;
    _drawerReturnFocus = null;
    if (target != null && target.canRequestFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_drawerOpen && target.canRequestFocus) {
          target.requestFocus();
        }
      });
    }
  }

  void _closeDrawer() {
    final entry = _drawerHistory;
    _drawerHistory = null;
    entry?.remove();
    if (_drawerOpen && mounted) setState(() => _drawerOpen = false);
    _syncBadgePulse();
    _restoreDrawerFocus();
  }

  void _drawerHistoryRemoved(LocalHistoryEntry entry) {
    if (_drawerHistory != entry) return;
    _drawerHistory = null;
    if (_drawerOpen && mounted) setState(() => _drawerOpen = false);
    _syncBadgePulse();
    _restoreDrawerFocus();
  }

  @override
  void dispose() {
    // Detach first so the entry's onRemove callback does not rebuild.
    final entry = _drawerHistory;
    _drawerHistory = null;
    entry?.remove();
    _drawerScope.dispose();
    _pulseTimer?.cancel();
    _badgePulse.dispose();
    _content.dispose();
    _menu.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant GalleryPage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) {
      // Reference: a route change closes the drawer.
      if (_drawerOpen) {
        _drawerOpen = false;
        final entry = _drawerHistory;
        _drawerHistory = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => entry?.remove());
      }
      // Leaving a page fades the wallpaper out (reference fadeOutEgg).
      _previewOn = false;
      if (MediaQuery.disableAnimationsOf(context)) _preview = null;
      if (_content.hasClients) _content.jumpTo(0);
    }
    _syncBadgePulse();
  }

  String get id => widget.path.replaceFirst('/', '');
  GalleryEntry? get entry {
    for (final group in galleryGroups.values) {
      for (final item in group) {
        if (item.id == id) return item;
      }
    }
    for (final item in galleryLinkedPages) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// The per-type chart links are the charts page (reference
  /// `CHART_DEMO_PAGES`), which stays mounted between them.
  String get _pageKey =>
      galleryLinkedPages.any((item) => item.id == id) ? 'charts' : id;

  /// Reference `skillIntro`: set only by a navigation from the home page to
  /// the Skill page; any menu navigation clears it.
  bool _skillIntro = false;

  void goFromHome(String value) {
    _skillIntro = value == 'skill';
    go(value);
  }

  void goFromMenu(String value) {
    _skillIntro = false;
    go(value);
  }

  void go(String value) {
    _closeDrawer();
    widget.onNavigate('/$value');
    if (value == 'background') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && id == value)
          _showPreview(IslandBackgroundType.sprinkles);
      });
    }
  }

  /// Reference sidebar aside: `margin: 12px 0 12px 12px` with
  /// `height: calc(100dvh - 20px)`, so it ends 8px above the viewport. The
  /// mobile drawer reuses it at 240px with its own `4px 0 24px` shadow.
  Widget menu({bool mobile = false}) => Container(
    width: mobile ? 240 : 220,
    margin: const EdgeInsets.fromLTRB(12, 12, 0, 8),
    decoration: BoxDecoration(
      color: GalleryPalette.sidebar,
      border: Border.all(color: GalleryPalette.sidebarBorder, width: 2),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        mobile
            ? const BoxShadow(
                color: GalleryPalette.sidebarShadowMobile,
                offset: Offset(4, 0),
                blurRadius: 24,
              )
            : const BoxShadow(
                color: GalleryPalette.sidebarShadow,
                offset: Offset(0, 4),
                blurRadius: 16,
              ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: CustomPaint(
      painter: const _MenuWave(),
      child: Column(
        children: [
          InkWell(
            onTap: () => widget.onNavigate('/'),
            // The reference header is a plain clickable row: no ripple or
            // hover wash. Keyboard focus keeps a visible highlight.
            splashFactory: NoSplash.splashFactory,
            overlayColor: _focusOnlyOverlay,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: GalleryPalette.rule)),
              ),
              child: Row(
                children: [
                  // Reference logo `transform: translateY(-2px)`.
                  Transform.translate(
                    offset: const Offset(0, -2),
                    child: Image.asset(
                      'assets/reference/logo.png',
                      width: 25,
                      height: 25,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Animal Island UI',
                    style: TextStyle(
                      fontFamily: 'GROBOLD',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: GalleryPalette.shellInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GalleryScrollView(
              controller: _menu,
              padding: const EdgeInsets.only(top: 8, bottom: 82),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in galleryGroups.entries) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      // Reference `line-height: normal` measures a 17px line
                      // box (the `─` falls back to a system font).
                      child: Semantics(
                        header: true,
                        label: group.key,
                        child: ExcludeSemantics(
                          child: Text(
                            '── ${group.key} ──',
                            strutStyle: galleryNormalLine(11),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: .5,
                              color: GalleryPalette.navGroupInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final item in group.value)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          5,
                          1,
                          5,
                          item == group.value.last ? 1 : 0,
                        ),
                        child: _menuItem(item),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
  static final _focusOnlyOverlay = WidgetStateProperty.resolveWith<Color?>(
    (states) => states.contains(WidgetState.focused)
        ? IslandTokens.light.onCanvas.withValues(alpha: .12)
        : Colors.transparent,
  );

  /// The sidebar Cursor item carries the reference raindrop hover cursor.
  Widget _menuItem(GalleryEntry item) {
    Widget button = _MenuItem(
      item: item,
      active: item.id == id,
      badgePulse: _badgePulse,
      onPressed: () => goFromMenu(item.id),
    );
    if (item.id == 'cursor') {
      button = IslandCursor(
        variant: IslandCursorVariant.raindrop,
        child: button,
      );
    }
    return button;
  }

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 768;
    final showMobileNavigation = mobile && widget.path != '/';
    // Reference: widening to the desktop layout closes the drawer.
    if (_drawerOpen && !showMobileNavigation) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _closeDrawer());
    }
    final info = entry;
    final colorOrder = [
      IslandPalette.lime,
      IslandPalette.green,
      IslandPalette.pink,
      IslandPalette.purple,
      IslandPalette.blue,
      IslandPalette.yellow,
      IslandPalette.orange,
      IslandPalette.red,
      IslandPalette.yellowGreen,
      IslandPalette.brown,
      IslandPalette.peach,
    ];
    final palette =
        colorOrder[id.codeUnits.fold<int>(0, (a, b) => a + b) %
            colorOrder.length];
    Widget content;
    if (widget.path == '/') {
      content = GalleryHome(
        onNavigate: goFromHome,
        wallpaperSeed: widget.wallpaperSeed,
      );
    } else if (info == null) {
      content = const Center(child: Text('页面不存在'));
    } else {
      // Reference main: `padding: 16` with `paddingTop: 68` on mobile under
      // the fixed 52px header, so the page starts at 68 and scrolls under
      // the bar's glass. Here the viewport starts below the bar and paints
      // unclipped above it: the same pixels and scroll extent, while focus
      // and ensureVisible reveal targets below the bar, not hidden under it.
      content = GalleryScrollView(
        controller: _content,
        clipBehavior: mobile ? Clip.none : Clip.hardEdge,
        padding: EdgeInsets.fromLTRB(
          mobile ? 16 : 40,
          mobile ? 16 : 32,
          mobile ? 16 : 40,
          mobile ? 16 : 32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 18, bottom: 30),
              child: IslandTitle(
                size: IslandSize.large,
                palette: palette,
                child: Text(info.title),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: IslandTypewriter.builder(
                info.description,
                trigger: info.id,
                speed: const Duration(milliseconds: 30),
                builder: (context, shown) => Text(
                  // Browser text keeps solid ASCII slash words together. The
                  // Typewriter still exposes the original unmodified text.
                  shown.replaceAllMapped(
                    RegExp(r'(?<=[a-zA-Z0-9])/(?=[a-zA-Z0-9])'),
                    (_) => '\u2060/\u2060',
                  ),
                  strutStyle: galleryNormalLine14,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: GalleryPalette.pageDescription,
                    backgroundColor: _preview == null
                        ? null
                        : IslandTokens.light.paper,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Each reference route mounts its own page, so an opened
            // disclosure or an edited field never carries over to the next
            // route's widgets of the same type. The chart links share one page.
            if (storyBuilders[id] != null)
              KeyedSubtree(
                key: ValueKey(_pageKey),
                child: id == 'skill'
                    ? SkillStory(intro: _skillIntro)
                    : storyBuilders[id]!(context),
              ),
          ],
        ),
      );
    }
    // Reference App root: the default arrow Cursor covers the whole Gallery.
    return IslandCursor(
      child: IslandDrawerHost(
        child: Stack(
          children: [
            ExcludeFocus(
              excluding: showMobileNavigation && _drawerOpen,
              child: Scaffold(
                backgroundColor: IslandTokens.light.canvas,
                // Reference mobile top bar: `position: fixed` over the scrolling
                // main, so the page shows through its 92% glass and blur.
                extendBodyBehindAppBar: true,
                appBar: showMobileNavigation
                    ? _GalleryMobileHeader(
                        title: info?.title ?? 'Animal Island UI',
                        onBack: () => widget.onNavigate('/'),
                        onMenu: _openDrawer,
                      )
                    : null,
                body: BackgroundPreview(
                  onPreview: _showPreview,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // About eight thousand dots that never change: kept as
                      // an image, so a frame elsewhere does not redraw them.
                      const Positioned.fill(
                        child: StaticPaint(painter: _GalleryDots()),
                      ),
                      if (_preview != null)
                        Positioned.fill(
                          // Reference egg overlay: `opacity 0.45s ease` over the
                          // resident dotted wallpaper; decorative, so it may fade.
                          child: TweenAnimationBuilder<double>(
                            // `begin: 0` fades a newly mounted wallpaper in.
                            tween: Tween(begin: 0, end: _previewOn ? 1 : 0),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 450),
                            curve: Curves.ease,
                            onEnd: () {
                              if (mounted && !_previewOn) {
                                setState(() => _preview = null);
                              }
                            },
                            builder: (_, opacity, child) =>
                                Opacity(opacity: opacity, child: child),
                            child: IslandBackground(type: _preview!),
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!mobile && widget.path != '/')
                            RepaintBoundary(
                              child: FocusTraversalGroup(child: menu()),
                            ),
                          Expanded(
                            child: FocusTraversalGroup(
                              child: PrimaryScrollController(
                                controller: _content,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    top: showMobileNavigation
                                        ? _GalleryMobileHeader.height
                                        : 0,
                                  ),
                                  child: content,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (showMobileNavigation && _drawerOpen) ..._drawer(context),
          ],
        ),
      ),
    );
  }

  /// Reference mobile drawer: the 240px sidebar aside with its 12px margin
  /// over an rgba(0,0,0,.35) overlay that covers the header. The Material
  /// [Drawer] keeps its route semantics but paints nothing itself.
  List<Widget> _drawer(BuildContext context) => [
    Positioned.fill(
      child: BlockSemantics(
        child: GestureDetector(
          onTap: _closeDrawer,
          child: Semantics(
            label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
            child: const ColoredBox(color: GalleryPalette.drawerScrim),
          ),
        ),
      ),
    ),
    Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: 252,
      child: Actions(
        actions: {
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) {
              _closeDrawer();
              return null;
            },
          ),
        },
        child: FocusScope(
          node: _drawerScope,
          child: Drawer(
            width: 252,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: const RoundedRectangleBorder(),
            child: menu(mobile: true),
          ),
        ),
      ),
    ),
  ];
}

/// Gallery chrome owns the reference header geometry and its menu artwork.
class _GalleryMobileHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const _GalleryMobileHeader({
    required this.title,
    required this.onBack,
    required this.onMenu,
  });

  final String title;
  final VoidCallback onBack, onMenu;

  /// Reference fixed top bar height, border included.
  static const height = 52.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final titleStyle = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w700,
      color: GalleryPalette.shellInk,
    );
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Material(
          color: GalleryPalette.headerGlass,
          child: Container(
            height: preferredSize.height,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: GalleryPalette.rule)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _GalleryHeaderAction(
                  onPressed: onBack,
                  label: '返回首页',
                  glyph: const ExcludeSemantics(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: Text(
                        '←',
                        style: TextStyle(
                          fontSize: 20,
                          height: 1,
                          color: GalleryPalette.shellInk,
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  title,
                  style: titleStyle,
                  strutStyle: StrutStyle.fromTextStyle(
                    titleStyle,
                    forceStrutHeight: true,
                  ),
                ),
                _GalleryHeaderAction(
                  onPressed: onMenu,
                  label: '打开导航',
                  glyph: const ExcludeSemantics(
                    child: SizedBox(
                      // The observed Arial menu advance at 20px, without a
                      // system-font dependency or a missing Unicode glyph.
                      width: 17.96875,
                      height: 20,
                      child: CustomPaint(painter: _GalleryMenuGlyph()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryHeaderAction extends StatelessWidget {
  const _GalleryHeaderAction({
    required this.label,
    required this.onPressed,
    required this.glyph,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget glyph;

  @override
  Widget build(BuildContext context) => IslandTooltip(
    message: label,
    excludeFromSemantics: true,
    child: IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        foregroundColor: GalleryPalette.shellInk,
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Semantics(label: label, child: glyph),
    ),
  );
}

class _GalleryMenuGlyph extends CustomPainter {
  const _GalleryMenuGlyph();

  @override
  void paint(Canvas canvas, Size size) {
    // Reference Arial ink: equal 14x2px bars, a 6px pitch and a 3.5px
    // first-bar inset within the 20px line box. This is Gallery artwork.
    final paint = Paint()
      ..color = GalleryPalette.shellInk
      ..isAntiAlias = false;
    final left = (size.width - 14) / 2;
    for (var row = 0; row < 3; row++) {
      canvas.drawRect(Rect.fromLTWH(left, 3.5 + row * 6, 14, 2), paint);
    }
  }

  @override
  bool shouldRepaint(_GalleryMenuGlyph old) => false;
}

class _MenuWave extends CustomPainter {
  const _MenuWave();
  @override
  void paint(Canvas canvas, Size size) {
    // Reference: a 220x130 `no-repeat` image at left bottom. A wider aside
    // (the 240px drawer) keeps cream to the right of the 220px artwork.
    final y = size.height - 60;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(55, y - 30, 110, y)
        ..quadraticBezierTo(165, y + 30, 220, y)
        ..lineTo(220, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = GalleryPalette.sidebarWave,
    );
  }

  @override
  bool shouldRepaint(_MenuWave old) => false;
}

/// Reference S.menuItem: inactive hover paints `#d6dff0`, the active item
/// `#B7C6E5`, and `transition: all 0.15s` (CSS `ease`) moves the fill and the
/// text colour together on hover and navigation; there is no press ripple.
/// Both inks stay readable on every intermediate fill. Reduced motion
/// settles at once.
class _MenuItem extends StatefulWidget {
  const _MenuItem({
    required this.item,
    required this.active,
    required this.badgePulse,
    required this.onPressed,
  });
  final GalleryEntry item;
  final bool active;
  final ValueNotifier<double> badgePulse;
  final VoidCallback onPressed;
  @override
  State<_MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<_MenuItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    // CSS fades from `transparent` without passing through black.
    final fill = active
        ? GalleryPalette.navActive
        : _hovered
        ? GalleryPalette.navHover
        : GalleryPalette.navHover.withValues(alpha: 0);
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(
        end: active ? GalleryPalette.navActiveInk : GalleryPalette.navInk,
      ),
      duration: duration,
      curve: Curves.ease,
      builder: (context, ink, child) => AnimatedContainer(
        duration: duration,
        curve: Curves.ease,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
        ),
        // A browser drops `:focus-visible` on a pointer press. The keyboard
        // highlight left on another row would otherwise stay beside the
        // newly selected one.
        child: Listener(
          onPointerDown: (_) {
            final focus = FocusManager.instance.primaryFocus;
            // The focused widget may have left the tree with its page (a
            // home button pressed to come here) before focus moved on.
            final holder = focus?.context;
            if (holder == null || !holder.mounted) return;
            final owner = holder.findAncestorStateOfType<_MenuItemState>();
            if (owner != null && owner != this) focus!.unfocus();
          },
          child: Semantics(
            selected: active,
            child: TextButton(
              onPressed: widget.onPressed,
              onHover: (hovered) => setState(() => _hovered = hovered),
              style:
                  TextButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    minimumSize: const Size(0, 40),
                    visualDensity: VisualDensity.standard,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.fromLTRB(26, 0, 12, 0),
                    backgroundColor: Colors.transparent,
                    foregroundColor: ink,
                    splashFactory: NoSplash.splashFactory,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Nunito',
                      fontFamilyFallback: galleryCjkFallback,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ).copyWith(
                    // Keyboard focus keeps a visible highlight; hover and press
                    // paint through the animated fill above.
                    overlayColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.focused)
                          ? IslandTokens.light.onCanvas.withValues(alpha: .12)
                          : Colors.transparent,
                    ),
                    side: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.focused)
                          ? BorderSide(
                              color: IslandTokens.light.focus,
                              width: 2,
                            )
                          : BorderSide.none,
                    ),
                  ),
              child: child!,
            ),
          ),
        ),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(child: Text(widget.item.label)),
          if (widget.item.isNew)
            _NewBadge(active: active, pulse: widget.badgePulse),
        ],
      ),
    );
  }
}

/// Reference S.menuBadge. Inactive: `linear-gradient(135deg,#fc736d,#f7825a)`
/// with a `0 1px 0 rgba(114,93,66,.25)` shadow; active: a white pill with a
/// `.15` shadow. `menuBadgePulse` scales 1 -> 1.08 -> 1 over 1.8s
/// ease-in-out. Text uses the readable danger roles (authorized colour
/// difference from the reference white / #fc736d text); reduced motion holds
/// the resting scale.
class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.active, required this.pulse});
  final bool active;
  final ValueNotifier<double> pulse;

  @override
  Widget build(BuildContext context) {
    // The pulse repeats indefinitely. The outer boundary keeps a step from
    // repainting the sidebar; the inner one keeps the badge's own picture, so
    // a step only moves a layer.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: pulse,
        builder: (_, child) {
          final t = pulse.value;
          final rise = Curves.easeInOut.transform(t < .5 ? t * 2 : 2 - t * 2);
          return Transform.scale(scale: 1 + .08 * rise, child: child);
        },
        child: RepaintBoundary(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: active ? GalleryPalette.newBadgeActive : null,
              gradient: active
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        IslandColorway.red.accent,
                        GalleryPalette.newBadgeGradientEnd,
                      ],
                    ),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: active
                      ? GalleryPalette.newBadgeShadowActive
                      : GalleryPalette.newBadgeShadow,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              'NEW',
              strutStyle: const StrutStyle(
                fontSize: 9,
                height: 14 / 9,
                forceStrutHeight: true,
              ),
              style: TextStyle(
                fontSize: 9,
                height: 14 / 9,
                fontWeight: FontWeight.w800,
                letterSpacing: .6,
                color: active
                    ? IslandTokens.light.dangerText
                    : IslandTokens.light.onDanger,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryDots extends CustomPainter {
  const _GalleryDots();
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 14 || size.height <= 14) return;
    for (final (step, strokeWidth, color) in [
      (28.0, 3.0, GalleryPalette.wallpaperLargeDot),
      (14.0, 2.0, GalleryPalette.wallpaperSmallDot),
    ]) {
      final cols = ((size.width - 14) / step).ceil();
      final rows = ((size.height - 14) / step).ceil();
      if (cols <= 0 || rows <= 0) continue;
      final points = Float32List(cols * rows * 2);
      var i = 0;
      for (var c = 0; c < cols; c++) {
        final x = 14.0 + c * step;
        for (var r = 0; r < rows; r++) {
          points[i++] = x;
          points[i++] = 14.0 + r * step;
        }
      }
      canvas.drawRawPoints(
        PointMode.points,
        points,
        Paint()
          ..color = color
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_GalleryDots old) => false;
}
