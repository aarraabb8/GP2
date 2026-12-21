import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/demo/demo_mode.dart';
import '../booking_config.dart';
import '../models/booking.dart';
import '../models/group_trip.dart';
import '../models/price_quote.dart';
import 'booking_remote.dart';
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
        _now = clock ?? DateTime.now;

  static BookingStore instance = BookingStore();

  final BookingRemote _remote;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  List<Booking> _server = const [];
  List<Booking> _device = const [];
  Map<String, int> _sampleSeatsTaken = const {};
  List<GroupTrip> _deviceGuideTrips = const [];
  String? _loadedFor;
  bool _loading = false;
  String? _lastError;

  /// Why the server could not be used last time, or null.
  String? backendUnavailableReason;

  DateTime now() => _now();
  BookingConfig get config => BookingConfig.current;
  bool get loading => _loading;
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
      } on Object {
        // Corrupt local data: start empty rather than crash.
      }
    }
    _loadedFor = owner;
    await refreshFromServer();
    _loading = false;
    notifyListeners();
  }

  /// Loads settings and the user's bookings from the server, if deployed.
  Future<void> refreshFromServer() async {
    try {
      BookingConfig.current = await _remote.loadConfig();
      _server = await _remote.myBookings();
      backendUnavailableReason = null;
      _lastError = null;
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
      _server = const [];
    } on Object catch (e) {
      _lastError = '$e';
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
      }),
    );
  }

  // ── Group trips ────────────────────────────────────────────────────────

  GroupTrip _withLocalSeats(GroupTrip t) =>
      t.copyWith(bookedSeats: (t.bookedSeats + (_sampleSeatsTaken[t.id] ?? 0)).clamp(0, t.capacity));

  GroupTrip? _freshLocalTrip(String id) {
    for (final t in [...sampleGroupTrips(_now()), ..._deviceGuideTrips]) {
      if (t.id == id) return _withLocalSeats(t);
    }
    return null;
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
        ...sampleGroupTrips(now),
        ..._deviceGuideTrips.where((t) => t.published && t.start.isAfter(now)),
      ].map(_withLocalSeats).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return TripList(trips, fromServer: false);
    }
  }

  /// Books [seats] on [trip]. Server bookings are confirmed by the server's
  /// seat check; device bookings stay "pending" and say so.
  Future<Booking> bookGroupTrip({
    required GroupTrip trip,
    required int seats,
    required List<OptionalService> services,
    String? notes,
  }) async {
    if (!trip.canBook(seats)) throw const BookingRejected('not_enough_seats');
    final cutoff = config.groupBookingCutoffHours;
    if (cutoff != null && trip.start.difference(_now()).inHours < cutoff) {
      throw const BookingRejected('cutoff_passed');
    }
    if (!trip.isSample) {
      try {
        final b = await _remote.bookGroupTrip(
          trip: trip,
          seats: seats,
          serviceIds: [for (final s in services) s.id],
          notes: notes,
        );
        _server = [..._server, b];
        notifyListeners();
        return b;
      } on BookingBackendUnavailable catch (e) {
        backendUnavailableReason = e.reason;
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
      source: BookingSource.device,
      status: BookingStatus.pending,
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
      source: BookingSource.device,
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
      _server = [..._server, b];
      notifyListeners();
      return b;
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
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
      final updated = await _remote.requestCancellation(bookingId: booking.id, reason: reason);
      _server = [for (final b in _server) b.id == booking.id ? updated : b];
      notifyListeners();
      return updated;
    }
    // A device booking was never sent to anyone, so there is nobody to
    // approve its cancellation: it is cancelled at once, and since no money
    // was taken there is nothing to refund.
    final est = config.cancellationPolicy.estimate(bookingAmount: booking.amount, tripStart: booking.start, now: _now());
    final updated = booking.copyWith(
      status: BookingStatus.cancelled,
      cancellation: CancellationRequest(
        requestedAt: _now(),
        status: CancellationStatus.approved,
        reason: reason,
        fee: est.fee,
        refund: est.refund,
        decidedAt: _now(),
        decisionNote: 'device_only',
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

  // ── Guide side ─────────────────────────────────────────────────────────

  Future<TripList> myGuideTrips() async {
    await ensureLoaded();
    try {
      return TripList(await _remote.myTrips(), fromServer: true);
    } on BookingBackendUnavailable catch (e) {
      backendUnavailableReason = e.reason;
      return TripList(_deviceGuideTrips.map(_withLocalSeats).toList(), fromServer: false);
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
    }
    final local = GroupTrip.fromJson({...trip.toJson(), 'id': 'local-trip-${_uuid.v4()}', 'booked_seats': 0});
    _deviceGuideTrips = [..._deviceGuideTrips, local];
    await _save();
    notifyListeners();
    return (local, false);
  }

  Future<void> setTripPublished(GroupTrip trip, bool published) async {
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
    if (!trip.id.startsWith('local-')) return _remote.participants(trip.id);
    return [
      for (final b in _device.where((b) => b.tripId == trip.id))
        Participant(
          name: 'Traveller on this device',
          seats: b.participants,
          status: b.cancellation == null ? BookingStatus.pending : BookingStatus.cancelled,
        ),
    ];
  }

  @visibleForTesting
  void debugReset() {
    _server = const [];
    _device = const [];
    _sampleSeatsTaken = const {};
    _deviceGuideTrips = const [];
    _loadedFor = null;
  }
}
