import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../rewards/data/rewards_store.dart';
import '../../rewards/screens/rewards_screens.dart' show CompletedScreen;
import '../data/booking_store.dart';
import '../data/booking_support.dart';
import '../models/booking.dart';
import '../widgets/booking_widgets.dart';
import 'booking_support_screens.dart';

// The trip-day steps of the demo (Figma V2 · page 50, G4 and T6): the guide
// records attendance, then the traveller confirms. Both are needed before a
// trip is completed. The server has no such step yet.

/// "How was your trip?" (T6).
class ConfirmTripScreen extends StatefulWidget {
  const ConfirmTripScreen({super.key, required this.bookingId, required this.store});
  final String bookingId;
  final BookingStore store;

  @override
  State<ConfirmTripScreen> createState() => _ConfirmTripScreenState();
}

class _ConfirmTripScreenState extends State<ConfirmTripScreen> {
  bool _busy = false;

  Future<void> _confirm(Booking b) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final title = context.tr(b.titleEn, b.titleAr);
    await RewardsStore.instance.ensureLoaded();
    final ok = await widget.store.demoConfirmDone(b.id);
    await RewardsStore.instance.sync();
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      return;
    }
    await navigator.pushReplacement(MaterialPageRoute<void>(
      builder: (_) => CompletedScreen(entryId: 'trip:${b.id}', title: title, booking: widget.store.byId(b.id) ?? b),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final b = widget.store.byId(widget.bookingId);
    final support = BookingHelpDesk.support;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('How was your trip?', 'كيف كانت رحلتك؟')),
      body: b == null || !(widget.store.awaitsTraveller(b) || _busy)
          ? Center(child: JsLabel(context.tr('Nothing to confirm here.', 'ما في إشي بحاجة لتأكيد.')))
          : JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                JsCard(
                  child: Row(children: [
                    JsPhoto(JsImages.forPlace('${b.destinationEn} ${b.titleEn}'), width: 64, height: 64, radius: JsRadius.lg),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(context.tr(b.titleEn, b.titleAr), role: JsText.title),
                        JsLabel(tripDate(context, b.start), role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                JsNotice(
                  tone: JsTone.brand,
                  icon: Icons.how_to_reg_outlined,
                  title: context.tr('Your guide marked you as present', 'المرشد سجّل إنك كنت حاضر'),
                  text: context.tr('Confirm it so your trip record stays correct.', 'أكدها عشان يضل سجل رحلاتك صحيح.'),
                ),
                const SizedBox(height: 20),
                FilledButton(onPressed: _busy ? null : () => _confirm(b), child: Text(context.tr('Yes, it happened', 'نعم، صار'))),
                if (support != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ComplaintScreen(booking: b, support: support))),
                    child: Text(context.tr('Report a problem', 'بلّغ عن مشكلة')),
                  ),
                ],
              ]),
            ),
    );
  }
}

/// Shown to the traveller while a trip waits for their confirmation, or when
/// the guide recorded that they did not come. Empty for every other booking.
class TripDayNotice extends StatelessWidget {
  const TripDayNotice({super.key, required this.booking, required this.store});
  final Booking booking;
  final BookingStore store;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    if (store.awaitsTraveller(b)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: JsNotice(
          tone: JsTone.warning,
          icon: Icons.how_to_reg_outlined,
          title: context.tr('How was your trip?', 'كيف كانت رحلتك؟'),
          text: context.tr('${b.titleEn}: your guide marked you as present.', '${b.titleAr}: المرشد سجّل حضورك.'),
          action: context.tr('Confirm the trip', 'أكّد الرحلة'),
          onAction: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => ConfirmTripScreen(bookingId: b.id, store: store))),
        ),
      );
    }
    if (b.source == BookingSource.demo && b.guideMark == GuideMark.noShow) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: JsNotice(
          tone: JsTone.neutral,
          icon: Icons.person_off_outlined,
          title: context.tr('Your guide marked that you did not come', 'المرشد سجّل إنك ما أجيت'),
          text: context.tr('Not correct? Report a problem below.', 'مش صحيح؟ بلّغ عن مشكلة من تحت.'),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Attendance of started trips, for the guide (G4). Demo only.
class AttendanceList extends StatelessWidget {
  const AttendanceList({super.key, required this.store});
  final BookingStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = [
          for (final b in store.demoBookings)
            if (store.canMark(b) || (b.guideMark != null && b.status == BookingStatus.confirmed)) b,
        ];
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JsSectionHeader(title: context.tr('Attendance', 'الحضور')),
          const SizedBox(height: 8),
          for (final b in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: JsCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  JsLabel(context.tr(b.titleEn, b.titleAr), role: JsText.title),
                  JsLabel(
                    '${tripDate(context, b.start)} · ${context.tr('Demo tourist', 'سائح تجريبي')} · ${context.tr('People: ${b.participants}', 'عدد الأشخاص: ${b.participants}')}',
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                  const SizedBox(height: 10),
                  if (b.guideMark == null)
                    Row(children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => store.demoMark(b.id, GuideMark.noShow),
                          child: Text(context.tr('Did not come', 'ما أجا')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => store.demoMark(b.id, GuideMark.present),
                          child: Text(context.tr('Present', 'حاضر')),
                        ),
                      ),
                    ])
                  else
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: JsBadge(
                        b.guideMark == GuideMark.present
                            ? context.tr('Present · waiting for the tourist to confirm', 'حاضر · بانتظار تأكيد السائح')
                            : context.tr('Did not come', 'ما أجا'),
                        tone: b.guideMark == GuideMark.present ? JsTone.success : JsTone.neutral,
                      ),
                    ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
        ]);
      },
    );
  }
}
