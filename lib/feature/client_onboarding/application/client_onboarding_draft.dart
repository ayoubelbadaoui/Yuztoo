import '../../../core/domain/entities/french_commune.dart';

/// What the client already entered in onboarding, saved on the device so an
/// app kill / phone restart mid-onboarding resumes at the same step instead
/// of starting over at « Bienvenue ». Cleared once onboarding is saved.
class ClientOnboardingDraft {
  const ClientOnboardingDraft({
    required this.step,
    this.firstName = '',
    this.lastName = '',
    this.dateOfBirth,
    this.city,
    this.commune,
    this.localImagePath,
  });

  final int step;
  final String firstName;
  final String lastName;
  final DateTime? dateOfBirth;
  final String? city;
  final FrenchCommune? commune;
  final String? localImagePath;

  bool get hasName =>
      firstName.trim().isNotEmpty && lastName.trim().isNotEmpty;

  /// Step to resume at: never past the name step without a name (the last
  /// step needs one to save), never beyond [lastStep].
  int resumeStep(int lastStep) {
    final clamped = step.clamp(0, lastStep);
    if (clamped > 1 && !hasName) return 1;
    return clamped;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'v': 1,
        'step': step,
        'first_name': firstName,
        'last_name': lastName,
        if (dateOfBirth != null) 'dob': dateOfBirth!.toIso8601String(),
        if (city != null) 'city': city,
        if (commune != null) 'commune': commune!.toFirestore(),
        if (localImagePath != null) 'image': localImagePath,
      };

  static ClientOnboardingDraft? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final step = raw['step'];
    if (step is! int) return null;
    String str(String k) => raw[k] is String ? raw[k] as String : '';
    final dob = DateTime.tryParse(str('dob'));
    final city = str('city').trim();
    final communeRaw = raw['commune'];
    final commune = communeRaw is Map
        ? FrenchCommune.fromFirestore(Map<String, dynamic>.from(communeRaw))
        : null;
    final image = str('image').trim();
    return ClientOnboardingDraft(
      step: step,
      firstName: str('first_name'),
      lastName: str('last_name'),
      dateOfBirth: dob,
      city: city.isEmpty ? null : city,
      commune: (commune != null && commune.name.isNotEmpty) ? commune : null,
      localImagePath: image.isEmpty ? null : image,
    );
  }
}

/// Device storage for the client draft, one per account. Injected through
/// `clientOnboardingDraftStoreProvider`; the SharedPreferences adapter lives
/// in `client_onboarding/infrastructure`. Never throws: unreadable or corrupt
/// data loads as null, failed writes are dropped.
abstract interface class ClientOnboardingDraftStore {
  Future<ClientOnboardingDraft?> load(String uid);
  Future<void> save(String uid, ClientOnboardingDraft draft);
  Future<void> clear(String uid);
}
