import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/backend.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../guides_providers/screens/transport_screen.dart';
import '../data/transport_estimator.dart';

class TransportEstimatorScreen extends StatefulWidget {
  const TransportEstimatorScreen({super.key});

  @override
  State<TransportEstimatorScreen> createState() => _TransportEstimatorScreenState();
}

class _TransportEstimatorScreenState extends State<TransportEstimatorScreen> {
  JordanTown from = JordanTown.amman;
  JordanTown to = JordanTown.wadiMusa;
  bool night = false;

  String _town(JordanTown t) => context.tr(t.nameEn, t.nameAr);

  String _mode(TransportMode m) => switch (m) {
        TransportMode.taxiMeter => context.tr('Licensed taxi (meter)', 'تاكسي مرخّص (عداد)'),
        TransportMode.rideHailing => context.tr('Ride-hailing app', 'تطبيق توصيل'),
        TransportMode.jettBus => context.tr('JETT tourist bus', 'حافلة جت السياحية'),
        TransportMode.privateDriver => context.tr('Private driver', 'سائق خاص'),
        TransportMode.rentalCar => context.tr('Rental car', 'سيارة مستأجرة'),
      };

  IconData _icon(TransportMode m) => switch (m) {
        TransportMode.taxiMeter => Icons.local_taxi_outlined,
        TransportMode.rideHailing => Icons.phone_android_outlined,
        TransportMode.jettBus => Icons.directions_bus_outlined,
        TransportMode.privateDriver => Icons.airport_shuttle_outlined,
        TransportMode.rentalCar => Icons.car_rental_outlined,
      };

  String _basis(EstimateBasis b) => switch (b) {
        EstimateBasis.tariffCalculation => context.tr('Estimate from official tariff', 'تقدير من التعرفة الرسمية'),
        EstimateBasis.publishedFare => context.tr('Published fare (reported)', 'سعر منشور (كما ورد)'),
        EstimateBasis.sourceRange => context.tr('Range from a travel source', 'نطاق من مصدر سفر'),
        EstimateBasis.notVerified => context.tr('Not verified', 'غير متحقق منه'),
      };

  String _price(TransportEstimate e) {
    if (!e.hasPrice) return '—';
    String f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    final range = e.minJod == e.maxJod ? f(e.minJod!) : '${f(e.minJod!)}–${f(e.maxJod!)}';
    return context.tr('≈ $range JOD', '≈ $range د.أ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final results = TransportEstimator.estimate(from, to, night: night);
    final km = TransportEstimator.roadKm(from, to).round();
    Widget townPicker(String label, JordanTown value, ValueChanged<JordanTown> onChanged) => Expanded(
          child: DropdownButtonFormField<JordanTown>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: label),
            items: [for (final t in JordanTown.values) DropdownMenuItem(value: t, child: Text(_town(t), overflow: TextOverflow.ellipsis))],
            onChanged: (t) => t == null ? null : onChanged(t),
          ),
        );
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Getting around', 'التنقّل')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.warningBg, borderRadius: BorderRadius.circular(JsRadius.lg)),
            child: JsLabel(
              context.tr(
                'Estimates only — not quotes or bookings. Taxi prices use the official tariff and an estimated road distance; fares are as reported by the sources below (checked ${TransportEstimator.checkedOn}). Always confirm the price before you ride.',
                'تقديرات فقط — ليست عروض أسعار ولا حجوزات. أسعار التاكسي محسوبة من التعرفة الرسمية ومسافة طريق تقديرية؛ والأسعار الأخرى كما وردت في المصادر أدناه (تحقّق في ${TransportEstimator.checkedOn}). تأكد دائمًا من السعر قبل الركوب.',
              ),
              role: JsText.bodyS,
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            townPicker(context.tr('From', 'من'), from, (t) => setState(() => from = t)),
            IconButton(
              tooltip: context.tr('Swap', 'تبديل'),
              onPressed: () => setState(() {
                final t = from;
                from = to;
                to = t;
              }),
              icon: const Icon(Icons.swap_horiz),
            ),
            townPicker(context.tr('To', 'إلى'), to, (t) => setState(() => to = t)),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('Night tariff', 'تعرفة ليلية')),
            value: night,
            onChanged: (v) => setState(() => night = v),
          ),
          if (from == to)
            JsLabel(context.tr('Pick two different towns.', 'اختر مدينتين مختلفتين.'), color: c.textSecondary)
          else ...[
            JsLabel(context.tr('About $km km by road (estimated)', 'حوالي $km كم بالطريق (تقديري)'), role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 8),
            for (final e in results)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(_icon(e.mode), color: c.textBrand),
                      const SizedBox(width: 10),
                      Expanded(child: JsLabel(_mode(e.mode), role: JsText.labelL)),
                      JsLabel(_price(e), role: JsText.labelL, color: e.hasPrice ? c.textAccent : c.textTertiary),
                    ]),
                    const SizedBox(height: 4),
                    JsLabel(_basis(e.basis), role: JsText.caps, color: c.textTertiary),
                    const SizedBox(height: 4),
                    JsLabel(context.tr(e.noteEn, e.noteAr), role: JsText.bodyS, color: c.textSecondary),
                    for (final s in e.sources)
                      TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                        onPressed: () => launchUrl(Uri.parse(s.url), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.link, size: 16),
                        label: Text(s.title, overflow: TextOverflow.ellipsis),
                      ),
                  ]),
                ),
              ),
          ],
          if (Backend.showsSamples) const Divider(height: 28),
          if (Backend.showsSamples) ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.storefront_outlined, color: c.textBrand),
            title: Text(context.tr('Local drivers & 4x4s (demo listings)', 'سائقون محليون وسيارات دفع رباعي (قوائم تجريبية)')),
            subtitle: Text(context.tr('Sample providers — not real businesses yet.', 'مزوّدون نموذجيون — ليسوا أعمالًا حقيقية بعد.')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TransportScreen())),
          ),
        ],
      ),
    );
  }
}
