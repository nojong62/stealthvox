import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/intro_faq_copy.dart';

void main() {
  test('Korean FAQ refers to free trial rather than the old label', () {
    final all =
        IntroFaqCopy.forLanguageCode('ko').items.expand((e) => e).join(' ');
    expect(all, contains('[무료 체험]'));
    expect(all, isNot(contains('맛보기')));
  });

  test('Korean Duo FAQ uses only remaining time for each charge', () {
    final answer = IntroFaqCopy.forLanguageCode('ko')
        .items
        .singleWhere((item) => item.first == '다른 언어를 쓰는 친구와도 대화할 수 있나요?')[1];
    expect(answer, contains('회원 여부와 상관없이'));
    expect(answer, contains('각자의 잔여시간에서 절반씩 차감'));
    expect(answer, contains('그 사람의 잔여시간에서 전부 차감'));
    expect(answer, isNot(contains('상대가 비회원이면')));
  });

  test('English Duo FAQ uses only remaining time for each charge', () {
    final answer = IntroFaqCopy.forLanguageCode('en').items.singleWhere(
        (item) =>
            item.first ==
            'Can I talk with a friend who speaks another language?')[1];
    expect(answer, contains('they split the cost equally'));
    expect(answer, contains('the full cost is deducted from that person'));
    expect(answer, isNot(contains('the inviting member pays for both')));
  });
}
