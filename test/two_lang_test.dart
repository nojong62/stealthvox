import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/step2_native_render.dart';

// 서클톡·시나리오톡 기본 모드에서 배울 언어가 섞인 유저 줄을 가려내는 규칙.
void main() {
  bool mixes(String text) => textMixesTarget(text, 'Korean', 'English');

  test('a line spoken in the learning language is detected', () {
    expect(mixes('I want to talk about my weekend plans.'), isTrue);
  });

  test('a mixed line is detected', () {
    expect(mixes('주말에 go hiking 하려고요'), isTrue);
  });

  test('a plain conversation-language line is left alone', () {
    expect(mixes('주말에 등산을 가려고요.'), isFalse);
  });

  test('a single brand or abbreviation does not count', () {
    expect(mixes('iPhone 새로 샀어요'), isFalse);
    expect(mixes('Wi-Fi 비밀번호 알려 주세요'), isFalse);
  });

  test('same script pairs cannot be told apart', () {
    expect(textMixesTarget('Hola amigo mio', 'English', 'Spanish'), isFalse);
  });

  test('a Korean learner of English is the reverse direction too', () {
    expect(textMixesTarget('안녕하세요 반가워요', 'English', 'Korean'), isTrue);
  });
}
