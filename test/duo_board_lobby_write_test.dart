import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_board_service.dart';

void main() {
  test('the Lobby write request opens a host composer once', () {
    expect(DuoGuestHostLaunch.pending, isFalse);
    DuoGuestHostLaunch.request(origin: DuoBoardWriteOrigin.lobby);
    expect(DuoGuestHostLaunch.pending, isTrue);
    expect(DuoGuestHostLaunch.consume(), DuoBoardWriteOrigin.lobby);
    expect(DuoGuestHostLaunch.consume(), isNull);
  });

  test('Intro writing keeps its independent return path', () {
    DuoGuestHostLaunch.request();
    expect(DuoGuestHostLaunch.consume(), DuoBoardWriteOrigin.intro);
    expect(DuoGuestHostLaunch.pending, isFalse);
  });
}