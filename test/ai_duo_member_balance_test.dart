import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/ai_duo_member_balance.dart';

void main() {
  Future<int?> read(Object? value, {String? uid = 'a'}) =>
      loadAiDuoMemberBalance(ownerUid: 'a',
          fetchFromServer: () async => value, currentUid: () => uid);
  test('fresh positive balances and legitimate zero are distinct from failure', () async {
    expect(await read(600), 600);
    expect(await read(0), 0);
    expect(await read(null), isNull);
    expect(await read('600'), isNull);
    expect(await read(-3), isNull);
  });
  test('late results from a previous account are discarded', () async {
    expect(await read(600, uid: 'b'), isNull);
    expect(await read(600, uid: null), isNull);
  });
  test('failed server read cannot start a call', () async {
    expect(await loadAiDuoMemberBalance(ownerUid: 'a',
      currentUid: () => 'a', fetchFromServer: () async => throw StateError('failed')),
      isNull);
  });
}
