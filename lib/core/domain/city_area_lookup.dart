import 'entities/french_commune.dart';

/// Port used by discovery to resolve a city and list its peer communes.
///
/// Implemented by `CityCatalogRepository` (geo API + bundled launch-area
/// lists for offline). Keeps `CityAgglomerationExpander` free of HTTP,
/// SharedPreferences and other infrastructure.
abstract interface class CityAreaLookup {
  /// Best commune for [name] (prefers [preferDepartment] for homonyms), or
  /// null when unknown / offline without a bundled match.
  Future<FrenchCommune?> resolveByName(String name, {String? preferDepartment});

  /// Every commune name of a département (e.g. "90").
  Future<List<String>> communeNamesForDepartment(String departmentCode);

  /// Every commune name of an intercommunalité (EPCI SIREN).
  Future<List<String>> communeNamesForEpci(String epciCode);
}
