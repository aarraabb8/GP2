import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../missions/widgets/mission_widgets.dart' show sizeLabel;
import '../data/trip_map_store.dart';
import '../data/trip_route.dart';
import '../screens/trip_map_screen.dart';

/// Builds a trip's route, with the towns the traveller chose or its own.
typedef TripRouteBuilder = TripRoute? Function(List<JordanTown>? towns);

String stampPlaces(BuildContext context, int n) => n == 0
    ? context.tr('no stamp places', 'بدون أماكن أختام')
    : context.tr('$n stamp ${n == 1 ? 'place' : 'places'}', arCount(n, one: 'مكان ختم واحد', two: 'مكانا ختم', few: 'أماكن أختام', many: 'مكان ختم'));

/// One line on where a trip map stands.
String tripMapStatus(BuildContext context, TripMap m) => switch (m.phase) {
      TripMapPhase.ready => context.tr('Saved on this device · ${sizeLabel(context, m.bytes)}', 'محفوظة على جهازك · ${sizeLabel(context, m.bytes)}'),
      TripMapPhase.waiting => context.tr('Waiting for the other map', 'بتستنى الخريطة الثانية تخلص'),
      TripMapPhase.downloading => context.tr('Downloading · ${(m.progress * 100).floor()}%', 'عم تنزل · ${(m.progress * 100).floor()}٪'),
      TripMapPhase.paused => context.tr('Paused at ${(m.progress * 100).floor()}%', 'وقفت عند ${(m.progress * 100).floor()}٪'),
      TripMapPhase.failed when m.failure == TripMapFailure.storage => context.tr('No room left on this device', 'ما ضل مساحة على جهازك'),
      TripMapPhase.failed => context.tr('The connection dropped. What came down is kept.', 'انقطع الاتصال. اللي نزل محفوظ.'),
      TripMapPhase.none => context.tr('Not downloaded yet', 'لسا ما نزلت'),
    };

/// The way to a trip's offline map from the trip itself.
class TripMapCard extends StatefulWidget {
  const TripMapCard({super.key, required this.tripId, required this.title, required this.route, this.showTitle = false});

  /// As in [TripRoute.id].
  final String tripId;
  final String title;
  final TripRouteBuilder route;

  /// Names the trip, for a list of several.
  final bool showTitle;

  @override
  State<TripMapCard> createState() => _TripMapCardState();
}

class _TripMapCardState extends State<TripMapCard> {
  final store = TripMapStore.instance;

  @override
  void initState() {
    super.initState();
    store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final c = context.js;
          final route = widget.route(store.townsOf(widget.tripId));
          final map = store.of(widget.tripId);
          return Material(
            color: c.oliveTint,
            borderRadius: BorderRadius.circular(JsRadius.xl),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => TripMapScreen(tripId: widget.tripId, title: widget.title, route: widget.route),
              )),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Icon(map?.isUsable ?? false ? Icons.offline_pin_outlined : Icons.download_for_offline_outlined, color: c.textBrand, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(widget.showTitle ? bidi(widget.title) : context.tr('Trip map without internet', 'خريطة الرحلة بدون نت'), role: JsText.title),
                        const SizedBox(height: 2),
                        JsLabel(
                          map != null
                              ? tripMapStatus(context, map)
                              : route == null
                                  ? context.tr('Choose where you are going and download the road', 'اختار وين رايح ونزّل الطريق')
                                  : route.towns.length < 2
                                      ? context.tr('Download the map · ${stampPlaces(context, route.stamps.length)}', 'نزّل الخريطة · ${stampPlaces(context, route.stamps.length)}')
                                      : context.tr('Download the road · ${stampPlaces(context, route.stamps.length)}', 'نزّل الطريق · ${stampPlaces(context, route.stamps.length)}'),
                          role: JsText.bodyS,
                          color: c.textSecondary,
                        ),
                      ]),
                    ),
                    Icon(Icons.chevron_right, color: c.textBrand),
                  ]),
                  if (map != null && map.isBusy) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: map.total == 0 ? null : map.progress, minHeight: 5, borderRadius: BorderRadius.circular(3), color: c.primary, backgroundColor: c.surface),
                  ],
                ]),
              ),
            ),
          );
        },
      );
}
