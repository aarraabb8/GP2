import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/booking_widgets.dart' show jod;
import '../../food/screens/restaurants_screen.dart' show openExternal;
import '../models/experience_request.dart';

// Shared by the traveller's and the local person's screens.

void experiencePush(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

String peopleText(BuildContext context, int n) => context.tr(n == 1 ? '1 person' : '$n people', arCount(n, one: 'شخص واحد', two: 'شخصين', few: 'أشخاص', many: 'شخص'));

String hoursText(BuildContext context, int n) => context.tr(n == 1 ? '1 hour' : '$n hours', arCount(n, one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة'));

/// "Ajloun · Fri 15 Jan".
String requestTitle(BuildContext context, ExperienceRequest r) => '${context.tr(r.town.nameEn, r.town.nameAr)} · ${jsDate(context, r.day)}';

/// The full name of whoever offers.
String offerName(BuildContext context, ExperienceOffer o) => bidi(context.tr(o.nameEn, o.nameAr));

/// The first name of a guide; a kitchen or a group keeps its name.
String offerShortName(BuildContext context, ExperienceOffer o) {
  final n = context.tr(o.nameEn, o.nameAr);
  return bidi(o.role == LocalRole.guide && o.id != 'sample-offer-guide' ? n.split(' ').first : n);
}

/// Null when it is not a price from 1 to 5000 dinars. Same rule as the server.
Jod? readPrice(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  return v == null || v < 1 || v > 5000 ? null : Jod.fils((v * 1000).round());
}

/// The number as WhatsApp wants it: digits with the country code. A number
/// that starts with 0 is from Jordan.
String whatsappNumber(String phone) {
  final d = phone.replaceAll(RegExp('[^0-9+]'), '');
  if (d.startsWith('+')) return d.substring(1);
  if (d.startsWith('00')) return d.substring(2);
  return d.startsWith('0') ? '962${d.substring(1)}' : d;
}

InputDecoration experienceField(String label, {String? helper, String? error}) =>
    InputDecoration(labelText: label, helperText: helper, helperMaxLines: 3, errorText: error, errorMaxLines: 2);

/// Two buttons to reach the other person.
class ReachButtons extends StatelessWidget {
  const ReachButtons({super.key, required this.phone});
  final String phone;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openExternal(context, 'tel:${phone.replaceAll(' ', '')}'),
            icon: const Icon(Icons.call_outlined),
            label: Text(context.tr('Call', 'اتصل')),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openExternal(context, 'https://wa.me/${whatsappNumber(phone)}'),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('WhatsApp'),
          ),
        ),
      ]);
}

/// The request itself: town, day, text, people and budget.
class RequestCard extends StatelessWidget {
  const RequestCard({super.key, required this.request, this.badge, this.onTap, this.footer, this.maxLines});
  final ExperienceRequest request;
  final Widget? badge;
  final String? footer;
  final VoidCallback? onTap;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final r = request;
    return JsCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel(requestTitle(context, r), role: JsText.title),
        if (badge != null) ...[const SizedBox(height: 6), badge!],
        const SizedBox(height: 8),
        JsLabel(bidi(context.tr(r.bodyEn, r.bodyAr)), maxLines: maxLines, color: c.textSecondary),
        const SizedBox(height: 8),
        JsLabel(
          '${peopleText(context, r.people)} · ${context.tr('${jod(context, r.budget)} for everyone', '${jod(context, r.budget)} للكل')}',
          role: JsText.bodyS,
          color: c.textTertiary,
        ),
        if (footer != null) ...[const SizedBox(height: 4), JsLabel(footer!, role: JsText.labelM, color: c.textBrand)],
      ]),
    );
  }
}

/// Asks before a step that cannot be taken back.
Future<bool> askSure(BuildContext context, {required String title, required String text, required String yes}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Back', 'رجوع'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;
