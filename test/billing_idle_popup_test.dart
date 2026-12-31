import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/app_state.dart';
import 'package:stealth_vox/custom_code/actions/billing_idle_mixin.dart';
import 'package:stealth_vox/custom_code/actions/billing_ticker.dart';
import 'package:stealth_vox/custom_code/services/billing_session_client.dart';

class _Room extends StatefulWidget {
  const _Room({super.key, this.paid = true});
  final bool paid;
  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState extends State<_Room> with BillingIdleMixin<_Room> {
  final busy = ValueNotifier<bool>(false);
  bool speech = false;
  @override
  String get billingModeName => 'history';
  @override
  bool get isBillingEnabled => widget.paid;
  @override
  bool get isBillingBusy => speech;
  @override
  void initState() {
    super.initState();
    startBillingRoom();
  }

  @override
  void dispose() {
    clearBillingIdle();
    busy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Column(children: [
        TextButton(
            onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                      content: ValueListenableBuilder<bool>(
                    valueListenable: busy,
                    builder: (_, working, __) => BillingIdlePopupWork(
                      busy: working,
                      child: TextButton(
                          onPressed: () {},
                          child: const Text('popup activity')),
                    ),
                  )),
                ),
            child: const Text('popup')),
        TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('other page')),
                )),
            child: const Text('page')),
      ]));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ticker = BillingTicker.instance;
  setUp(() {
    ticker.debugReset();
    BillingTicker.debugUidProvider = () => null;
    BillingServerFlag.debugOverride = false;
    ticker.appInForeground.value = true;
    FFAppState().remainingTimeLoaded = true;
    FFAppState().remainingTime = 9999;
  });
  tearDown(() {
    ticker.debugReset();
    BillingTicker.debugUidProvider = null;
    BillingServerFlag.debugOverride = null;
  });

  Future<_RoomState> open(WidgetTester tester, {bool paid = true}) async {
    final key = GlobalKey<_RoomState>();
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [billingIdleRoutes],
      home: _Room(key: key, paid: paid),
    ));
    return key.currentState!;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    ticker.debugReset();
  }

  testWidgets('popup pauses at 60 seconds and resumes by touch',
      (tester) async {
    final room = await open(tester);
    await tester.tap(find.text('popup'));
    await tester.pumpAndSettle();
    expect(room.isBillingIdlePaused, isFalse);
    await tester.pump(const Duration(seconds: 59));
    expect(room.isBillingIdlePaused, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(room.isBillingIdlePaused, isTrue);
    expect(ticker.isPaused, isTrue);
    await tester.tap(find.text('popup activity'));
    await tester.pump();
    expect(room.isBillingIdlePaused, isFalse);
    expect(ticker.isPaused, isFalse);
    await close(tester);
  });

  testWidgets('recording or playback in a popup protects the full duration',
      (tester) async {
    final room = await open(tester);
    await tester.tap(find.text('popup'));
    await tester.pumpAndSettle();
    room.busy.value = true;
    await tester.pump();
    await tester.pump(const Duration(seconds: 80));
    expect(room.isBillingIdlePaused, isFalse);
    room.busy.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 60));
    expect(room.isBillingIdlePaused, isTrue);
    await close(tester);
  });

  testWidgets('speech without a tap resumes an idle room', (tester) async {
    final room = await open(tester);
    await tester.pump(const Duration(seconds: 60));
    expect(room.isBillingIdlePaused, isTrue);
    room.speech = true;
    await tester.pump(const Duration(seconds: 1));
    expect(room.isBillingIdlePaused, isFalse);
    expect(ticker.isPaused, isFalse);
    await tester.pump(const Duration(seconds: 80));
    expect(room.isBillingIdlePaused, isFalse);
    await close(tester);
  });

  testWidgets('covered page and free participant never control a paid timer',
      (tester) async {
    final room = await open(tester);
    await tester.tap(find.text('page'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 90));
    expect(room.isBillingIdlePaused, isFalse);
    await close(tester);
    final free = await open(tester, paid: false);
    await tester.tap(find.text('popup'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 90));
    expect(free.isBillingIdlePaused, isFalse);
    expect(ticker.isPaused, isTrue);
    await close(tester);
  });
}
