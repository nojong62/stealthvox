import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stealth_vox/custom_code/widgets/lobby_master.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the profile link Play referrer opens the board once with no room',
      () async {
    SharedPreferences.setMockInitialValues({});
    const landingButton = 'intent://duo-board#Intent;scheme=stealthvox;'
        'package=com.aienglishpractice.stealthvox;S.browser_fallback_url='
        'https%3A%2F%2Fplay.google.com%2Fstore%2Fapps%2Fdetails%3F'
        'id%3Dcom.aienglishpractice.stealthvox%26referrer%3D'
        'deep_link_value%253Dduo_board;end';
    final playUrl = Uri.parse(Uri.decodeComponent(
        landingButton.split('S.browser_fallback_url=').last.split(';').first));
    final referrer = playUrl.queryParameters['referrer'];
    expect(referrer, 'deep_link_value=duo_board');

    final initialSignal = AppsFlyerManager.duoBoardSignal.value;
    expect(
        await AppsFlyerManager.applyPlayInstallInviteReferrer(null), isFalse);
    expect(
        await AppsFlyerManager.applyPlayInstallInviteReferrer(
            'utm_source=google-play'),
        isFalse);
    expect(await AppsFlyerManager.applyPlayInstallInviteReferrer(referrer),
        isTrue);
    expect(AppsFlyerManager.consumeDuoBoardLink(), isTrue);
    expect(await AppsFlyerManager.applyPlayInstallInviteReferrer(referrer),
        isFalse);
    expect(
        await AppsFlyerManager.handleDuoDeepLink({
          'deepLink': {'deep_link_value': 'duo_board'},
        }),
        isTrue);
    expect(AppsFlyerManager.consumeDuoBoardLink(), isFalse);
    expect(AppsFlyerManager.duoBoardSignal.value, initialSignal);
  });
}
