// Release-cleanup STAT-1: « Nouveaux ce mois » / « Passages ce mois » come
// from merchant counters that are only reset by the next event of a new
// month. A count stamped with another month is that month's figure — this
// month's is 0 (prod 2026-11-30: 4 stores showed October as « ce mois »).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/dto/merchant_dto.dart';

String _ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

void main() {
  final now = DateTime.now();
  final thisMonth = _ym(now);
  final lastMonth = _ym(DateTime(now.year, now.month - 1, 15));

  Future<MerchantDto> read(Map<String, dynamic> counters) async {
    final db = FakeFirebaseFirestore();
    await db.collection('merchants').doc('m1').set({
      'name': 'Shop', 'owner_uid': 'm1', 'email': '', 'phone': '', 'city': 'Belfort',
      ...counters,
    });
    return MerchantDto.fromFirestore(await db.collection('merchants').doc('m1').get());
  }

  test('STAT-1 counters stamped with last month read as 0 this month', () async {
    final dto = await read({
      'rappels_monthly_connected_clients': 12,
      'rappels_monthly_connected_ym': lastMonth,
      'rappels_monthly_validated_passages': 30,
      'rappels_monthly_validated_ym': lastMonth,
    });
    expect(dto.rappelsMonthlyConnectedClients, 0);
    expect(dto.rappelsMonthlyValidatedPassages, 0);
  });

  test('control: counters stamped with this month keep their value', () async {
    final dto = await read({
      'rappels_monthly_connected_clients': 12,
      'rappels_monthly_connected_ym': thisMonth,
      'rappels_monthly_validated_passages': 30,
      'rappels_monthly_validated_ym': thisMonth,
    });
    expect(dto.rappelsMonthlyConnectedClients, 12);
    expect(dto.rappelsMonthlyValidatedPassages, 30);
  });
}
