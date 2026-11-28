// W06 — CityAgglomerationExpander now depends on the CityAreaLookup port; a
// pure in-memory fake (no HTTP, no SharedPreferences) drives it.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/city_area_lookup.dart';
import 'package:flutter_yuztoo/core/domain/entities/french_commune.dart';
import 'package:flutter_yuztoo/feature/discovery/domain/city_agglomeration_expander.dart';

class _Lookup implements CityAreaLookup {
  _Lookup({this.offline = false});
  final bool offline;
  final calls = <String>[];

  @override
  Future<FrenchCommune?> resolveByName(String name,
      {String? preferDepartment}) async {
    calls.add('resolve:$name');
    if (offline) throw Exception('offline');
    return switch (name) {
      'Héricourt' => const FrenchCommune(
          name: 'Héricourt', departmentCode: '70', epciCode: 'cc-hericourt'),
      _ => null,
    };
  }

  @override
  Future<List<String>> communeNamesForDepartment(String code) async {
    if (offline) throw Exception('offline');
    return const [];
  }

  @override
  Future<List<String>> communeNamesForEpci(String code) async {
    calls.add('epci:$code');
    if (offline) throw Exception('offline');
    return code == 'cc-hericourt' ? const ['Héricourt', 'Brevilliers'] : const [];
  }
}

void main() {
  test('W06-C9 port: EPCI peers come from the lookup, originals first', () async {
    final lookup = _Lookup();
    final area = await CityAgglomerationExpander(catalog: lookup)
        .expandArea(['Héricourt']);
    expect(area.names, ['Héricourt', 'Brevilliers']);
    expect(lookup.calls, ['resolve:Héricourt', 'epci:cc-hericourt']);
  });

  test('W06-C10 offline lookup: the original label is always kept', () async {
    final area = await CityAgglomerationExpander(catalog: _Lookup(offline: true))
        .expandArea(['Héricourt']);
    expect(area.names, ['Héricourt']);
  });

  test('W06-C11 same-name commune in another département is not allowed',
      () async {
    final area = await CityAgglomerationExpander(catalog: _Lookup())
        .expandArea(['Héricourt'], knownMetadata: const {
      'Héricourt': FrenchCommune(
          name: 'Héricourt', departmentCode: '70', epciCode: 'cc-hericourt'),
    });
    expect(
        area.allowsShop(
            city: 'Héricourt',
            commune: const FrenchCommune(name: 'Héricourt', departmentCode: '70')),
        isTrue);
    expect(
        area.allowsShop(
            city: 'Héricourt',
            commune: const FrenchCommune(name: 'Héricourt', departmentCode: '62')),
        isFalse);
  });
}
