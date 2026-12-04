import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stealth_vox/custom_code/actions/billing_ticker.dart';

// 잔액 소진 때 화면을 걷어내는 `dismissRoutesAbove`.
// 1.0.271에서 라우터가 이미 버린 화면까지 닫다가 RangeError가 났다.
void main() {
  final contexts = <String, BuildContext>{};

  Future<GoRouter> start(WidgetTester tester, String initial) async {
    contexts.clear();
    GoRoute screen(String path) => GoRoute(
          path: path,
          builder: (_, __) => Builder(builder: (context) {
            contexts[path] = context;
            return Scaffold(body: Text('screen $path'));
          }),
        );
    final router = GoRouter(
      initialLocation: initial,
      routes: [screen('/room'), screen('/top'), screen('/store')],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('다이얼로그와 바텀시트는 걷어낸다', (tester) async {
    await start(tester, '/room');
    final room = contexts['/room']!;
    showModalBottomSheet<void>(
        context: room, builder: (_) => const Text('sheet'));
    await tester.pumpAndSettle();
    showDialog<void>(context: room, builder: (_) => const Text('dialog'));
    await tester.pumpAndSettle();

    dismissRoutesAbove(room);
    await tester.pumpAndSettle();

    expect(find.text('sheet'), findsNothing);
    expect(find.text('dialog'), findsNothing);
    expect(find.text('screen /room'), findsOneWidget);
  });

  testWidgets('위에 push한 화면도 예전처럼 걷어낸다', (tester) async {
    final router = await start(tester, '/room');
    router.push('/top');
    await tester.pumpAndSettle();

    dismissRoutesAbove(contexts['/room']!);
    await tester.pumpAndSettle();

    expect(find.text('screen /top'), findsNothing);
    expect(find.text('screen /room'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.matches, hasLength(1));
  });

  testWidgets('라우터가 이미 바꾼 화면은 닫지 않는다', (tester) async {
    final router = await start(tester, '/room');
    router.push('/top');
    await tester.pumpAndSettle();
    // 라우터 목록은 바로 바뀌지만 화면은 다음 프레임에야 바뀐다.
    router.pushReplacement('/store');

    dismissRoutesAbove(contexts['/room']!);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('screen /store'), findsOneWidget);
  });

  testWidgets('이미 나가는 중인 방에서는 아무것도 닫지 않는다', (tester) async {
    final router = await start(tester, '/room');
    final room = contexts['/room']!;
    router.go('/store');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(room.mounted, isTrue, reason: '전환 중이라 아직 살아 있어야 한다');

    dismissRoutesAbove(room);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('screen /store'), findsOneWidget);
  });
}
