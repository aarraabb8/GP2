import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../data/booking_messages.dart';
import '../widgets/booking_widgets.dart';

/// Rows that open the conversations of one booking or one trip. Shows
/// nothing until the server says a conversation is possible.
class ConversationLinks extends StatefulWidget {
  const ConversationLinks({super.key, this.bookingId, this.tripId});
  final String? bookingId, tripId;

  @override
  State<ConversationLinks> createState() => _ConversationLinksState();
}

class _ConversationLinksState extends State<ConversationLinks> {
  List<Conversation> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final source = BookingMessages.source;
    if (source == null) return;
    try {
      final all = await source.conversations();
      if (!mounted) return;
      setState(() => _items = [
            for (final c in all)
              if ((widget.bookingId != null && c.bookingId == widget.bookingId) || (widget.tripId != null && c.tripId == widget.tripId)) c,
          ]);
    } on Object {
      // Not available: the rest of the page works without it.
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final c in _items) Padding(padding: const EdgeInsets.only(bottom: 10), child: _ConversationTile(conversation: c, onBack: _load)),
      ]);
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onBack, this.showTrip = false});
  final Conversation conversation;
  final VoidCallback onBack;
  final bool showTrip;

  @override
  Widget build(BuildContext context) {
    final c = context.js, v = conversation;
    return JsCard(
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ConversationScreen(conversation: v)));
        onBack();
      },
      child: Row(children: [
        Icon(Icons.chat_bubble_outline, size: 22, color: c.textBrand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(context.tr('Messages with ${v.otherName}', 'الرسائل مع ${bidi(v.otherName)}'), role: JsText.labelL),
            if (showTrip) JsLabel('${context.tr(v.titleEn, v.titleAr)} · ${jsShortDate(context, v.start)}', role: JsText.bodyS, color: c.textSecondary),
            JsLabel(v.lastBody == null ? context.tr('No messages yet', 'لا رسائل بعد') : bidi(v.lastBody!),
                role: JsText.bodyM, color: c.textSecondary, maxLines: 1),
          ]),
        ),
        if (v.unread > 0) JsBadge(context.tr('${v.unread} new', '${v.unread} جديد'), tone: JsTone.brand),
        Icon(Icons.chevron_right, size: 20, color: c.textTertiary),
      ]),
    );
  }
}

/// Every conversation of the signed-in user, traveller or guide.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  List<Conversation>? _items;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await BookingMessages.source?.conversations() ?? const <Conversation>[];
      if (mounted) setState(() { _items = items; _error = null; });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      backgroundColor: context.js.canvas,
      appBar: JsTopBar(title: context.tr('Messages', 'الرسائل')),
      body: items == null && _error == null
          ? const Center(child: CircularProgressIndicator())
          : JsReadableWidth(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  if (_error != null) ...[BackendErrorNotice(error: _error!, onRetry: _load), const SizedBox(height: 12)],
                  if (items != null && items.isEmpty)
                    StateMessage(
                      icon: Icons.chat_bubble_outline,
                      title: context.tr('No messages yet', 'لا رسائل بعد'),
                      body: context.tr('You can write to the other side once a booking is confirmed.', 'بتقدر تراسل الطرف الثاني بعد ما يتأكد الحجز.'),
                    ),
                  for (final v in items ?? const <Conversation>[])
                    Padding(padding: const EdgeInsets.only(bottom: 10), child: _ConversationTile(conversation: v, onBack: _load, showTrip: true)),
                ]),
              ),
            ),
    );
  }
}

/// One conversation. Checks for new messages while it is open.
class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.conversation});
  final Conversation conversation;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  static const _every = Duration(seconds: 10);
  final _text = TextEditingController();
  List<BookingMessage>? _items;
  Object? _error;
  bool _sending = false, _loading = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(_every, (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final items = await BookingMessages.source!.open(widget.conversation.bookingId);
      if (mounted) setState(() { _items = items; _error = null; });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _loading = false;
    }
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await BookingMessages.source!.send(widget.conversation.bookingId, body);
      _text.clear();
      await _load();
    } on Object catch (e) {
      // The text stays in the box, so nothing is lost.
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(backendMessage(context, e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js, v = widget.conversation, items = _items;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: v.otherName),
      body: JsReadableWidth(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: JsLabel('${context.tr(v.titleEn, v.titleAr)} · ${tripDate(context, v.start)}', role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
          ),
          Expanded(
            child: items == null && _error == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(reverse: true, padding: const EdgeInsets.all(20), children: [
                    if (_error != null) BackendErrorNotice(error: _error!, onRetry: _load),
                    for (final m in (items ?? const <BookingMessage>[]).reversed) _Bubble(message: m),
                    if (items != null && items.isEmpty)
                      StateMessage(icon: Icons.chat_bubble_outline, title: context.tr('No messages yet', 'لا رسائل بعد')),
                    JsLabel(
                      context.tr('Do not send card numbers or passwords here. If you report a problem with this booking, JordanSide can read this conversation.',
                          'لا ترسل أرقام بطاقات أو كلمات سر هون. إذا أبلغت عن مشكلة بهالحجز، فريق JordanSide بيقدر يقرأ المحادثة.'),
                      role: JsText.bodyS,
                      color: c.textTertiary,
                      align: TextAlign.center,
                    ),
                  ]),
          ),
          if (v.canSend)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: BookingMessages.maxLength,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: context.tr('Write a message', 'اكتب رسالة'), counterText: ''),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Send', 'أرسل'),
                    onPressed: _sending || _text.text.trim().isEmpty ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ]),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(20),
              child: JsNotice(title: context.tr('Messages are closed for this booking.', 'الرسائل مغلقة لهالحجز.')),
            ),
        ]),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final BookingMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.js, m = message;
    return Align(
      alignment: m.mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: m.mine ? c.oliveTint : c.surface,
          borderRadius: BorderRadius.circular(JsRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // The direction follows what was written, not the app language.
          JsLabel(bidi(m.body), role: JsText.bodyM),
          JsLabel(
            m.mine && m.isRead ? '${jsDate(context, m.at, time: true)} · ${context.tr('Read', 'مقروءة')}' : jsDate(context, m.at, time: true),
            role: JsText.bodyS,
            color: c.textTertiary,
          ),
        ]),
      ),
    );
  }
}
