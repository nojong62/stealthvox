import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_board_intro_notice.dart';

void main() {
  test('Korean intro names the board and displays the four steps', () {
    final copy = DuoBoardGuidePageCopy.forLanguageCode('ko');
    expect(copy['headline'], '듀오 초대 게시판');
    expect(copy['step1Title'], '회원 초대글 둘러보기');
    expect(copy['step1Body'], '회원들이 대화하고 싶은 주제를 올립니다.');
    expect(copy['step2Title'], '참여 요청 보내기');
    expect(copy['step2Body'], '원하는 주제를 골라 글을 올린 회원에게 참여를 요청하세요.');
    expect(copy['step3Title'], '대화 언어가 같으면 직접 통화');
    expect(copy['step3Body'], isNotEmpty);
    expect(copy['step4Body'], contains('여러 방식으로 연습'));
    expect(copy.containsKey('step5Title'), isFalse);
  });
}
