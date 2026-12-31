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
    expect(find.byIcon(Icons.eco_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.eco_rounded));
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
