import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/features/bookings/data/booking_messages.dart';
import 'package:jordan_side/features/bookings/screens/booking_messages_screens.dart';
import 'package:jordan_side/features/notifications/data/notification_store.dart';
import 'package:jordan_side/features/notifications/screens/notification_list.dart';

class _Fake implements BookingMessages {
  _Fake({this.canSend = true});
  final bool canSend;
  Object? sendError, listError;
  final messages = <BookingMessage>[BookingMessage(id: '1', body: 'مرحبا', at: DateTime(2027, 1, 1, 9), mine: false)];

  @override
  Future<List<Conversation>> conversations() async {
    if (listError != null) throw listError!;
    return [
      Conversation(
          bookingId: 'b1', tripId: 't1', titleEn: 'Petra day', titleAr: 'يوم في البترا', start: DateTime(2027, 1, 5), otherName: 'Sami', canSend: canSend, lastBody: 'مرحبا', unread: 1),
    ];
  }

  @override
  Future<List<BookingMessage>> open(String bookingId) async => [...messages];

  @override
  Future<void> send(String bookingId, String body) async {
    if (sendError != null) throw sendError!;
    messages.add(BookingMessage(id: '${messages.length + 1}', body: body, at: DateTime(2027, 1, 1, 10), mine: true));
  }
}

class _Inbox implements NotificationSource {
  @override
  Future<List<AppNotification>> load() async =>
      [AppNotification(id: 'n', type: 'booking_message', title: 'New message', body: 'About Petra day.', createdAt: DateTime(2027), isRead: true)];
  @override
  Future<void> markRead(String id) async {}
}

void main() {
  tearDown(() => BookingMessages.debugSource = null);

  Future<void> show(WidgetTester t, Widget child, {TextDirection dir = TextDirection.ltr}) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(builder: (_, c) => Directionality(textDirection: dir, child: c!), home: Scaffold(body: child)));
    await t.pumpAndSettle();
  }

  testWidgets('a booking shows its conversation; a message is sent and appears', (t) async {
    BookingMessages.debugSource = _Fake();
    await show(t, const ConversationLinks(bookingId: 'b1'));
    expect(find.text('1 new'), findsOneWidget);
    await t.tap(find.text('Messages with Sami'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'See you at nine');
    await t.pump();
    await t.tap(find.byTooltip('Send'));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.textContaining('See you at nine'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a refused message stays in the box', (t) async {
    final fake = _Fake()..sendError = const BackendFailure(BackendIssue.offline);
    BookingMessages.debugSource = fake;
    await show(t, ConversationScreen(conversation: (await fake.conversations()).single));
    await t.enterText(find.byType(TextField), 'hello');
    await t.pump();
    await t.tap(find.byTooltip('Send'));
    await t.pump();
    expect(find.text('hello'), findsOneWidget);
    expect(find.textContaining('Can’t reach JordanSide'), findsOneWidget);
  });

  testWidgets('a closed conversation can be read but not written to, in Arabic', (t) async {
    final fake = _Fake(canSend: false);
    BookingMessages.debugSource = fake;
    await show(t, ConversationScreen(conversation: (await fake.conversations()).single), dir: TextDirection.rtl);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('الرسائل مغلقة لهالحجز.'), findsOneWidget);
    expect(find.textContaining('مرحبا'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('nothing is offered to guests, other bookings, or when the server has no messages', (t) async {
    await show(t, const ConversationLinks(bookingId: 'b1'));
    expect(find.byIcon(Icons.chat_bubble_outline), findsNothing);
    BookingMessages.debugSource = _Fake();
    await show(t, const ConversationLinks(key: ValueKey(1), bookingId: 'other'));
    expect(find.byIcon(Icons.chat_bubble_outline), findsNothing);
    BookingMessages.debugSource = _Fake()..listError = const BackendFailure(BackendIssue.failed);
    await show(t, const ConversationLinks(key: ValueKey(2), bookingId: 'b1'));
    expect(find.byIcon(Icons.chat_bubble_outline), findsNothing);
  });

  testWidgets('the notification opens the list of conversations', (t) async {
    BookingMessages.debugSource = _Fake();
    await show(t, NotificationList(source: _Inbox()));
    await t.tap(find.textContaining('New message'));
    await t.pumpAndSettle();
    expect(find.byType(ConversationsScreen), findsOneWidget);
    expect(find.textContaining('Petra day'), findsOneWidget);
  });
}
