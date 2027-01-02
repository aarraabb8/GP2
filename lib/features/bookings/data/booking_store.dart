import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/data/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../booking_config.dart';
import '../models/booking.dart';
import '../models/cancellation_policy.dart';
import '../models/group_trip.dart';
import '../models/money.dart';
import '../models/price_quote.dart';
import 'booking_remote.dart';
import 'demo_trips.dart';
import 'sample_trips.dart';

/// Trips plus where they came from.
class TripList {
  const TripList(this.trips, {required this.fromServer});
  final List<GroupTrip> trips;

  /// False: sample trips (backend not deployed / offline / demo).
  final bool fromServer;
}

/// Bookings, group trips and the guide's own trips.
///
/// Server first: when the server can be reached and the user is signed in, everything goes through [BookingRemote] and only the server
/// confirms bookings. Otherwise bookings are saved on this device with
/// [BookingSource.device] and the UI says so — they are never presented
/// as confirmed by JordanSide.
class BookingStore extends ChangeNotifier {
  BookingStore({BookingRemote? remote, DateTime Function()? clock})
      : _remote = remote ?? const SupabaseBookingRemote(),
        _now = clock ?? DemoClock.now;

  static BookingStore instance = BookingStore();

  final BookingRemote _remote;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  List<Booking> _server = const [];
  List<Booking> _device = const [];
  Map<String, int> _sampleSeatsTaken = const {};
  List<GroupTrip> _deviceGuideTrips = const [];

  /// Sample trips the demo guide has hidden.
  Set<String> _hiddenSamples = const {};
  String? _loadedFor;
  bool _loading = false, _loadFailed = false;
  String? _lastError;

  /// Counts reads and bookings, so an older answer never replaces a newer one.
  int _turn = 0;
  String? _serverOwner;

  /// Why the server could not be used last time, or null.
  String? backendUnavailableReason;

  DateTime now() => _now();

  /// The server's settings. The demo has its own refund rule, so the payment
  /// steps can be tried: all of it back 48 h or more before, half from 24 h,
  /// nothing after that. The team has not decided the real rule yet.
  BookingConfig get config => DemoMode.isActive
      ? BookingConfig.current.copyWith(cancellationPolicy: demoRefunds, guideFeeUnit: GuideFeeUnit.perGroup)
      : BookingConfig.current;

  static const demoRefunds = CancellationPolicy([
    CancellationTier(minHoursBefore: 48),
    CancellationTier(minHoursBefore: 24, feePercent: 50),
  ]);
  bool get loading => _loading;

  /// The last read of the user's bookings failed, so the list can be old or
  /// not complete.
  bool get loadFailed => _loadFailed;
  String? get lastError => _lastError;

  /// All bookings, soonest first.
  List<Booking> get bookings => [..._server, ..._device]..sort((a, b) => a.start.compareTo(b.start));

  Booking? byId(String id) {
    for (final b in bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  static String get _owner => DemoMode.onboardingUserId() ?? 'guest';
  static String _key(String owner) => 'bookings_v1_$owner';
  static String _copyKey(String owner) => 'bookings_server_copy_$owner';

  /// The server's bookings as they were last read, kept on the phone so they
  /// can be read after the app is opened again without internet.
  void _setServer(List<Booking> list) {
    _server = list;
    final owner = _serverOwner;
    if (owner == null || owner == 'guest') return;
    SharedPreferences.getInstance()
        .then((p) => p.setString(_copyKey(owner), jsonEncode([for (final b in list) b.toJson()])))
        .ignore();
  }

  Future<List<Booking>> _readCopy(String owner) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_copyKey(owner));
      return raw == null ? const [] : [for (final b in jsonDecode(raw) as List) Booking.fromJson(Map<String, Object?>.from(b as Map))];
    } on Object {
      return const [];
    }
  }

  /// Removes the kept bookings of every account but [except]. Called when
  /// somebody logs out, so nothing stays on a shared phone.
  static Future<void> forgetCopies({String? except}) async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().toList()) {
      if (k.startsWith(_copyKey('')) && k != _copyKey(except ?? '')) await prefs.remove(k);
    }
  }

  Future<void> ensureLoaded({bool force = false}) async {
    final owner = _owner;
    if (_loadedFor == owner && !force) return;
    _loading = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(owner));
    _device = const [];
    _sampleSeatsTaken = const {};
    _deviceGuideTrips = const [];
    _hiddenSamples = const {};
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, Object?>;
        _device = [
          for (final b in (j['bookings'] as List? ?? const []))
            Booking.fromJson(Map<String, Object?>.from(b as Map)),
        ];
        _sampleSeatsTaken = Map<String, int>.from((j['sample_seats'] as Map?) ?? const {});
        _deviceGuideTrips = [
          for (final t in (j['guide_trips'] as List? ?? const []))
            GroupTrip.fromJson(Map<String, Object?>.from(t as Map)),
        ];
        _hiddenSamples = {...(j['hidden_samples'] as List? ?? const []).cast<String>()};
      } on Object {
        // Corrupt local data: start empty rather than crash.
      }
    }
    _loadedFor = owner;
    await refreshFromServer();
    _loading = false;
    notifyListeners();
  }

  /// For a screen being opened or shown again: the first load, or else a
  /// fresh read, so an answer from the guide shows without restarting.
  Future<void> reload() => _loadedFor == _owner ? refreshFromServer() : ensureLoaded();

  /// Loads settings and the user's bookings from the server, if deployed.
  ///
  /// The two are read apart: without the settings the bookings still show. When
  /// the server cannot be reached, the bookings already on screen stay and
  /// [loadFailed] says so; they used to disappear as if they never were.
  Future<void> refreshFromServer() async {
    final owner = _owner, turn = ++_turn;
    if (_serverOwner != owner) {
      // Another account: never show it the bookings of the one before.
      _server = const [];
      _serverOwner = owner;
      await forgetCopies(except: owner);
      if (owner != 'guest') {
        final copy = await _readCopy(owner);
        if (turn == _turn && owner == _owner) _server = copy;
      }
    }
    try {
      BookingConfig.current = await _remote.loadConfig();
    } on Object {
      // The settings of the last time stay.
    }
    try {
      final mine = await _remote.myBookings();
      // A booking made meanwhile, or a newer read, is more recent than this.
      if (turn != _turn || owner != _owner) return;
      _setServer(mine);
      backendUnavailableReason = null;
      _lastError = null;
      _loadFailed = false;
    } on BookingBackendUnavailable catch (e) {
      if (turn != _turn) return;
      backendUnavailableReason = e.reason;
      _loadFailed = const {'offline', 'auth', 'timeout'}.contains(e.reason);
      if (!_loadFailed) _server = const [];
    } on Object catch (e) {
      if (turn != _turn) return;
      _lastError = '$e';
      _loadFailed = true;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(_owner),
      jsonEncode({
        'bookings': [for (final b in _device) b.toJson()],
        'sample_seats': _sampleSeatsTaken,
        'guide_trips': [for (final t in _deviceGuideTrips) t.toJson()],
        if (_hiddenSamples.isNotEmpty) 'hidden_samples': [..._hiddenSamples],
      }),
    );
  }

  // ── Group trips ────────────────────────────────────────────────────────

  GroupTrip _withLocalSeats(GroupTrip t) => t.copyWith(
        bookedSeats: (t.bookedSeats + (_sampleSeatsTaken[t.id] ?? 0)).clamp(0, t.capacity),
        published: t.published && !_hiddenSamples.contains(t.id),
      );

  /// Sample trips keep their dates when the demo jumps to a trip day.
  List<GroupTrip> get _samples => DemoMode.isActive ? demoGroupTrips(DemoClock.base()) : sampleGroupTrips(_now());

  /// Marketplace sample listings opened for booking in the demo, by id.
  final Map<String, GroupTrip> _demoListings = {};

  /// Makes one date of a sample listing bookable like any other sample trip.
  /// Returns it with the seats already taken on this device counted.
  GroupTrip demoOpenListing(GroupTrip trip) {
    if (!DemoMode.isActive) return trip;
    _demoListings[trip.id] = trip;
    return _withLocalSeats(trip);
  }

  /// Seats taken on this device for a sample trip.
  int demoSeatsTaken(String tripId) => _sampleSeatsTaken[tripId] ?? 0;

  GroupTrip? _freshLocalTrip(String id) {
    for (final t in [..._samples, ..._deviceGuideTrips, ..._demoListings.values]) {
      if (t.id == id) return _withLocalSeats(t);
    }
    return null;
  }

  /// The trip behind a booking, for its meeting point. Null for private
  /// bookings and when the trip cannot be read.
  Future<GroupTrip?> tripOf(Booking b) async {
    final id = b.tripId;
    if (id == null) return null;
    final local = _freshLocalTrip(id);
    if (local != null || b.source != BookingSource.server) return local;
    try {
      return await _remote.trip(id);
    } on Object {
      return null;
    }
  }

  /// [trip] read again, for the seats left. Null when it cannot be read (a
  /// guest, or no connection): then the screen keeps what it has.
  Future<GroupTrip?> latestTrip(GroupTrip trip) async {
    final local = _freshLocalTrip(trip.id);
    if (local != null || trip.isSample) return local;
    try {
      return await _remote.trip(trip.id);
    } on Object {
      return null;
    }
  }

  /// Published trips from the server, or sample trips (plus trips the guide
  /// saved on this device) when the backend is not available.
  Future<TripList> groupTrips() async {
    await ensureLoaded();
    try {
      final trips = await _remote.publishedTrips();
      backendUnavailableReason = null;
      return TripList(trips, fromServer: true);
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
      final now = _now();
      final trips = [
        if (DemoMode.isActive) ..._samples.where((t) => t.start.isAfter(now)) else ..._samples,
        ..._deviceGuideTrips.where((t) => t.published && t.start.isAfter(now)),
      ].map(_withLocalSeats).where((t) => t.published).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return TripList(trips, fromServer: false);
    }
  }

  /// The server took the request but did not answer in time. Read the bookings
  /// again: if it is there, it worked; if not, say that it is not certain.
  Future<Booking> _afterNoAnswer(GroupTrip trip, int seats, DateTime started, String reason) async {
    final (read, b) = await _foundOnServer(started, (b) => b.tripId == trip.id && b.participants == seats);
    if (b != null) return b;
    // The connection broke, it is back, and the booking is not there.
    throw BookingRejected(read && reason == 'offline' ? 'server_unavailable' : 'no_answer');
  }

  /// A lost connection looks the same before and after the server saved
  /// something, so neither reason proves that nothing was saved.
  static bool _mayHaveArrived(String reason) => reason == 'timeout' || reason == 'offline';

  /// Whether the list could be read, and the new booking if it is there.
  Future<(bool, Booking?)> _foundOnServer(DateTime started, bool Function(Booking b) same) async {
    final before = {for (final b in _server) b.id};
    try {
      final all = await _remote.myBookings();
      _turn++;
      _setServer(all);
      notifyListeners();
      final since = started.subtract(const Duration(minutes: 15));
      for (final b in all) {
        if (!before.contains(b.id) && same(b) && b.isUpcoming && b.createdAt.isAfter(since)) return (true, b);
      }
      return (true, null);
    } on Object {
      // Still no answer.
    }
    return (false, null);
  }

  /// Books [seats] on [trip]. Server bookings are confirmed by the server's
  /// seat check; device bookings stay "pending" and say so.
  Future<Booking> bookGroupTrip({
    required GroupTrip trip,
    required int seats,
    required List<OptionalService> services,
    String? notes,
    String? testCard,
  }) async {
    if (!trip.canBook(seats)) throw const BookingRejected('not_enough_seats');
    final cutoff = config.groupBookingCutoffHours;
    if (cutoff != null && trip.start.difference(_now()).inHours < cutoff) {
      throw const BookingRejected('cutoff_passed');
    }
    if (!trip.isSample) {
      final started = _now();
      try {
        final b = await _remote.bookGroupTrip(
          trip: trip,
          seats: seats,
          serviceIds: [for (final s in services) s.id],
          notes: notes,
        );
        _turn++;
        _setServer([..._server, b]);
        notifyListeners();
        return b;
      } on BookingBackendUnavailable catch (e) {
        backendUnavailableReason = e.reason;
        if (e.reason == 'timeout' || (e.reason == 'offline' && _freshLocalTrip(trip.id) == null)) {
          return _afterNoAnswer(trip, seats, started, e.reason);
        }
        // A real trip can only be booked on the server.
        if (_freshLocalTrip(trip.id) == null) {
          throw BookingRejected(e.reason == 'signed_out' ? 'sign_in_required' : 'server_unavailable');
        }
      }
    }
    // Re-check seats against the latest local count, not the (possibly
    // stale) trip object the screen opened: two taps / two screens must not
    // overbook.
    final fresh = _freshLocalTrip(trip.id);
    if (fresh == null || !fresh.canBook(seats)) throw const BookingRejected('not_enough_seats');
    final quote = PriceQuote.groupTrip(pricePerSeat: trip.pricePerSeat, seats: seats, selected: services);
    final b = Booking(
      id: 'local-${_uuid.v4()}',
      model: BookingModel.groupTrip,
      source: _localSource,
      // In the demo a group trip is confirmed as soon as it is paid. Without a
      // payment the guide role answers it.
      status: !DemoMode.isActive
          ? BookingStatus.pending
          : testCard != null
              ? BookingStatus.confirmed
              : BookingStatus.awaitingGuide,
      payment: DemoMode.isActive && testCard != null ? PaymentStatus.paid : PaymentStatus.notCollected,
      testCard: DemoMode.isActive ? testCard : null,
      titleEn: trip.titleEn,
      titleAr: trip.titleAr,
      guideName: trip.guideName,
      start: trip.start,
      participants: seats,
      amount: quote.total,
      amountComplete: quote.isComplete,
      createdAt: _now(),
      tripId: trip.id,
      destinationEn: trip.destinationEn,
      destinationAr: trip.destinationAr,
      services: services,
      notes: notes,
      image: trip.image,
    );
    _device = [..._device, b];
    _sampleSeatsTaken = {..._sampleSeatsTaken, trip.id: (_sampleSeatsTaken[trip.id] ?? 0) + seats};
    await _save();
    notifyListeners();
    return b;
  }

  // ── Private guide ──────────────────────────────────────────────────────

  Future<GuideAvailability> guideAvailability(String guideKey, DateTime start, int hours) async {
    try {
      return await _remote.guideAvailability(guideKey: guideKey, start: start, hours: hours);
    } on BookingBackendUnavailable catch (e) {
      // Without the backend nobody can know the guide's calendar. The
      // reason lets the screen tell a signed-out user to sign in.
      backendUnavailableReason = e.reason;
      return GuideAvailability.unknown;
    }
  }

  /// Sends a private-guide request. The guide must accept it before it is
  /// confirmed, on the server or not.
  Future<Booking> requestPrivateGuide({
    required String guideKey,
    required String guideName,
    required String destinationEn,
    required String destinationAr,
    required DateTime start,
    required int participants,
    required List<OptionalService> services,
    required PriceQuote quote,
    String? notes,
    String? image,
  }) async {
    final draft = Booking(
      id: 'local-${_uuid.v4()}',
      model: BookingModel.privateGuide,
      source: _localSource,
      status: BookingStatus.awaitingGuide,
      titleEn: 'Private trip · $destinationEn',
      titleAr: 'رحلة خاصة · $destinationAr',
      guideName: guideName,
      guideKey: guideKey,
      start: start,
      participants: participants,
      amount: quote.total,
      amountComplete: quote.isComplete,
      createdAt: _now(),
      destinationEn: destinationEn,
      destinationAr: destinationAr,
      services: services,
      notes: notes,
      image: image,
    );
    try {
      final b = await _remote.requestPrivateGuide(draft);
      _turn++;
      _setServer([..._server, b]);
      notifyListeners();
      return b;
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
      if (_mayHaveArrived(e.reason)) {
        // It may have arrived. A copy on the phone that says "not sent" could
        // be wrong, and sending again could ask the guide twice.
        final (read, b) = await _foundOnServer(
            draft.createdAt, (b) => b.model == BookingModel.privateGuide && b.guideKey == guideKey && b.start.isAtSameMomentAs(start));
        if (b != null) return b;
        if (!read || e.reason == 'timeout') throw const BackendFailure(BackendIssue.refused, noAnswerText);
      }
    }
    _device = [..._device, draft];
    await _save();
    notifyListeners();
    return draft;
  }

  // ── Cancellation ───────────────────────────────────────────────────────

  /// Asks to cancel [booking]. On the server the fee is calculated from the
  /// configured policy and reviewed; on the device the request is recorded
  /// as "requested" with the estimate shown to the user.
  Future<Booking> requestCancellation(Booking booking, {String? reason}) async {
    if (!booking.canRequestCancellation(_now())) throw const BookingRejected('too_late');
    if (booking.source == BookingSource.server) {
      final Booking updated;
      try {
        updated = await _remote.requestCancellation(bookingId: booking.id, reason: reason);
      } on BookingBackendUnavailable catch (e) {
        if (!_mayHaveArrived(e.reason)) rethrow;
        // It may have been cancelled before the connection was lost.
        await refreshFromServer();
        if (_loadFailed) throw const BookingBackendUnavailable('timeout');
        for (final b in _server) {
          if (b.id == booking.id && (b.cancellation != null || b.status == BookingStatus.cancelled)) return b;
        }
        rethrow;
      }
      _turn++;
      _setServer([for (final b in _server) b.id == booking.id ? updated : b]);
      notifyListeners();
      return updated;
    }
    // A device booking was never sent to anyone, so there is nobody to
    // approve its cancellation: it is cancelled at once, and since no money
    // was taken there is nothing to refund.
    final est = refundFor(booking);
    final updated = booking.copyWith(
      status: BookingStatus.cancelled,
      cancellation: CancellationRequest(
        requestedAt: _now(),
        status: booking.payment == PaymentStatus.paid && (est.refund?.fils ?? 0) > 0 ? CancellationStatus.refunded : CancellationStatus.approved,
        reason: reason,
        fee: est.fee,
        refund: est.refund,
        decidedAt: _now(),
        decisionNote: booking.source == BookingSource.device ? 'device_only' : null,
      ),
    );
    _device = [for (final b in _device) b.id == booking.id ? updated : b];
    if (booking.tripId != null) {
      final taken = (_sampleSeatsTaken[booking.tripId!] ?? 0) - booking.participants;
      _sampleSeatsTaken = {..._sampleSeatsTaken, booking.tripId!: taken < 0 ? 0 : taken};
    }
    await _save();
    notifyListeners();
    return updated;
  }

  /// Fee and refund if [b] is cancelled now. Cancelling a demo booking that
  /// was never paid is always free.
  RefundEstimate refundFor(Booking b) => (demoFoodChanged(b) ? const CancellationPolicy([CancellationTier(minHoursBefore: 0)]) : config.cancellationPolicy).estimate(
        bookingAmount: b.source == BookingSource.demo && b.payment != PaymentStatus.paid ? Jod.zero : b.amount,
        tripStart: b.start,
        now: _now(),
      );

  // ── Guide side ─────────────────────────────────────────────────────────

  Future<TripList> myGuideTrips() async {
    await ensureLoaded();
    try {
      return TripList(await _remote.myTrips(), fromServer: true);
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
      return TripList(
        [if (DemoMode.isActive) ..._samples, ..._deviceGuideTrips].map(_withLocalSeats).toList(),
        fromServer: false,
      );
    }
  }

  /// Publishes [trip]. Returns the stored trip and whether it reached the
  /// server (false: saved on this device only, travellers cannot see it).
  Future<(GroupTrip, bool)> publishTrip(GroupTrip trip) async {
    try {
      final t = await _remote.publishTrip(trip);
      return (t, true);
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
      if (_mayHaveArrived(e.reason)) {
        try {
          for (final t in await _remote.myTrips()) {
            if (t.titleEn == trip.titleEn && t.start.isAtSameMomentAs(trip.start)) return (t, true);
          }
        } on Object {
          throw const BackendFailure(BackendIssue.refused, noAnswerText);
        }
        if (e.reason == 'timeout') throw const BackendFailure(BackendIssue.refused, noAnswerText);
      }
    }
    final local = GroupTrip.fromJson({
      ...trip.toJson(),
      'id': 'local-trip-${_uuid.v4()}',
      'booked_seats': 0,
      // Travellers see a trip with food only after the cook accepted.
      if (trip.food == TripFood.waiting) 'published': false,
    });
    _deviceGuideTrips = [..._deviceGuideTrips, local];
    await _save();
    notifyListeners();
    return (local, false);
  }

  Future<void> setTripPublished(GroupTrip trip, bool published) async {
    if (DemoMode.isActive && trip.isSample) {
      _hiddenSamples = published ? ({..._hiddenSamples}..remove(trip.id)) : {..._hiddenSamples, trip.id};
      await _save();
      notifyListeners();
      return;
    }
    if (!trip.id.startsWith('local-')) {
      await _remote.setTripPublished(trip.id, published);
      return;
    }
    _deviceGuideTrips = [for (final t in _deviceGuideTrips) t.id == trip.id ? t.copyWith(published: published) : t];
    await _save();
    notifyListeners();
  }

  /// Travellers on a trip. Device trips list the bookings made on this
  /// device (the only ones that can exist without the backend).
  Future<List<Participant>> participants(GroupTrip trip) async {
    if (!trip.id.startsWith('local-') && !(DemoMode.isActive && trip.isSample)) return _remote.participants(trip.id);
    return [
      for (final b in _device.where((b) => b.tripId == trip.id))
        Participant(
          name: 'Traveller on this device',
          seats: b.participants,
          status: b.cancellation != null || b.status == BookingStatus.declined ? BookingStatus.cancelled : BookingStatus.pending,
        ),
    ];
  }

  // ── Demo only: the guide and trip-day steps ────────────────────────────
  //
  // The demo roles share the bookings on this device. None of these
  // methods does anything outside a running demo, and none of them reaches the
  // server. The production rules for attendance are Khaled's to define.

  static BookingSource get _localSource => DemoMode.isActive ? BookingSource.demo : BookingSource.device;

  /// Bookings made in the demo, newest first.
  List<Booking> get demoBookings => DemoMode.isActive
      ? (_device.where((b) => b.source == BookingSource.demo).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
      : const [];

  Future<void> _demoUpdate(Booking updated) async {
    _device = [for (final b in _device) b.id == updated.id ? updated : b];
    await _save();
    notifyListeners();
  }

  Booking? _demoById(String id) => demoBookings.where((b) => b.id == id).firstOrNull;

  /// The guide accepts or declines a waiting booking.
  Future<bool> demoRespond(String id, {required bool accept, String? reason}) async {
    final b = _demoById(id);
    if (b == null || b.status != BookingStatus.awaitingGuide || b.isExpiredUnconfirmed(_now())) return false;
    if (!accept && b.tripId != null) {
      final taken = (_sampleSeatsTaken[b.tripId!] ?? 0) - b.participants;
      _sampleSeatsTaken = {..._sampleSeatsTaken, b.tripId!: taken < 0 ? 0 : taken};
    }
    // A private request is accepted first and paid after that.
    final accepted = b.model == BookingModel.privateGuide ? BookingStatus.pending : BookingStatus.confirmed;
    await _demoUpdate(b.copyWith(status: accept ? accepted : BookingStatus.declined, declineReason: reason));
    return true;
  }

  /// The traveller pays an accepted private request with a test card.
  Future<bool> demoPay(String id, String testCard) async {
    final b = _demoById(id);
    if (b == null || !b.awaitsPayment || b.isExpiredUnconfirmed(_now())) return false;
    await _demoUpdate(b.copyWith(status: BookingStatus.confirmed, payment: PaymentStatus.paid, testCard: testCard));
    return true;
  }

  // ── Demo only: food by a home cook on a guide's trip ───────────────────

  GroupTrip? demoGuideTrip(String id) => DemoMode.isActive ? _deviceGuideTrips.where((t) => t.id == id).firstOrNull : null;

  Future<void> _demoSetTrip(GroupTrip trip) async {
    _deviceGuideTrips = [for (final t in _deviceGuideTrips) t.id == trip.id ? trip : t];
    await _save();
    notifyListeners();
  }

  /// The cook answered. An accepted trip opens for travellers.
  Future<void> demoFoodAnswered(String tripId, {required bool accepted}) async {
    final t = demoGuideTrip(tripId);
    if (t == null) return;
    // Without its food the trip takes no new bookings until the guide decides.
    await _demoSetTrip(t.copyWith(food: accepted ? TripFood.accepted : TripFood.declined, published: accepted));
  }

  /// The guide asks another cook, at a new price per person.
  Future<void> demoChangeFood(String tripId, {required String cookId, required String en, required String ar, required Jod pricePerSeat}) async {
    final t = demoGuideTrip(tripId);
    if (t == null) return;
    await _demoSetTrip(t.copyWith(newFood: (cookId: cookId, en: en, ar: ar), food: TripFood.waiting, pricePerSeat: pricePerSeat));
  }

  /// The guide runs the trip without food, at the price without it.
  Future<void> demoDropFood(String tripId, {required Jod pricePerSeat}) async {
    final t = demoGuideTrip(tripId);
    if (t == null) return;
    await _demoSetTrip(t.copyWith(withoutFood: true, published: true, pricePerSeat: pricePerSeat));
  }

  /// The trip lost the food it was booked with: the cook cannot make it, or
  /// the guide now runs it without food at another price.
  bool demoFoodChanged(Booking b) {
    final t = b.tripId == null || b.source != BookingSource.demo ? null : demoGuideTrip(b.tripId!);
    if (t == null) return false;
    return t.food == TripFood.declined || (t.food == TripFood.none && b.amount != t.pricePerSeat * b.participants);
  }

  /// Whether the guide can record attendance: confirmed, started, not
  /// recorded yet. The time passing alone never completes a trip.
  bool canMark(Booking b) =>
      b.source == BookingSource.demo &&
      b.status == BookingStatus.confirmed &&
      b.cancellation == null &&
      b.guideMark == null &&
      !_now().isBefore(b.start);

  Future<bool> demoMark(String id, GuideMark mark) async {
    final b = _demoById(id);
    if (b == null || !canMark(b)) return false;
    await _demoUpdate(b.copyWith(guideMark: mark));
    return true;
  }

  /// Waiting for the traveller to confirm that the trip happened.
  bool awaitsTraveller(Booking b) =>
      b.source == BookingSource.demo && b.status == BookingStatus.confirmed && b.guideMark == GuideMark.present;

  /// The traveller confirms. Needs the guide's attendance first.
  Future<bool> demoConfirmDone(String id) async {
    final b = _demoById(id);
    if (b == null || !awaitsTraveller(b)) return false;
    await _demoUpdate(b.copyWith(status: BookingStatus.completed));
    return true;
  }

  /// Puts the sample past bookings of a fresh demo in place.
  Future<void> demoSeed(List<Booking> samples) async {
    if (!DemoMode.isActive) return;
    _device = [...samples];
    _server = const [];
    _sampleSeatsTaken = const {};
    _deviceGuideTrips = const [];
    _hiddenSamples = const {};
    _loadedFor = _owner;
    await _save();
    notifyListeners();
  }

  /// Rebuilds open screens after the demo date moved.
  void demoClockMoved() => notifyListeners();

  @visibleForTesting
  void debugReset() {
    _server = const [];
    _device = const [];
    _sampleSeatsTaken = const {};
    _deviceGuideTrips = const [];
    _hiddenSamples = const {};
    _loadedFor = null;
    _serverOwner = null;
  }
}
