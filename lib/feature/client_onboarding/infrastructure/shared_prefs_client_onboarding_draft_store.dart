import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../application/client_onboarding_draft.dart';

bool _defaultFileExists(String path) => File(path).existsSync();

/// SharedPreferences storage, one draft per account (key
/// `client_onboarding_draft_<uid>`, JSON v1 — unchanged from before W07).
class SharedPrefsClientOnboardingDraftStore implements ClientOnboardingDraftStore {
  const SharedPrefsClientOnboardingDraftStore({
    bool Function(String path) fileExists = _defaultFileExists,
  }) : _exists = fileExists;

  final bool Function(String path) _exists;

  static String keyFor(String uid) => 'client_onboarding_draft_$uid';

  @override
  Future<ClientOnboardingDraft?> load(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(uid));
      if (raw == null) return null;
      final draft = ClientOnboardingDraft.fromJson(jsonDecode(raw));
      if (draft == null) return null;
      // A picked photo lives in a temp/cache file the OS may have purged.
      final image = draft.localImagePath;
      if (image != null && !_exists(image)) {
        return ClientOnboardingDraft(
          step: draft.step,
          firstName: draft.firstName,
          lastName: draft.lastName,
          dateOfBirth: draft.dateOfBirth,
          city: draft.city,
          commune: draft.commune,
        );
      }
      return draft;
    } catch (_) {
      return null; // corrupt / unreadable: start fresh
    }
  }

  @override
  Future<void> save(String uid, ClientOnboardingDraft draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyFor(uid), jsonEncode(draft.toJson()));
    } catch (_) {}
  }

  @override
  Future<void> clear(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyFor(uid));
    } catch (_) {}
  }
}
