import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/maps/map_config.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../data/map_points.dart';
import 'open_map_layer.dart';

/// Marker colour and icon per category (Figma MAPS · marker set).
({IconData icon, Color color}) mapCategoryStyle(BuildContext context, MapCategory c) {
  final js = context.js;
  return switch (c) {
    MapCategory.place => (icon: Icons.approval_outlined, color: js.primary),
    MapCategory.food => (icon: Icons.restaurant, color: js.textAccent),
    MapCategory.experience => (icon: Icons.groups_2_outlined, color: js.warning),
  };
}

String mapCategoryLabel(BuildContext context, MapCategory c) => switch (c) {
      MapCategory.place => context.tr('Places', 'أماكن'),
      MapCategory.food => context.tr('Food', 'أكل'),
      MapCategory.experience => context.tr('Experiences', 'تجارب'),
    };

/// A numbered or category stop drawn on top of the map.
@immutable
class MapStop {
  const MapStop(this.position, this.label);
  final LatLng position;
  final String label;
}

/// Shared interactive map (flutter_map + the configured tile provider).
///
/// Handles: light/dark tiles, required attribution, the "not configured"
/// state in release builds, tile-load failure with an optional list fallback,
/// and a development-tiles warning.
class JsMap extends StatefulWidget {
  const JsMap({
    super.key,
    this.points = const [],
    this.selectedId,
    this.onSelect,
    this.controller,
    this.initialCenter = jordanCentre,
    this.initialZoom = 7,
    this.me,
    this.route = const [],
    this.stops = const [],
    this.areas = const [],
    this.style,
    this.onShowList,
    this.onMapTap,
    this.interactive = true,
    this.config,
    this.fitPoints = const [],
    this.ways = const [],
    this.savedOnly = false,
  });

  final List<MapPoint> points;
  final String? selectedId;
  final ValueChanged<MapPoint>? onSelect;
  final MapController? controller;
  final LatLng initialCenter;
  final double initialZoom;

  /// The traveller's position, when they shared it.
  final LatLng? me;

  /// Polyline through itinerary stops, in order.
  final List<LatLng> route;

  /// Numbered stops (planner).
  final List<MapStop> stops;

  /// Approximate areas (circle, metres).
  final List<(LatLng, double)> areas;

  /// Forces a style; defaults to streets / streets-dark by theme.
  final MapStyle? style;

  /// Shown on the unavailable / failed states.
  final VoidCallback? onShowList;
  final void Function(LatLng)? onMapTap;
  final bool interactive;

  /// Overrides [MapConfig.current] (tests).
  final MapConfig? config;

  /// When two or more points are given, the camera starts fitted to them.
  final List<LatLng> fitPoints;

  /// Thinner lines next to the [route]: the way from a town to a place.
  final List<List<LatLng>> ways;

  /// Draws only from the maps downloaded to this device.
  final bool savedOnly;

  @override
  State<JsMap> createState() => _JsMapState();
}

class _JsMapState extends State<JsMap> {
  int _tileErrors = 0;
  bool _failed = false;
  int _attempt = 0;

  MapConfig get _config => widget.config ?? MapConfig.current;

  void _onTileError() {
    _tileErrors++;
    if (_failed || _tileErrors < 6) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  void _onStyleFailed() {
    if (mounted && !_failed) setState(() => _failed = true);
  }

  void _retry() => setState(() {
        _failed = false;
        _tileErrors = 0;
        _attempt++;
      });

  @override
  Widget build(BuildContext context) {
    final cfg = _config;
    if (!cfg.isAvailable && !widget.savedOnly) {
      return MapUnavailable(
        title: context.tr('Map isn’t available in this build', 'الخريطة غير متاحة في هذه النسخة'),
        message: context.tr('The map provider key is not configured. Places are still available as a list.',
            'مفتاح مزوّد الخرائط غير مُعدّ. الأماكن متاحة كقائمة.'),
        onShowList: widget.onShowList,
      );
    }
    if (_failed) {
      return MapUnavailable(
        title: context.tr('The map didn’t load', 'لم يتم تحميل الخريطة'),
        message: context.tr('Check your connection. Places and experiences are still available as a list.',
            'تحقق من الاتصال. الأماكن والتجارب ما زالت متاحة كقائمة.'),
        onRetry: _retry,
        onShowList: widget.onShowList,
      );
    }
    final c = context.js;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final style = widget.style ?? (dark ? MapStyle.streetsDark : MapStyle.streets);
    return Stack(children: [
      FlutterMap(
        key: ValueKey(_attempt),
        mapController: widget.controller,
        options: MapOptions(
          initialCenter: widget.initialCenter,
          initialZoom: widget.initialZoom,
          initialCameraFit: widget.fitPoints.length < 2
              ? null
              : CameraFit.bounds(bounds: LatLngBounds.fromPoints(widget.fitPoints), padding: const EdgeInsets.all(48), maxZoom: 12),
          minZoom: 5.5,
          maxZoom: 17,
          backgroundColor: c.surfaceAlt,
          interactionOptions: InteractionOptions(
            flags: widget.interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
          ),
          onTap: widget.onMapTap == null ? null : (_, p) => widget.onMapTap!(p),
        ),
        children: [
          if (widget.savedOnly ? MapConfig.openMapStyleUrl(style) : cfg.vectorStyleUrl(style) case final String url)
            OpenMapLayer(
              // A new theme or language needs a new style.
              key: ValueKey('$url|${context.isRtl}|${widget.savedOnly}'),
              savedOnly: widget.savedOnly,
              styleUrl: url,
              language: context.isRtl ? 'ar' : 'en',
              onFailed: _onStyleFailed,
            )
          else TileLayer(
            urlTemplate: cfg.tileUrl(style),
            userAgentPackageName: 'com.jordanside.app',
            retinaMode: cfg.supportsRetina && RetinaMode.isHighDensity(context),
            errorTileCallback: (_, __, ___) => _onTileError(),
          ),
          // Route and approximate areas are painted with our own layer:
          // flutter_map 8.3's PolylineLayer/CircleLayer hit a debug
          // assertion ("Infinite loop going beyond 30 for world width") on
          // the web build and drew nothing.
          if (widget.areas.isNotEmpty || widget.route.length > 1 || widget.ways.isNotEmpty)
            _OverlayLayer(route: widget.route, ways: widget.ways, areas: widget.areas, color: c.primary),
          MarkerLayer(markers: [
            for (final p in widget.points)
              Marker(
                point: p.position,
                width: p.id == widget.selectedId ? 48 : 36,
                height: p.id == widget.selectedId ? 48 : 36,
                child: _MarkerDot(
                  point: p,
                  selected: p.id == widget.selectedId,
                  onTap: widget.onSelect == null ? null : () => widget.onSelect!(p),
                ),
              ),
            for (var i = 0; i < widget.stops.length; i++)
              Marker(
                point: widget.stops[i].position,
                width: 34,
                height: 34,
                child: Semantics(
                  label: context.tr('Stop ${i + 1}: ${widget.stops[i].label}', 'المحطة ${i + 1}: ${widget.stops[i].label}'),
                  child: _Bubble(color: c.primary, child: Text('${i + 1}', style: TextStyle(color: c.textOnBrand, fontWeight: FontWeight.w700))),
                ),
              ),
            if (widget.me != null)
              Marker(
                point: widget.me!,
                width: 22,
                height: 22,
                child: Semantics(
                  label: context.tr('Your location', 'موقعك'),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF9AB7D4) : const Color(0xFF3C5A78), // Figma state/info
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
              ),
          ]),
          RichAttributionWidget(
            alignment: context.isRtl ? AttributionAlignment.bottomLeft : AttributionAlignment.bottomRight,
            attributions: [
              for (final a in widget.savedOnly ? MapConfig.openMapAttributions : cfg.attributions)
                TextSourceAttribution(
                  a,
                  prependCopyright: false, // the names carry their own ©
                  onTap: () => launchUrl(Uri.parse(switch (a) {
                    '© MapTiler' => 'https://www.maptiler.com/copyright/',
                    'OpenFreeMap' => 'https://openfreemap.org',
                    '© OpenMapTiles' => 'https://www.openmaptiles.org/',
                    _ => 'https://www.openstreetmap.org/copyright',
                  })),
                ),
            ],
          ),
        ],
      ),
      if (cfg.isDevelopmentOnly && !widget.savedOnly)
        PositionedDirectional(
          start: 8,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: c.warningBg, borderRadius: BorderRadius.circular(JsRadius.pill)),
            child: JsLabel(context.tr('Development map tiles', 'خرائط للتطوير فقط'), role: JsText.labelM, color: c.warning),
          ),
        ),
    ]);
  }
}

class _MarkerDot extends StatelessWidget {
  const _MarkerDot({required this.point, required this.selected, this.onTap});
  final MapPoint point;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = mapCategoryStyle(context, point.category);
    return Semantics(
      button: true,
      selected: selected,
      label: context.tr(point.titleEn, point.titleAr),
      child: GestureDetector(
        onTap: onTap,
        child: _Bubble(
          color: s.color,
          ring: selected ? 4 : 2.5,
          child: Icon(point.icon ?? (point.destination != null ? Icons.place : s.icon), size: selected ? 22 : 17, color: Colors.white),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.color, required this.child, this.ring = 2.5});
  final Color color;
  final Widget child;
  final double ring;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: ring),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Center(child: child),
      );
}

/// Honest replacement for the map when there are no tiles to show.
class MapUnavailable extends StatelessWidget {
  const MapUnavailable({super.key, required this.title, required this.message, this.onRetry, this.onShowList});
  final String title, message;
  final VoidCallback? onRetry, onShowList;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ColoredBox(
      color: c.surfaceAlt,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.map_outlined, size: 36, color: c.textTertiary),
              const SizedBox(height: 12),
              JsLabel(title, role: JsText.title, align: TextAlign.center),
              const SizedBox(height: 6),
              JsLabel(message, role: JsText.bodyS, color: c.textSecondary, align: TextAlign.center),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                if (onRetry != null) OutlinedButton(onPressed: onRetry, child: Text(context.tr('Try again', 'حاول مجددًا'))),
                if (onShowList != null) FilledButton(onPressed: onShowList, child: Text(context.tr('Show as list', 'اعرض كقائمة'))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}


/// Paints the route polyline and approximate-area circles in screen space
/// (independent of flutter_map's multi-world feature layers).
class _OverlayLayer extends StatelessWidget {
  const _OverlayLayer({required this.route, required this.ways, required this.areas, required this.color});
  final List<LatLng> route;
  final List<List<LatLng>> ways;
  final List<(LatLng, double)> areas;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    Offset px(LatLng p) => camera.latLngToScreenOffset(p);
    const d = Distance();
    final circles = <(Offset, double)>[
      for (final (p, meters) in areas)
        () {
          final c = px(p);
          final edge = px(d.offset(p, meters, 0));
          return (c, (c - edge).distance);
        }(),
    ];
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _OverlayPainter(points: [for (final p in route) px(p)], ways: [for (final w in ways) [for (final p in w) px(p)]], circles: circles, color: color),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({required this.points, required this.ways, required this.circles, required this.color});
  final List<Offset> points;
  final List<List<Offset>> ways;
  final List<(Offset, double)> circles;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (c, r) in circles) {
      canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.16));
      canvas.drawCircle(c, r, Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
    for (final (line, width) in [for (final w in ways) (w, 2.5), (points, 4.0)]) {
      if (line.length < 2) continue;
      final path = Path()..moveTo(line.first.dx, line.first.dy);
      for (final p in line.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => true;
}
