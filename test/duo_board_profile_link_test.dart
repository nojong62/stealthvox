import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/lobby_master.dart';

void main() {
  test('public board link queues only one board open without a room ID', () async {
    final initialSignal = AppsFlyerManager.duoBoardSignal.value;
    expect(await AppsFlyerManager.handleDuoDeepLink({
      'deep_link_value': 'unrelated',
    }), isFalse);
    expect(await AppsFlyerManager.handleDuoDeepLink({
      'deepLink': {'deep_link_value': 'duo_board'},
    }), isTrue);
    expect(AppsFlyerManager.hasPendingDuoBoard, isTrue);
    expect(AppsFlyerManager.duoBoardSignal.value, initialSignal + 1);
    expect(AppsFlyerManager.consumeDuoBoardLink(), isTrue);
    expect(await AppsFlyerManager.handleDuoDeepLink({
      'deep_link_value': 'duo_board',
    }), isTrue);
    expect(AppsFlyerManager.hasPendingDuoBoard, isFalse);
    expect(AppsFlyerManager.duoBoardSignal.value, initialSignal + 1);
    expect(AppsFlyerManager.consumeDuoBoardLink(), isFalse);
  });
}
