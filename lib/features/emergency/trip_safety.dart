import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';
import '../missions/services/geo.dart';
import '../missions/services/location_service.dart';
import 'emergency_screen.dart';

/// What the family gets to know about a trip. Never a phone number or the
/// home of a provider.
class TripToShare {
  const TripToShare({required this.title, required this.when, required this.withWhom, this.place = ''});
  final String title, when, withWhom, place;

  /// The message, in the language of the app.
  String message(BuildContext context, LocationFix? fix) => [
        context.tr('My trip with JordanSide', 'رحلتي مع JordanSide'),
        title,
        context.tr('When: $when', 'الموعد: $when'),
        if (withWhom.isNotEmpty) context.tr('With: $withWhom', 'مع: $withWhom'),
        if (place.isNotEmpty) context.tr('Meeting point: $place', 'نقطة اللقاء: $place'),
        if (fix != null) context.tr('I am here now: ${EmergencyLinks.myLocation(fix)}', 'أنا هون هلأ: ${EmergencyLinks.myLocation(fix)}'),
        context.tr('Emergency in Jordan: ${EmergencyNumbers.unified}', 'الطوارئ بالأردن: ${EmergencyNumbers.unified}'),
      ].join('\n');
}

/// Links that open another app with the message written. The person picks who
/// gets it and presses send there.
abstract final class ShareLinks {
  static Uri whatsapp(String text) => Uri.https('wa.me', '/', {'text': text});
  static Uri sms(String text) => Uri.parse('sms:?body=${Uri.encodeComponent(text)}');
}

/// The safety button of a trip.
class TripSafetyButton extends StatelessWidget {
  const TripSafetyButton({super.key, required this.trip, this.location});
  final TripToShare trip;
  final LocationService? location;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          constraints: const BoxConstraints(maxWidth: 560),
          builder: (_) => _SafetySheet(trip: trip, location: location ?? GeolocatorLocationService.instance),
        ),
        icon: const Icon(Icons.shield_outlined),
        label: Text(context.tr('Safety: call or tell your family', 'الأمان: اتصل أو خبّر أهلك')),
      );
}

class _SafetySheet extends StatefulWidget {
  const _SafetySheet({required this.trip, required this.location});
  final TripToShare trip;
  final LocationService location;

  @override
  State<_SafetySheet> createState() => _SafetySheetState();
}

class _SafetySheetState extends State<_SafetySheet> {
  LocationFix? _fix;
  bool _locating = false, _noLocation = false;
  String? _note;

  Future<void> _open(Uri uri) async {
    final failed = uri.scheme == 'tel'
        ? context.tr('The phone app did not open. Call ${uri.path} yourself.', 'ما فتح تطبيق الاتصال. اتصل على ${uri.path} بنفسك.')
        : context.tr('It did not open. Copy the message instead.', 'ما فتح. انسخ الرسالة بدالها.');
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      ok = false;
    }
    if (!ok && mounted) setState(() => _note = failed);
  }

  /// Reads the position once, only when the traveller turns it on.
  Future<void> _withLocation(bool on) async {
    if (!on) return setState(() => _fix = null);
    setState(() {
      _locating = true;
      _noLocation = false;
    });
    LocationFix? fix;
    try {
      var a = await widget.location.availability();
      if (a == LocationAvailability.denied) a = await widget.location.requestPermission();
      if (a == LocationAvailability.ready) fix = await widget.location.currentFix();
    } on Object {
      fix = null;
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _fix = fix;
      _noLocation = fix == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final message = widget.trip.message(context, _fix);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JsLabel(context.tr('In danger?', 'في خطر؟'), role: JsText.h2),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: c.danger, foregroundColor: c.canvas, minimumSize: const Size.fromHeight(56)),
            onPressed: () => _open(EmergencyLinks.call(EmergencyNumbers.unified)),
            icon: const Icon(Icons.call),
            label: Text(context.tr('Call 911: police, ambulance, fire', 'اتصل بـ 911: شرطة، إسعاف، دفاع مدني'), textAlign: TextAlign.center),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _open(EmergencyLinks.call(EmergencyNumbers.touristPolice)),
            icon: const Icon(Icons.local_police_outlined),
            label: Text(context.tr('Tourist Police: ${EmergencyNumbers.touristPolice}', 'الشرطة السياحية: ${EmergencyNumbers.touristPolice}')),
          ),
          TextButton(
            onPressed: () {
              final nav = Navigator.of(context)..pop();
              nav.push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen()));
            },
            child: Text(context.tr('Nearest hospital or police station', 'أقرب مستشفى أو مركز شرطة')),
          ),
          const SizedBox(height: 14),
          JsLabel(context.tr('Tell your family about this trip', 'خبّر أهلك عن هالرحلة'), role: JsText.h2),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('Add where I am now', 'ضيف وين أنا هلأ')),
            subtitle: _locating
                ? Text(context.tr('Finding your location…', 'عم نحدد موقعك…'))
                : _noLocation
                    ? Text(context.tr('Your location is not available. You can send the message without it.', 'موقعك مش متاح. بتقدر تبعث الرسالة بدونه.'))
                    : null,
            value: _fix != null || _locating,
            onChanged: _locating ? null : _withLocation,
          ),
          JsCard(color: c.surfaceAlt, child: Text(message, style: JsType.of(context, JsText.bodyM))),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _locating ? null : () => _open(ShareLinks.whatsapp(message)),
            icon: const Icon(Icons.chat_outlined),
            label: Text(context.tr('Send by WhatsApp', 'ابعثها على WhatsApp')),
          ),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            TextButton.icon(
              onPressed: _locating ? null : () => _open(ShareLinks.sms(message)),
              icon: const Icon(Icons.sms_outlined, size: 18),
              label: Text(context.tr('Text message', 'رسالة SMS')),
            ),
            TextButton.icon(
              onPressed: _locating
                  ? null
                  : () async {
                      final done = context.tr('Message copied.', 'انتسخت الرسالة.');
                      await Clipboard.setData(ClipboardData(text: message));
                      if (mounted) setState(() => _note = done);
                    },
              icon: const Icon(Icons.copy, size: 18),
              label: Text(context.tr('Copy', 'انسخ')),
            ),
          ]),
          if (_note != null) Semantics(liveRegion: true, child: JsLabel(_note!, align: TextAlign.center)),
          const SizedBox(height: 6),
          JsLabel(
            context.tr('You choose who gets it. JordanSide does not send or keep your location.', 'أنت بتختار مين بيستلمها. JordanSide ما بتبعث موقعك ولا بتحفظه.'),
            role: JsText.bodyS,
            color: c.textSecondary,
            align: TextAlign.center,
          ),
        ]),
      ),
    );
  }
}
