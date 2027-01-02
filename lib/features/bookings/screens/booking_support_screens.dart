import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../data/booking_support.dart';
import '../models/booking.dart';
import '../models/price_quote.dart';
import '../widgets/booking_widgets.dart';
import 'booking_messages_screens.dart';

String _partLabel(BuildContext context, TripPart p) => switch (p) {
      TripPart.guide => context.tr('Guide', 'المرشد'),
      TripPart.destination => context.tr('Destination', 'الوجهة'),
      TripPart.transport => context.tr('Transport', 'المواصلات'),
      TripPart.food => context.tr('Food', 'الطعام'),
    };

bool _has(Booking b, ServiceKind kind) => b.services.any((s) => s.kind == kind);

/// Rate and report buttons of a server booking. Shows nothing when neither
/// applies. The server enforces the same rules again.
class BookingAftercare extends StatefulWidget {
  const BookingAftercare({super.key, required this.booking, required this.support, required this.now});
  final Booking booking;
  final BookingSupport support;
  final DateTime now;

  @override
  State<BookingAftercare> createState() => _BookingAftercareState();
}

class _BookingAftercareState extends State<BookingAftercare> {
  bool? _reviewed;

  bool get _completed => widget.booking.status == BookingStatus.completed;
  bool get _canReport =>
      (_completed || widget.booking.status == BookingStatus.confirmed) &&
      widget.booking.cancellation == null &&
      !widget.booking.start.isAfter(widget.now);

  @override
  void initState() {
    super.initState();
    if (_completed) _check();
  }

  Future<void> _check() async {
    try {
      final r = await widget.support.isReviewed(widget.booking.id);
      if (mounted) setState(() => _reviewed = r);
    } on Object {
      // Unknown: offer the form; the server refuses a second review.
      if (mounted) setState(() => _reviewed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canReport) return const SizedBox.shrink();
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => w)).then((sent) {
          if (sent == true && w is ReviewTripScreen && mounted) setState(() => _reviewed = true);
        });
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_completed && _reviewed == true)
        JsNotice(tone: JsTone.success, icon: Icons.check, title: context.tr('You reviewed this trip', 'قيّمت هذه الرحلة')),
      if (_completed && _reviewed == false)
        FilledButton.icon(
          onPressed: () => open(ReviewTripScreen(booking: widget.booking, support: widget.support)),
          icon: const Icon(Icons.star_outline),
          label: Text(context.tr('Rate this trip', 'قيّم هذه الرحلة')),
        ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () => open(ComplaintScreen(booking: widget.booking, support: widget.support)),
        icon: const Icon(Icons.report_outlined),
        label: Text(context.tr('Report a problem', 'أبلغ عن مشكلة')),
      ),
    ]);
  }
}

/// Stars and comments for each part of a completed trip.
class ReviewTripScreen extends StatefulWidget {
  const ReviewTripScreen({super.key, required this.booking, required this.support});
  final Booking booking;
  final BookingSupport support;

  @override
  State<ReviewTripScreen> createState() => _ReviewTripScreenState();
}

class _ReviewTripScreenState extends State<ReviewTripScreen> {
  final _stars = <TripPart, int>{};
  late final _comments = {for (final p in _parts) p: TextEditingController()};
  bool _busy = false;

  late final List<TripPart> _parts = [
    TripPart.guide,
    TripPart.destination,
    if (_has(widget.booking, ServiceKind.transport)) TripPart.transport,
    if (_has(widget.booking, ServiceKind.food)) TripPart.food,
  ];

  @override
  void dispose() {
    for (final t in _comments.values) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.support.submitReview(widget.booking.id, {
        for (final MapEntry(key: part, value: stars) in _stars.entries)
          part: (stars: stars, comment: switch (_comments[part]!.text.trim()) { '' => null, final t => t }),
      });
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(context.tr('Thank you. Your review was sent.', 'شكرًا لك. أُرسل تقييمك.'))));
      Navigator.pop(context, true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final b = widget.booking;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Rate this trip', 'قيّم هذه الرحلة')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: _busy || _stars.isEmpty ? null : _send,
          child: Text(_busy ? context.tr('Sending…', 'جارٍ الإرسال…') : context.tr('Send review', 'أرسل التقييم')),
        ),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          JsLabel(context.tr(b.titleEn, b.titleAr), role: JsText.h2),
          const SizedBox(height: 4),
          JsLabel(
            context.tr('Rate the parts you want to. You can review a trip once.', 'قيّم ما تريد من الأجزاء. يمكنك تقييم الرحلة مرة واحدة.'),
            role: JsText.bodyM,
            color: c.textSecondary,
          ),
          for (final p in _parts) ...[
            const SizedBox(height: 20),
            JsLabel(_partLabel(context, p), role: JsText.title),
            Row(children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: context.tr('$i of 5 stars', '$i من 5 نجوم'),
                  onPressed: () => setState(() => _stars[p] = i),
                  icon: Icon((_stars[p] ?? 0) >= i ? Icons.star : Icons.star_border, color: c.accent),
                ),
            ]),
            if (_stars[p] != null)
              TextField(
                controller: _comments[p],
                maxLength: 1000,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(labelText: context.tr('Comment (optional)', 'تعليق (اختياري)')),
              ),
          ],
        ]),
      ),
    );
  }
}

/// A complaint about the guide, transport or food of a trip.
class ComplaintScreen extends StatefulWidget {
  const ComplaintScreen({super.key, required this.booking, required this.support});
  final Booking booking;
  final BookingSupport support;

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  final _text = TextEditingController();
  TripPart _about = TripPart.guide;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.support.fileComplaint(widget.booking.id, _about, _text.text.trim());
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(context.tr('Your complaint was sent to JordanSide. The answer appears in Notifications.',
            'أُرسلت شكواك إلى JordanSide. سيظهر الرد في الإشعارات.')),
      ));
      Navigator.pop(context, true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final b = widget.booking;
    final parts = [
      TripPart.guide,
      if (_has(b, ServiceKind.transport)) TripPart.transport,
      if (_has(b, ServiceKind.food)) TripPart.food,
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Report a problem', 'أبلغ عن مشكلة')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: _busy || _text.text.trim().length < 10 ? null : _send,
          child: Text(_busy ? context.tr('Sending…', 'جارٍ الإرسال…') : context.tr('Send complaint', 'أرسل الشكوى')),
        ),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          JsLabel(context.tr(b.titleEn, b.titleAr), role: JsText.h2),
          const SizedBox(height: 16),
          JsLabel(context.tr('What is it about?', 'عمّ تشتكي؟'), role: JsText.title),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in parts)
              ChoiceChip(label: Text(_partLabel(context, p)), selected: _about == p, onSelected: (_) => setState(() => _about = p)),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            maxLength: 2000,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.tr('What happened?', 'ماذا حدث؟'),
              helperText: context.tr('At least 10 characters.', '10 أحرف على الأقل.'),
            ),
          ),
          const SizedBox(height: 8),
          JsLabel(
            context.tr('JordanSide reads every complaint. In danger, call 911 first.', 'تقرأ JordanSide كل شكوى. في حال الخطر اتصل بالرقم 911 أولًا.'),
            role: JsText.bodyS,
            color: c.textSecondary,
          ),
        ]),
      ),
    );
  }
}

/// Private requests sent to the signed-in guide, open ones first.
class GuideRequestList extends StatefulWidget {
  const GuideRequestList({super.key, required this.support});
  final BookingSupport support;

  @override
  State<GuideRequestList> createState() => _GuideRequestListState();
}

class _GuideRequestListState extends State<GuideRequestList> {
  List<GuideRequest>? _items;
  Object? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await widget.support.guideRequests();
      if (!mounted) return;
      setState(() {
        _items = [...all.where((r) => r.isOpen), ...all.where((r) => !r.isOpen)];
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _answer(GuideRequest r, {required bool accept}) async {
    String? reason;
    if (!accept) {
      reason = await showDialog<String>(context: context, builder: (_) => const _DeclineDialog());
      if (reason == null || !mounted) return;
    }
    setState(() => _busyId = r.id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.support.respond(r.id, accept: accept, reason: reason);
    } on Object catch (e) {
      if (mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
    }
    // Also after a refusal: the request may have expired or been cancelled.
    await _load();
    if (mounted) setState(() => _busyId = null);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null && _error == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        if (_error != null) ...[BackendErrorNotice(error: _error!, onRetry: _load), const SizedBox(height: 12)],
        if (items != null && items.isEmpty)
          StateMessage(
            icon: Icons.inbox_outlined,
            title: context.tr('No requests yet', 'لا طلبات بعد'),
            body: context.tr('Private guide requests sent to you appear here.', 'تظهر هنا طلبات الإرشاد الخاص المرسلة إليك.'),
          ),
        for (final r in items ?? const <GuideRequest>[]) _card(context, r),
      ]),
    );
  }

  Widget _card(BuildContext context, GuideRequest r) {
    final c = context.js;
    final (label, tone) = switch (r.status) {
      BookingStatus.awaitingGuide => (context.tr('Needs your answer', 'بانتظار ردك'), JsTone.warning),
      BookingStatus.confirmed => (context.tr('Accepted', 'مقبول'), JsTone.success),
      BookingStatus.completed => (context.tr('Completed', 'مكتمل'), JsTone.neutral),
      BookingStatus.declined => (context.tr('Declined', 'مرفوض'), JsTone.neutral),
      BookingStatus.cancelled => (context.tr('Cancelled', 'ملغى'), JsTone.neutral),
      BookingStatus.pending => (context.tr('Pending', 'قيد الانتظار'), JsTone.warning),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: JsCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(alignment: AlignmentDirectional.centerStart, child: JsBadge(label, tone: tone)),
          const SizedBox(height: 6),
          JsLabel(context.tr(r.titleEn, r.titleAr), role: JsText.title),
          JsLabel(tripDate(context, r.start), role: JsText.bodyM, color: c.textSecondary),
          JsLabel(context.tr('People: ${r.participants}', 'عدد الأشخاص: ${r.participants}'), role: JsText.bodyM, color: c.textSecondary),
          if (r.services.isNotEmpty)
            JsLabel(
                context.tr('Asked for: ${r.services.map((s) => s.titleEn).join(', ')}',
                    'طلب أيضًا: ${r.services.map((s) => s.titleAr).join('، ')}'),
                role: JsText.bodyM,
                color: c.textSecondary),
          if (r.notes != null) ...[const SizedBox(height: 6), JsLabel(bidi(r.notes!), role: JsText.bodyM)],
          if (r.status == BookingStatus.confirmed) ...[const SizedBox(height: 12), ConversationLinks(key: ValueKey('messages-${r.id}'), bookingId: r.id)],
          if (r.isOpen) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busyId != null ? null : () => _answer(r, accept: false),
                  child: Text(context.tr('Decline', 'رفض')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _busyId != null ? null : () => _answer(r, accept: true),
                  child: Text(context.tr('Accept', 'قبول')),
                ),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog();
  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(context.tr('Decline this request?', 'رفض هذا الطلب؟')),
        content: TextField(
          controller: _reason,
          maxLength: 300,
          maxLines: 3,
          minLines: 1,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: context.tr('Reason for the traveller', 'السبب للمسافر')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Keep', 'تراجع'))),
          FilledButton(
            onPressed: _reason.text.trim().isEmpty ? null : () => Navigator.pop(context, _reason.text.trim()),
            child: Text(context.tr('Decline', 'رفض')),
          ),
        ],
      );
}
