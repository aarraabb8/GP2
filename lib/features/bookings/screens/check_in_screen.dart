import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/attendance_store.dart';
import 'code_scanner_screen.dart';

/// Opens the check-in, on the guide's Today page and on one trip. Empty while
/// no trip is near or the server does not have this yet.
class CheckInEntry extends StatefulWidget {
  const CheckInEntry({super.key, this.tripId});

  /// Only when this trip has guests on the list. Null: any trip.
  final String? tripId;

  @override
  State<CheckInEntry> createState() => _CheckInEntryState();
}

class _CheckInEntryState extends State<CheckInEntry> {
  final _store = AttendanceStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final guests = [for (final g in _store.guests) if (widget.tripId == null || g.tripId == widget.tripId) g];
          if (guests.isEmpty) return const SizedBox.shrink();
          final here = guests.where((g) => g.status == Attendance.present).length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: MenuRow(
              icon: Icons.qr_code_scanner,
              title: context.tr('Check in your guests', 'سجّل حضور ضيوفك'),
              subtitle: context.tr('$here of ${guests.length} bookings checked in', 'تسجّل حضور $here من ${guests.length}'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CheckInScreen(tripId: widget.tripId))),
            ),
          );
        },
      );
}

/// The guide takes the codes of the guests: with the camera, or typed.
class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key, this.tripId});
  final String? tripId;

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final _store = AttendanceStore.instance;
  final _text = TextEditingController();
  CheckIn? _last;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final found = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const CodeScannerScreen()));
    if (found != null && mounted) await _send(found);
  }

  Future<void> _send(String raw) async {
    final code = codeOf(raw);
    if (code == null || _busy) return;
    setState(() {
      _busy = true;
      _last = null;
    });
    CheckIn? answer;
    await tryServer(context, () async => answer = await _store.checkIn(code));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _last = answer;
      if (answer?.result == CheckInResult.ok || answer?.result == CheckInResult.already) _text.clear();
    });
  }

  Future<void> _absent(Guest g, bool absent) async {
    setState(() => _busy = true);
    await tryServer(context, () => _store.markAbsent(g.bookingId, absent));
    if (mounted) setState(() => _busy = false);
  }

  Widget _answer(BuildContext context, CheckIn a) {
    final who = '${bidi(a.name)} · ${_people(context, a.people)}';
    final (tone, icon, title, text) = switch (a.result) {
      CheckInResult.ok => (JsTone.success, Icons.check_circle_outline, context.tr('Checked in', 'تسجّل الحضور'), who),
      CheckInResult.already => (JsTone.success, Icons.check_circle_outline, context.tr('Already checked in', 'حضوره مسجّل من قبل'), who),
      CheckInResult.early => (
          JsTone.warning,
          Icons.schedule,
          context.tr('Too early', 'لسا بكير'),
          context.tr('Check-in for this trip opens ${jsDate(context, a.opens!, time: true)}.', 'تسجيل الحضور لهالرحلة بيفتح ${jsDate(context, a.opens!, time: true)}.')
        ),
      CheckInResult.late => (JsTone.warning, Icons.timer_off_outlined, context.tr('Check-in for this trip is closed', 'تسجيل الحضور لهالرحلة تسكّر'), null),
      CheckInResult.wait => (
          JsTone.danger,
          Icons.lock_clock_outlined,
          context.tr('Too many wrong codes', 'أكواد غلط كثيرة'),
          context.tr('Try again in an hour.', 'جرّب كمان ساعة.')
        ),
      CheckInResult.unknown => (
          JsTone.danger,
          Icons.error_outline,
          context.tr('This code is not for one of your trips', 'هالكود مش لرحلة من رحلاتك'),
          context.tr('Check the letters, or ask the traveller to open the booking again.', 'تأكد من الأحرف، أو اطلب من المسافر يفتح الحجز من جديد.')
        ),
    };
    return Semantics(liveRegion: true, child: JsNotice(tone: tone, icon: icon, title: title, text: text));
  }

  static String _people(BuildContext context, int n) =>
      context.tr(n == 1 ? '1 person' : '$n people', arCount(n, one: 'شخص واحد', two: 'شخصان', few: 'أشخاص', many: 'شخصًا'));

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Check-in', 'تسجيل الحضور')),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final trips = <(String?, DateTime, String), List<Guest>>{};
            for (final g in _store.guests) {
              if (widget.tripId != null && g.tripId != widget.tripId) continue;
              (trips[(g.tripId ?? g.bookingId, g.start, g.titleEn)] ??= []).add(g);
            }
            return RefreshIndicator(
              onRefresh: _store.ensureLoaded,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _scan,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(context.tr('Scan the traveller’s code', 'اعمل scan لكود المسافر')),
                ),
                const SizedBox(height: 16),
                JsLabel(context.tr('Or type the six letters', 'أو اكتب الأحرف الستة'), role: JsText.labelL),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      textDirection: TextDirection.ltr,
                      textCapitalization: TextCapitalization.characters,
                      autocorrect: false,
                      enableSuggestions: false,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9 ]')), LengthLimitingTextInputFormatter(7)],
                      decoration: InputDecoration(labelText: context.tr('Code', 'الكود'), hintText: 'ABC 234', hintTextDirection: TextDirection.ltr),
                      onSubmitted: _send,
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _busy || codeOf(_text.text) == null ? null : () => _send(_text.text),
                    child: Text(context.tr('Check in', 'سجّل')),
                  ),
                ]),
                const SizedBox(height: 12),
                if (_busy) const LinearProgressIndicator(),
                if (_last != null) _answer(context, _last!),
                const SizedBox(height: 12),
                if (_store.live && trips.isEmpty)
                  StateNotice(
                    icon: Icons.groups_outlined,
                    title: context.tr('No trip in the next 24 hours', 'ما في رحلة خلال 24 ساعة'),
                    text: context.tr('Your guests show here one day before the trip.', 'ضيوفك بيظهروا هون قبل الرحلة بيوم.'),
                  )
                else if (!_store.live)
                  ServiceLoadState(store: _store, retry: _store.ensureLoaded),
                for (final MapEntry(key: (_, start, _), value: guests) in trips.entries) ...[
                  JsSectionHeader(title: context.tr(guests.first.titleEn, guests.first.titleAr)),
                  JsLabel(jsDate(context, start, time: true), role: JsText.bodyS, color: c.textSecondary),
                  const SizedBox(height: 8),
                  for (final g in guests) Padding(padding: const EdgeInsets.only(bottom: 8), child: _guest(context, g)),
                  const SizedBox(height: 12),
                ],
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _guest(BuildContext context, Guest g) {
    final c = context.js;
    final started = !g.start.isAfter(DateTime.now());
    return JsCard(
      child: Row(children: [
        JsAvatar(g.name),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(bidi(g.name), role: JsText.labelL),
            JsLabel(_people(context, g.people), role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 4),
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (g.status == Attendance.present)
                JsBadge(context.tr('Present', 'حاضر'), tone: JsTone.success, icon: Icons.check)
              else if (g.status == Attendance.absent) ...[
                JsBadge(context.tr('Did not come', 'ما أجى'), tone: JsTone.warning),
                TextButton(onPressed: _busy ? null : () => _absent(g, false), child: Text(context.tr('Undo', 'تراجع'))),
              ] else ...[
                JsBadge(context.tr('Not checked in yet', 'لسا ما تسجّل')),
                if (started) TextButton(onPressed: _busy ? null : () => _absent(g, true), child: Text(context.tr('Did not come', 'ما أجى'))),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }
}
