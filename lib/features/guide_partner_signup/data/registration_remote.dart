import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/backend.dart';

/// Which server queue a sign-up goes to. Matches
/// `registration_requests.applicant_type` on the server.
enum ApplicantType { guide, transport, food }

/// One document file chosen in the form.
class RegistrationFile {
  const RegistrationFile({required this.kind, required this.fileName, required this.bytes});

  /// What the document is, e.g. "National ID".
  final String kind;
  final String fileName;
  final Uint8List bytes;
}

/// What a guide or partner sends for admin review.
class RegistrationApplication {
  const RegistrationApplication({
    required this.type,
    required this.files,
    this.bio = '',
    this.languages = const [],
    this.specialities = const [],
    this.regions = const [],
    this.offersFood = false,
    this.offersTransport = false,
    this.businessName = '',
    this.region = '',
    this.photo,
    this.details = const {},
  });

  final ApplicantType type;
  final List<RegistrationFile> files;

  // Guide row (guides).
  final String bio;
  final List<String> languages;
  final List<String> specialities;

  /// Areas the guide works in. Travellers looking at one of these places see the guide first.
  final List<String> regions;
  final bool offersFood;
  final bool offersTransport;

  // Transport or food provider row (service_providers).
  final String businessName;
  final String region;

  /// Becomes the profile photo everyone can see.
  final RegistrationFile? photo;

  /// What was typed in the form and has no column of its own, for the admin.
  final Map<String, Object> details;
}

/// The applicant's latest request as the server has it.
enum RegistrationState { pending, approved, rejected }

class RegistrationStatus {
  const RegistrationStatus(this.state, {this.reason, this.type});
  final RegistrationState state;

  /// What the request was for. A rejected food provider who sends new
  /// documents must stay a food provider.
  final ApplicantType? type;

  /// The admin's reason when the request was rejected.
  final String? reason;
}

/// Server half of guide and partner sign-up. Screens never call Supabase
/// directly. Every method throws [BackendFailure] when the server cannot
/// take the call (signed out, offline, refused).
abstract interface class RegistrationRemote {
  /// False when the server took the application but has no place for
  /// [RegistrationApplication.details].
  Future<bool> submit(RegistrationApplication application);

  /// The newest request of the signed-in user, or null when there is none.
  Future<RegistrationStatus?> latest();
}

/// File types and size the private "documents" bucket accepts.
const registrationFileTypes = ['pdf', 'jpg', 'jpeg', 'png'];
const registrationMaxBytes = 10 * 1024 * 1024;

/// What the public "photos" bucket accepts.
const profilePhotoTypes = ['jpg', 'jpeg', 'png', 'webp'];
const profilePhotoMaxBytes = 5 * 1024 * 1024;

/// Several files of up to 10 MB need longer than a normal server call.
const registrationSendLimit = Duration(minutes: 3);

/// Supabase flow, as the server expects it (checked by Khaled's schema on
/// 25 Dec 2026):
/// 1. upload every file to the private bucket `documents` at `<uid>/<file>`;
/// 2. first time only: insert the own `guides` or `service_providers` row
///    (the server sets approval_status to pending; it is never sent);
/// 3. insert `registration_requests` with the uploaded paths.
/// After a rejection only steps 1 and 3 run again.
class SupabaseRegistrationRemote implements RegistrationRemote {
  const SupabaseRegistrationRemote();

  static const bucket = 'documents';

  @override
  Future<bool> submit(RegistrationApplication a) => Backend.asUser((db) async {
        final uid = db.auth.currentUser!.id;
        final stamp = DateTime.now().millisecondsSinceEpoch;
        final paths = <String>[];
        if (a.photo case final photo?) {
          final ext = photo.fileName.split('.').last.toLowerCase();
          if (!profilePhotoTypes.contains(ext) || photo.bytes.length > profilePhotoMaxBytes) {
            throw const BackendFailure(BackendIssue.refused, 'The photo must be JPEG, PNG or WebP, up to 5 MB.');
          }
          final path = '$uid/profile-$stamp.$ext';
          try {
            await db.storage.from('photos').uploadBinary(path, photo.bytes,
                fileOptions: FileOptions(contentType: 'image/${ext == 'jpg' ? 'jpeg' : ext}'));
          } on StorageException {
            throw const BackendFailure(BackendIssue.failed);
          }
          await db.from('users').update({'profile_photo': db.storage.from('photos').getPublicUrl(path)}).eq('id', uid);
        }
        for (final (i, f) in a.files.indexed) {
          final ext = f.fileName.contains('.') ? f.fileName.split('.').last.toLowerCase() : '';
          if (!registrationFileTypes.contains(ext)) {
            throw BackendFailure(BackendIssue.refused, '${f.kind}: only PDF, JPEG or PNG files can be sent.');
          }
          if (f.bytes.length > registrationMaxBytes) {
            throw BackendFailure(BackendIssue.refused, '${f.kind}: the file is larger than 10 MB.');
          }
          final slug = f.kind.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
          final path = '$uid/$stamp-$i-$slug.$ext';
          try {
            await db.storage.from(bucket).uploadBinary(
                  path,
                  f.bytes,
                  fileOptions: FileOptions(contentType: ext == 'pdf' ? 'application/pdf' : ext == 'png' ? 'image/png' : 'image/jpeg'),
                );
          } on StorageException catch (e) {
            throw BackendFailure(
                e.statusCode == '413' ? BackendIssue.refused : BackendIssue.failed,
                e.statusCode == '413' ? '${f.kind}: the file is larger than 10 MB.' : null);
          }
          paths.add(path);
        }

        if (a.type == ApplicantType.guide) {
          final mine = await db.from('guides').select('id').eq('id', uid).maybeSingle();
          if (mine == null) {
            await db.from('guides').insert({
              'id': uid,
              'bio': a.bio,
              'languages': a.languages,
              'specialities': a.specialities,
              'offers_food': a.offersFood,
              'offers_transport': a.offersTransport,
            });
            // The server takes the areas as an edit of the own row, not on the first insert.
            if (a.regions.isNotEmpty) await db.from('guides').update({'regions': a.regions}).eq('id', uid);
          }
        } else {
          final mine = await db.from('service_providers').select('id').eq('id', uid).maybeSingle();
          if (mine == null) {
            await db.from('service_providers').insert({
              'id': uid,
              'business_name': a.businessName,
              'provider_type': a.type.name,
              'region': a.region,
            });
          }
        }

        try {
          final request = {'applicant_id': uid, 'applicant_type': a.type.name, 'submitted_documents': paths};
          if (a.details.isEmpty) {
            await db.from('registration_requests').insert(request);
            return true;
          }
          try {
            await db.from('registration_requests').insert({...request, 'details': a.details});
            return true;
          } on PostgrestException catch (e) {
            // The column comes with migration 20261226184029.
            if (e.code != 'PGRST204' && e.code != '42703') rethrow;
            await db.from('registration_requests').insert(request);
            return false;
          }
        } on PostgrestException catch (e) {
          if (e.code == '23505' || e.message.contains('one_pending_request_per_person')) {
            throw const BackendFailure(BackendIssue.refused, 'You already have an application waiting for review.');
          }
          rethrow;
        }
      }, limit: registrationSendLimit);

  @override
  Future<RegistrationStatus?> latest() => Backend.asUser((db) async {
        final row = await db
            .from('registration_requests')
            .select('status, rejection_reason, submission_date, applicant_type')
            .eq('applicant_id', db.auth.currentUser!.id)
            .order('submission_date', ascending: false)
            .limit(1)
            .maybeSingle();
        if (row == null) return null;
        final state = switch (row['status']) {
          'approved' => RegistrationState.approved,
          'rejected' => RegistrationState.rejected,
          _ => RegistrationState.pending,
        };
        return RegistrationStatus(
          state,
          reason: row['rejection_reason'] as String?,
          type: ApplicantType.values.where((t) => t.name == row['applicant_type']).firstOrNull,
        );
      });
}
