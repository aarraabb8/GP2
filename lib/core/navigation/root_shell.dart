import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/explore/places_explore_screen.dart';
import '../../features/discover/screens/home_screen.dart';
import '../../features/missions/services/mission_sync_service.dart';
import '../../features/missions/services/offline_map_store.dart';
import '../../features/passport/data/passport_catalog.dart';
import '../../features/passport/screens/passport_detail_screens.dart';
import '../../features/passport/screens/passport_screen.dart';
import '../../features/planner/screens/plan_screen.dart';
import '../../features/trips/screens/my_trips_screen.dart';
import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import '../widgets/js_components.dart';

/// The five root destinations (Figma "Nav/Tab Bar V4", local-first):
/// Home (local trips & people) · Explore (places) · Plan (trip planner) ·
/// Trips · Passport. Profile opens from the Home header avatar.
enum RootTab { home, explore, plan, trips, passport }

/// Lets screens inside the shell switch tabs without knowing about it.
class RootShellScope extends InheritedWidget {
  const RootShellScope({super.key, required this.index, required this.select, required super.child});

  final int index;
  final ValueChanged<int> select;

  static RootShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RootShellScope>();

  @override
  bool updateShouldNotify(RootShellScope old) => old.index != index;
}

/// App shell for signed-in (or demo) travellers.
///
/// Each tab owns a nested [Navigator] kept alive in an [IndexedStack], so
/// scroll positions, filters and half-filled forms survive tab switches.
/// Detail screens push inside their tab and show [JsBackButton]; root tabs
/// never do. Android Back pops the current tab first, then returns to Home,
/// then leaves the app. iOS edge-swipe works per tab route.
class RootShell extends StatefulWidget {
  const RootShell({super.key, this.initialTab = RootTab.home});

  final RootTab initialTab;

  /// Opens a stamp with a sensible parent path: Passport tab → region →
  /// stamp. Use for notifications and links so Back always has somewhere
  /// to go.
  static void openStamp(BuildContext context, String stampId) {
    final state = context.findAncestorStateOfType<_RootShellState>();
    final stamp = PassportCatalog.stamp(stampId);
    if (state == null || stamp == null) return;
    state._select(RootTab.passport.index);
    // The Passport tab's navigator may not exist until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = state._keys[RootTab.passport.index].currentState;
      nav?.popUntil((r) => r.isFirst);
      nav?.push(MaterialPageRoute<void>(builder: (_) => RegionScreen(regionId: stamp.regionId)));
      nav?.push(MaterialPageRoute<void>(builder: (_) => StampDetailScreen(stampId: stampId)));
    });
  }

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  late int _index = widget.initialTab.index;
  final _keys = List.generate(RootTab.values.length, (_) => GlobalKey<NavigatorState>());
  final _built = <int>{};

  @override
  void initState() {
    super.initState();
    // Upload queued mission visits when online; load offline map state.
    // Both are safe offline and never block the UI. Skipped on the web
    // (no device file system for private mission photos) and under
    // `flutter test`, where platform plugins are not registered; mission
    // services have their own tests.
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) {
      MissionSyncService.instance.start().ignore();
      OfflineMapStore.instance.ensureLoaded().ignore();
    }
  }

  Widget _root(RootTab t) => switch (t) {
        RootTab.home => const HomeScreen(),
        RootTab.explore => const PlacesExploreScreen(),
        RootTab.plan => const TripPlannerScreen(),
        RootTab.trips => const MyTripsScreen(),
        RootTab.passport => const PassportScreen(),
      };

  void _select(int i) {
    if (i == _index) {
      // Re-tapping the active tab returns to its first screen.
      _keys[i].currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() => _index = i);
  }

  Future<void> _onBack() async {
    final nav = _keys[_index].currentState;
    if (nav != null && await nav.maybePop()) return;
    if (_index != RootTab.home.index) {
      setState(() => _index = RootTab.home.index);
      return;
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Never a second bar: a shell opened inside a tab shows only its screen.
    if (RootShellScope.maybeOf(context) != null) return _root(widget.initialTab);
    _built.add(_index);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: RootShellScope(
        index: _index,
        select: _select,
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= JsTabBar.railBreakpoint;
          final stack = IndexedStack(
            index: _index,
            children: [
              for (final t in RootTab.values)
                // Tabs are built the first time they are opened, then kept.
                _built.contains(t.index)
                    ? HeroControllerScope.none(
                        child: Navigator(
                          key: _keys[t.index],
                          onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _root(t)),
                        ),
                      )
                    : const SizedBox.shrink(),
            ],
          );
          if (!wide) {
            return Scaffold(body: stack, bottomNavigationBar: JsTabBar(selected: _index, onTap: _select));
          }
          // Tablet landscape / desktop: side rail, and the phone-first
          // screens in a centred column instead of stretched edge to edge.
          final c = context.js;
          return Scaffold(
            backgroundColor: c.canvas,
            body: Row(children: [
              JsSideRail(selected: _index, onTap: _select),
              // Its own semantics boundary: the tab's Navigator otherwise hides
              // the rail beside it from screen readers.
              Expanded(
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: JsTabBar.wideContentWidth),
                    child: DecoratedBox(
                      decoration: BoxDecoration(border: BorderDirectional(start: BorderSide(color: c.border), end: BorderSide(color: c.border))),
                      child: stack,
                    ),
                  ),
                ),
                ),
              ),
            ]),
          );
        }),
      ),
    );
  }
}

/// Bottom tab bar (Figma "Nav/Tab Bar V4"): Home · Explore · Plan ·
/// Trips · Passport, always labelled. Row order follows the reading
/// direction, so Home sits on the right in Arabic.
class JsTabBar extends StatelessWidget {
  const JsTabBar({super.key, required this.selected, required this.onTap});

  final int selected;
  final ValueChanged<int> onTap;

  /// From this width the shell shows [JsSideRail] instead of the bottom bar.
  static const double railBreakpoint = 840;

  /// Width of the centred content column on wide screens.
  static const double wideContentWidth = 720;

  static List<String> labelsOf(BuildContext context) => [
        context.tr('Home', 'الرئيسية'),
        context.tr('Explore', 'استكشف'),
        context.tr('Plan', 'خطّط'),
        context.tr('Trips', 'رحلاتي'),
        context.tr('Passport', 'الجواز'),
      ];

  static Widget iconOf(BuildContext context, int i, bool on) {
    final c = context.js;
    final color = on ? JsColors.basalt : c.navFgMuted;
    return i == 4 ? JsPassportIcon(size: 22, color: color) : Icon(_icons[i], size: 22, color: color);
  }

  static const _icons = [
    Icons.home_outlined,
    Icons.explore_outlined,
    Icons.route_outlined,
    Icons.calendar_month_outlined,
    Icons.badge_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final labels = [
      context.tr('Home', 'الرئيسية'),
      context.tr('Explore', 'استكشف'),
      context.tr('Plan', 'خطّط'),
      context.tr('Trips', 'رحلاتي'),
      context.tr('Passport', 'الجواز'),
    ];
    return Material(
      color: c.navBg,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < 5; i++)
                Expanded(
                  child: Semantics(
                    selected: selected == i,
                    button: true,
                    label: labels[i],
                    onTap: () => onTap(i),
                    child: ExcludeSemantics(
                      child: InkWell(
                        onTap: () => onTap(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 30,
                              decoration: BoxDecoration(
                                color: selected == i ? c.accent : Colors.transparent,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              // Basalt on brass = 7.1:1.
                              alignment: Alignment.center,
                              child: i == 4
                                  ? JsPassportIcon(size: 22, color: selected == i ? JsColors.basalt : c.navFgMuted)
                                  : Icon(_icons[i], size: 22, color: selected == i ? JsColors.basalt : c.navFgMuted),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: JsType.of(context, JsText.labelM, color: selected == i ? c.navFg : c.navFgMuted)
                                  .copyWith(fontSize: 11, height: 1.2, fontWeight: selected == i ? FontWeight.w600 : FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Passport icon from the Figma icon set: a booklet with the brand
/// eight-point star (24-unit grid, 1.8 stroke).
class JsPassportIcon extends StatelessWidget {
  const JsPassportIcon({super.key, this.size = 24, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _PassportIconPainter(color ?? IconTheme.of(context).color ?? const Color(0xFF141615)),
      );
}

class _PassportIconPainter extends CustomPainter {
  const _PassportIconPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(RRect.fromLTRBR(5, 2.5, 19, 21.5, const Radius.circular(2)), p);
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final r = k.isEven ? 4.6 : 2.9;
      final a = (-90 + k * 22.5) * math.pi / 180;
      final o = Offset(12 + r * math.cos(a), 11 + r * math.sin(a));
      k == 0 ? star.moveTo(o.dx, o.dy) : star.lineTo(o.dx, o.dy);
    }
    star.close();
    canvas.drawPath(star, p..strokeWidth = 1.5);
    canvas.drawLine(const Offset(9, 17.5), const Offset(15, 17.5), p..strokeWidth = 1.8);
  }

  @override
  bool shouldRepaint(_PassportIconPainter o) => o.color != color;
}

/// Side navigation for wide windows: the same five destinations as
/// [JsTabBar], stacked vertically, always labelled.
class JsSideRail extends StatelessWidget {
  const JsSideRail({super.key, required this.selected, required this.onTap});

  final int selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final labels = JsTabBar.labelsOf(context);
    return Material(
      color: c.navBg,
      child: SafeArea(
        child: SizedBox(
          width: 96,
          child: Column(children: [
            const SizedBox(height: 20),
            for (var i = 0; i < 5; i++)
              Semantics(
                selected: selected == i,
                button: true,
                label: labels[i],
                onTap: () => onTap(i),
                child: ExcludeSemantics(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: SizedBox(
                      height: 72,
                      width: double.infinity,
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 52,
                          height: 32,
                          decoration: BoxDecoration(color: selected == i ? c.accent : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.center,
                          child: JsTabBar.iconOf(context, i, selected == i),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: JsType.of(context, JsText.labelM, color: selected == i ? c.navFg : c.navFgMuted)
                              .copyWith(fontSize: 12, height: 1.2, fontWeight: selected == i ? FontWeight.w600 : FontWeight.w500),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
