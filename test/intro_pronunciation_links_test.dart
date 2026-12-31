import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/intro_pronunciation_links.dart';

void main() {
  testWidgets('alternates the visible label and opens the matching site',
      (tester) async {
    final opened = <Uri>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
      child: SizedBox(
          width: 280,
          child: IntroPronunciationLinks(
            languageCode: 'ko',
            openLink: (uri) async {
              opened.add(uri);
              return true;
            },
          )),
    ))));
    expect(find.text('무료 영어 발음 연습'), findsOneWidget);
    expect(find.text('무료 한글 발음 연습'), findsNothing);
    final card = find.widgetWithText(TextButton, '무료 영어 발음 연습');
    final button = tester.widget<TextButton>(card);
    final shape = button.style?.shape?.resolve({}) as RoundedRectangleBorder;
    expect(shape.borderRadius,
        const BorderRadius.all(Radius.circular(13)));
    expect(button.style?.minimumSize?.resolve({}), const Size(0, 42));
    await tester.tap(card);
    await tester.pump();
    expect(opened.single, Uri.parse(IntroPronunciationLinks.englishUrl));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('무료 한글 발음 연습'), findsOneWidget);
    expect(find.text('무료 영어 발음 연습'), findsNothing);
    await tester.tap(find.text('무료 한글 발음 연습'));
    await tester.pump();
    expect(opened.last, Uri.parse(IntroPronunciationLinks.koreanUrl));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('무료 영어 발음 연습'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('floating card moves vertically and respects reduced motion',
      (tester) async {
    final animation = AnimationController(vsync: tester);
    addTearDown(animation.dispose);
    Widget page(bool reduceMotion) => MaterialApp(
      home: Scaffold(body: Builder(builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Center(child: IntroPronunciationFloat(
          animation: animation,
          child: const IntroPronunciationLinks(languageCode: 'ko'),
        )),
      ))),
    );
    await tester.pumpWidget(page(false));
    final card = find.byType(TextButton);
    final origin = tester.getCenter(card);
    animation.value = 0.25;
    await tester.pump();
    expect(tester.getCenter(card), origin.translate(0, -3));
    animation.value = 0.75;
    await tester.pump();
    expect(tester.getCenter(card), origin.translate(0, 3));
    await tester.pumpWidget(page(true));
    await tester.pump();
    expect(tester.getCenter(card), origin);
    animation.value = 0.25;
    await tester.pump();
    expect(tester.getCenter(card), origin);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pressing across the switch never opens the other language',
      (tester) async {
    final opened = <Uri>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
      child: IntroPronunciationLinks(
          languageCode: 'ko',
          openLink: (uri) async {
            opened.add(uri);
            return true;
          }),
    ))));
    await tester.pump(const Duration(milliseconds: 3900));
    final gesture =
        await tester.startGesture(tester.getCenter(find.byType(TextButton)));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('무료 영어 발음 연습'), findsOneWidget);
    await gesture.up();
    await tester.pump();
    expect(opened.single, Uri.parse(IntroPronunciationLinks.englishUrl));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unsupported language falls back and narrow windows fit',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Center(
      child: SizedBox(
          width: 190, child: IntroPronunciationLinks(languageCode: 'xx')),
    ))));
    expect(find.text('Free English pronunciation practice'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Free Korean pronunciation practice'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
