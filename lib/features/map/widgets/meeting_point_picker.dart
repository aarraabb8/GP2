import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../data/map_points.dart';
import 'js_map.dart';

/// Provider meeting-point picker (Figma G11).
///
/// Tap the map to move the pin. With [MeetingPoint.approximateOnly] on,
/// guests see only a ~500 m area until a booking is accepted.
///
/// Note: the listing editor that will persist this value is not connected to
/// the backend yet (see docs/maps_provider.md · "Deferred").
class MeetingPointPicker extends StatefulWidget {
  const MeetingPointPicker({super.key, required this.value, required this.onChanged});

  final MeetingPoint value;
  final ValueChanged<MeetingPoint> onChanged;

  @override
  State<MeetingPointPicker> createState() => _MeetingPointPickerState();
}

class _MeetingPointPickerState extends State<MeetingPointPicker> {
  late final _name = TextEditingController(text: widget.value.publicName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final v = widget.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        child: SizedBox(
          height: 260,
          child: JsMap(
            initialCenter: v.exact,
            initialZoom: 14,
            points: [
              MapPoint(
                id: 'meeting',
                category: MapCategory.place,
                position: v.exact,
                titleEn: 'Meeting point (only you see the exact pin)',
                titleAr: 'نقطة اللقاء (أنت فقط ترى الدبوس الدقيق)',
                subtitleEn: '',
                subtitleAr: '',
              ),
            ],
            selectedId: 'meeting',
            areas: v.approximateOnly ? [(v.publicPosition, MeetingPoint.areaRadiusMeters)] : const [],
            onMapTap: (LatLng p) => widget.onChanged(v.copyWith(exact: p)),
          ),
        ),
      ),
      const SizedBox(height: 6),
      JsLabel(context.tr('Tap the map to move the pin.', 'اضغط على الخريطة لتحريك الدبوس.'), role: JsText.bodyS, color: c.textTertiary),
      const SizedBox(height: 12),
      TextField(
        controller: _name,
        decoration: InputDecoration(
          labelText: context.tr('Meeting point name (shown to guests)', 'اسم نقطة اللقاء (يظهر للضيوف)'),
          helperText: context.tr('A public landmark, not a house number.', 'معلم عام، وليس رقم منزل.'),
        ),
        onChanged: (s) => widget.onChanged(v.copyWith(publicName: s)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: v.approximateOnly,
        onChanged: (b) => widget.onChanged(v.copyWith(approximateOnly: b)),
        title: Text(context.tr('Show only an approximate area until a booking is accepted', 'اعرض منطقة تقريبية فقط حتى قبول الحجز')),
        subtitle: Text(context.tr('Recommended for home-based experiences.', 'يُنصح به للتجارب في المنزل.')),
      ),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
        child: JsLabel(
          context.tr('Your home address stays private. The exact pin is shared only with guests whose booking you accepted.',
              'عنوان منزلك يبقى خاصًا. يُشارك الدبوس الدقيق فقط مع الضيوف الذين قبلت حجزهم.'),
          role: JsText.bodyS,
        ),
      ),
    ]);
  }
}
