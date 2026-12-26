import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../bookings/widgets/booking_widgets.dart';
import '../missions/services/geo.dart';
import '../missions/services/location_service.dart';

/// Official numbers used by the Emergency screen.
///
/// * 911 — Jordan's unified emergency number (police, ambulance, civil
///   defence), per the Jordan e-Government portal.
/// * 117777 — Tourist Police hotline, as reported by the Petra News Agency
///   (2 March 2026). Re-confirm with the Public Security Directorate before
///   each release.
abstract final class EmergencyNumbers {
  static const unified = '911';
  static const touristPolice = '117777';
}

/// Kinds of nearby help.
enum NearbyKind { hospital, clinic, police }

/// Builds the links the Emergency screen opens. Pure, so it is tested.
abstract final class EmergencyLinks {
  static Uri call(String number) => Uri(scheme: 'tel', path: number);

  static String _query(NearbyKind k) => switch (k) {
        NearbyKind.hospital => 'hospital',
        NearbyKind.clinic => 'medical clinic',
        NearbyKind.police => 'police station',
      };

  /// Maps search for [kind] around [fix] (or around the user's current
  /// area when [fix] is null — Maps then uses its own location).
  static Uri nearby(NearbyKind kind, LocationFix? fix) {
    final q = _query(kind);
    if (fix == null) {
      return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$q near me'});
    }
    return Uri.parse('https://www.google.com/maps/search/${Uri.encodeComponent(q)}/@${fix.latitude},${fix.longitude},15z');
  }

  /// Directions to the nearest [kind] from [fix].
  static Uri directions(NearbyKind kind, LocationFix? fix) => Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        if (fix != null) 'origin': '${fix.latitude},${fix.longitude}',
        'destination': _query(kind),
        'travelmode': 'driving',
      });

  /// The user's own position on a map.
  static Uri myLocation(LocationFix fix) =>
      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '${fix.latitude},${fix.longitude}'});
}

enum _LocState { idle, locating, ready, denied, deniedForever, serviceOff, failed }

/// Emergency (Figma page 22, EM1–EM7).
class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key, this.location});
  final LocationService? location;

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  late final LocationService loc = widget.location ?? GeolocatorLocationService.instance;
  _LocState state = _LocState.idle;
  LocationFix? fix;

  @override
  void initState() {
    super.initState();
    _locate(request: false);
  }

  Future<void> _locate({required bool request}) async {
    setState(() => state = _LocState.locating);
    try {
      var a = await loc.availability();
      if (a == LocationAvailability.denied && request) a = await loc.requestPermission();
      final next = switch (a) {
        LocationAvailability.ready => null,
        LocationAvailability.denied => _LocState.denied,
        LocationAvailability.deniedForever => _LocState.deniedForever,
        LocationAvailability.serviceDisabled => _LocState.serviceOff,
      };
      if (next != null) {
        if (mounted) setState(() => state = next);
        return;
      }
      final f = await loc.currentFix();
      if (mounted) {
        setState(() {
          fix = f;
          state = _LocState.ready;
        });
      }
    } on Object {
      if (mounted) setState(() => state = _LocState.failed);
    }
  }

  Future<void> _open(Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not open ${uri.scheme == 'tel' ? 'the phone app' : 'Maps'}.',
        'تعذّر فتح ${uri.scheme == 'tel' ? 'تطبيق الهاتف' : 'الخرائط'}.');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Emergency', 'الطوارئ')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
        // 911 — largest target on the screen.
        Semantics(
          button: true,
          label: context.tr('Call 911', 'اتصل بـ 911'),
          child: Material(
            color: c.danger,
            borderRadius: BorderRadius.circular(JsRadius.xl),
            child: InkWell(
              borderRadius: BorderRadius.circular(JsRadius.xl),
              onTap: () => _open(EmergencyLinks.call(EmergencyNumbers.unified)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(color: Color(0x38FFFFFF), shape: BoxShape.circle),
                    child: const Icon(Icons.call, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.tr('Call 911', 'اتصل بـ 911'), style: JsType.of(context, JsText.h2, color: Colors.white)),
                      Text(
                        context.tr('Police · Ambulance · Civil Defence — Jordan’s unified emergency number',
                            'الشرطة · الإسعاف · الدفاع المدني — رقم الطوارئ الموحّد في الأردن'),
                        style: JsType.of(context, JsText.bodyS, color: Colors.white),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ContactRow(
          icon: Icons.local_police_outlined,
          title: context.tr('Tourist Police', 'الشرطة السياحية'),
          detail: context.tr('${EmergencyNumbers.touristPolice} · hotline for visitors', '${EmergencyNumbers.touristPolice} · الخط الساخن للزوّار'),
          onCall: () => _open(EmergencyLinks.call(EmergencyNumbers.touristPolice)),
        ),
        const SizedBox(height: 20),
        JsSectionHeader(title: context.tr('Your location', 'موقعك')),
        const SizedBox(height: 8),
        _locationCard(context),
        const SizedBox(height: 20),
        JsSectionHeader(title: context.tr('Nearest help', 'أقرب مساعدة')),
        const SizedBox(height: 4),
        Text(
          context.tr('Opens Maps with places near you. Results come from the map provider, not JordanSide.',
              'يفتح الخرائط بالأماكن القريبة منك. النتائج من مزوّد الخرائط وليس من JordanSide.'),
          style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
        ),
        const SizedBox(height: 8),
        for (final (kind, icon, en, ar) in const [
          (NearbyKind.hospital, Icons.local_hospital_outlined, 'Nearest hospital', 'أقرب مستشفى'),
          (NearbyKind.clinic, Icons.medical_services_outlined, 'Nearest clinic', 'أقرب عيادة'),
          (NearbyKind.police, Icons.shield_outlined, 'Nearest police / security centre', 'أقرب مركز شرطة / أمن'),
        ]) ...[
          SectionCard(children: [
            Row(children: [
              Icon(icon, color: c.textBrand),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr(en, ar), style: JsType.of(context, JsText.labelL))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _open(EmergencyLinks.nearby(kind, fix)),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: Text(context.tr('Show on map', 'عرض على الخريطة')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _open(EmergencyLinks.directions(kind, fix)),
                  icon: const Icon(Icons.directions, size: 18),
                  label: Text(context.tr('Directions', 'الاتجاهات')),
                ),
              ),
            ]),
          ]),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }

  Widget _locationCard(BuildContext context) {
    final c = context.js;
    return switch (state) {
      _LocState.idle || _LocState.locating => SectionCard(children: [
          Row(children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Text(context.tr('Finding your location…', 'جارٍ تحديد موقعك…')),
          ]),
        ]),
      _LocState.ready => SectionCard(children: [
          Text('${fix!.latitude.toStringAsFixed(5)}, ${fix!.longitude.toStringAsFixed(5)}', style: JsType.of(context, JsText.labelL)),
          Text(context.tr('Accurate to ${fix!.accuracyMeters.round()} m', 'بدقة ${fix!.accuracyMeters.round()} م'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
              onPressed: () => _open(EmergencyLinks.myLocation(fix!)),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(context.tr('Open map', 'فتح الخريطة')),
            ),
            TextButton(onPressed: () => _locate(request: true), child: Text(context.tr('Refresh', 'تحديث'))),
          ]),
          Text(context.tr('Tell the operator this position if you cannot describe where you are.',
              'أخبر موظف الطوارئ بهذا الموقع إن لم تستطع وصف مكانك.'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
        ]),
      _LocState.denied => SectionCard(children: [
          Text(context.tr('Location permission is off. Allow it to find help near you — calling works without it.',
              'إذن الموقع متوقف. اسمح به لإيجاد المساعدة القريبة — الاتصال يعمل من دونه.')),
          const SizedBox(height: 8),
          FilledButton(onPressed: () => _locate(request: true), child: Text(context.tr('Allow location', 'السماح بالموقع'))),
        ]),
      _LocState.deniedForever => SectionCard(children: [
          Text(kIsWeb
              // Browsers have no app-settings page to open: say where to look.
              ? context.tr('Location is blocked for this site. Allow it from the lock icon in the address bar, then try again. Calling works without it.',
                  'الموقع محظور لهذا الموقع. اسمح به من رمز القفل في شريط العنوان ثم حاول مجددًا. الاتصال يعمل من دونه.')
              : context.tr('Location is blocked for JordanSide. Turn it on in Settings.', 'الموقع محظور لتطبيق JordanSide. فعّله من الإعدادات.')),
          const SizedBox(height: 8),
          kIsWeb
              ? OutlinedButton(onPressed: () => _locate(request: true), child: Text(context.tr('Try again', 'حاول مجددًا')))
              : OutlinedButton(onPressed: loc.openAppSettings, child: Text(context.tr('Open settings', 'فتح الإعدادات'))),
        ]),
      _LocState.serviceOff => SectionCard(children: [
          Text(context.tr('Location services are turned off on this device.', 'خدمات الموقع متوقفة على هذا الجهاز.')),
          const SizedBox(height: 8),
          if (!kIsWeb) OutlinedButton(onPressed: loc.openLocationSettings, child: Text(context.tr('Turn on location', 'تشغيل الموقع'))),
        ]),
      _LocState.failed => SectionCard(children: [
          Text(context.tr('Your location is not available right now. Nearby search still works using Maps.',
              'موقعك غير متاح الآن. البحث عن الأماكن القريبة يعمل عبر الخرائط.')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => _locate(request: true), child: Text(context.tr('Try again', 'حاول مجددًا'))),
        ]),
    };
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.title, required this.detail, required this.onCall});
  final IconData icon;
  final String title, detail;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return SectionCard(children: [
      Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
          child: Icon(icon, color: c.textBrand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: JsType.of(context, JsText.labelL)),
            Text(detail, style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          ]),
        ),
        IconButton.filled(tooltip: title, onPressed: onCall, icon: const Icon(Icons.call)),
      ]),
    ]);
  }
}
