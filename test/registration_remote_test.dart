import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/features/guide_partner_signup/data/registration_remote.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// The real Supabase client against a fake server in memory: checks the
// requests guide and partner sign-up send (upload, own row, request), not the
// live project's rules.

const uid = '33333333-3333-4333-8333-333333333333';

class _Server {
  final uploads = <String>[];
  final inserts = <String, List<Map<String, Object?>>>{};
  final updates = <String, Map<String, Object?>>{};
  bool hasGuideRow = false, pendingExists = false, hasDetails = true;

  http.Response _json(http.Request r, Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, request: r, headers: {'content-type': 'application/json; charset=utf-8'});

  Future<http.Response> answer(http.Request r) async {
    final path = r.url.path;
    if (path.startsWith('/auth/')) return path.endsWith('token') ? _json(r, session()) : _json(r, <String, Object?>{});
    if (path.startsWith('/storage/v1/object/')) {
      uploads.add(path.substring('/storage/v1/object/'.length));
      return _json(r, {'Key': path});
    }
    final table = path.split('/').last;
    if (r.method == 'GET') {
      if (table == 'guides' && hasGuideRow) return _json(r, [{'id': uid}]);
      if (table == 'registration_requests') return _json(r, [{'status': 'rejected', 'rejection_reason': 'Blurry ID', 'submission_date': '2026-12-25', 'applicant_type': 'food'}]);
      return _json(r, <Object>[]);
    }
    if (r.method == 'PATCH') {
      updates[table] = (jsonDecode(r.body) as Map).cast<String, Object?>();
      return http.Response('', 204, request: r);
    }
    if (r.method == 'POST') {
      if (table == 'registration_requests' && pendingExists) {
        return _json(r, {'code': '23505', 'message': 'duplicate key value violates unique constraint "one_pending_request_per_person"', 'details': null, 'hint': null}, 409);
      }
      final body = jsonDecode(r.body);
      if (!hasDetails && table == 'registration_requests' && (body as Map).containsKey('details')) {
        return _json(r, {'code': 'PGRST204', 'message': "Could not find the 'details' column", 'details': null, 'hint': null}, 400);
      }
      inserts.putIfAbsent(table, () => []).addAll([for (final m in (body is List ? body : [body])) (m as Map).cast<String, Object?>()]);
      return http.Response('', 201, request: r);
    }
    return _json(r, <Object>[]);
  }
}

Map<String, Object?> session() {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final expires = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
  return {
    'access_token': '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': uid, 'exp': expires})}.c2ln',
    'token_type': 'bearer', 'expires_in': 3600, 'expires_at': expires, 'refresh_token': 'refresh',
    'user': {'id': uid, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'guide@example.com',
      'app_metadata': <String, Object?>{}, 'user_metadata': <String, Object?>{}, 'created_at': '2026-12-01T00:00:00Z'},
  };
}

RegistrationFile file(String kind, String name) => RegistrationFile(kind: kind, fileName: name, bytes: Uint8List.fromList([1, 2, 3]));

void main() {
  late _Server server;
  const remote = SupabaseRegistrationRemote();

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      httpClient: MockClient((r) => server.answer(r)),
      authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage(), detectSessionInUri: false, autoRefreshToken: false),
    );
  });
  tearDown(() => Supabase.instance.dispose());

  Future<void> signIn() => Supabase.instance.client.auth.signInWithPassword(email: 'guide@example.com', password: 'test-only');

  test('signed out: nothing is sent', () async {
    await expectLater(remote.submit(RegistrationApplication(type: ApplicantType.guide, files: [file('National ID', 'id.pdf')])),
        throwsA(isA<BackendFailure>().having((e) => e.issue, 'issue', BackendIssue.signedOut)));
    expect(server.uploads, isEmpty);
    expect(server.inserts, isEmpty);
  });

  test('guide: uploads to documents/<uid>/, adds the guide row, then the request with the paths', () async {
    await signIn();
    await remote.submit(RegistrationApplication(
      type: ApplicantType.guide,
      files: [file('National ID', 'id.PDF'), file('Portfolio photos or videos', 'tour.jpg')],
      bio: 'Petra guide', languages: ['English', 'Arabic'], specialities: ['History'], regions: ['Petra'], offersFood: true,
    ));
    expect(server.uploads, hasLength(2));
    expect(server.uploads.every((p) => p.startsWith('documents/$uid/')), isTrue);
    final guide = server.inserts['guides']!.single;
    expect(guide['id'], uid);
    expect(guide['languages'], ['English', 'Arabic']);
    expect(guide['offers_food'], true);
    expect(guide.containsKey('approval_status'), isFalse, reason: 'the server sets it');
    expect(guide.containsKey('regions'), isFalse, reason: 'the server refuses it on the first insert');
    expect(server.updates['guides'], {'regions': ['Petra']});
    final request = server.inserts['registration_requests']!.single;
    expect(request['applicant_type'], 'guide');
    expect(request['submitted_documents'], [for (final p in server.uploads) p.substring('documents/'.length)]);
  });

  test('the profile photo goes to the own photos folder and the details to the admin', () async {
    await signIn();
    final all = await remote.submit(RegistrationApplication(
      type: ApplicantType.transport, files: [file('National ID', 'id.pdf')], businessName: 'Rum rides',
      photo: file('Profile photo', 'me.jpg'), details: {'service_title': 'Jeep tour', 'price_jod': '35'},
    ));
    expect(all, isTrue);
    expect(server.uploads.first, startsWith('photos/$uid/profile-'));
    expect(server.updates['users']!['profile_photo'], contains('/storage/v1/object/public/${server.uploads.first}'));
    expect(server.inserts['registration_requests']!.single['details'], {'service_title': 'Jeep tour', 'price_jod': '35'});
    expect(server.inserts['registration_requests']!.single['submitted_documents'], hasLength(1));
  });

  test('a server without the details column still takes the application, and says so', () async {
    server.hasDetails = false;
    await signIn();
    final all = await remote.submit(RegistrationApplication(type: ApplicantType.transport, files: [file('National ID', 'id.pdf')], details: {'phone': '1'}));
    expect(all, isFalse);
    expect(server.inserts['registration_requests']!.single.containsKey('details'), isFalse);
  });

  test('after a rejection the own row is not added again', () async {
    server.hasGuideRow = true;
    await signIn();
    await remote.submit(RegistrationApplication(type: ApplicantType.guide, files: [file('National ID', 'id.png')]));
    expect(server.inserts['guides'], isNull);
    expect(server.inserts['registration_requests'], hasLength(1));
  });

  test('food partner: service_providers row with provider_type food', () async {
    await signIn();
    await remote.submit(RegistrationApplication(type: ApplicantType.food, files: [file('National ID', 'id.jpeg')], businessName: 'Umm Ali kitchen', region: 'Salt'));
    final row = server.inserts['service_providers']!.single;
    expect(row, {'id': uid, 'business_name': 'Umm Ali kitchen', 'provider_type': 'food', 'region': 'Salt'});
    expect(server.inserts['registration_requests']!.single['applicant_type'], 'food');
  });

  test('a file type the bucket refuses stops before anything is sent', () async {
    await signIn();
    await expectLater(remote.submit(RegistrationApplication(type: ApplicantType.guide, files: [file('Portfolio photos or videos', 'tour.mp4')])),
        throwsA(isA<BackendFailure>().having((e) => e.issue, 'issue', BackendIssue.refused)));
    expect(server.uploads, isEmpty);
  });

  test('a second pending request gets a plain message', () async {
    server.pendingExists = true;
    await signIn();
    await expectLater(remote.submit(RegistrationApplication(type: ApplicantType.transport, files: [file('National ID', 'id.pdf')], businessName: 'Rum rides')),
        throwsA(isA<BackendFailure>().having((e) => e.message, 'message', 'You already have an application waiting for review.')));
  });

  test('latest request: rejected with the reason', () async {
    await signIn();
    final s = await remote.latest();
    expect(s!.state, RegistrationState.rejected);
    expect(s.reason, 'Blurry ID');
    expect(s.type, ApplicantType.food, reason: 'new documents must go to the same kind of service');
  });
}
