import '/custom_code/services/system_ui_language.dart';
import '/custom_code/widgets/sv_design.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data' show BytesBuilder;
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:record/record.dart';
import '../services/pcm_audio_utils.dart';
import '../services/practice_volume.dart';
import '../services/practice_ui_copy.dart';
import '../services/english_phoneme_guide.dart';
import '../actions/billing_ticker.dart';
import '../actions/billing_idle_mixin.dart';

class PracticeTarget {
  const PracticeTarget(this.text, this.load,
      {this.reading,
      this.isLetter = false,
      this.valid,
      this.locale = "en-US",
      this.enableProsody = false,
      this.allowAssessment = true});
  final String text;
  final Future<Uint8List?> Function() load;
  final String? reading;
  final bool isLetter;
  Map<String, dynamic> get assessmentFields => {
        'reference': text,
        'locale': locale,
        'prosody': enableProsody && locale == 'en-US',
        'letter': isLetter,
      };
  final String locale;
  final bool enableProsody;
  final bool allowAssessment;
  final bool Function()? valid;
}

Future<Uint8List> _asset(String id, String directory) async {
  final data = await rootBundle.load('assets/$directory/$id.mp3');
  return Uint8List.sublistView(data);
}

Future<void> openPronunciation(BuildContext context) async {
  final ticker = BillingTicker.instance;
  try {
    final paused = await ticker.beginFreePractice();
    if (!context.mounted) return;
    if (!paused) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(practiceUi(context, 'pauseError'))));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const PronunciationList(),
    ));
  } finally {
    // Intro and mode chooser are themselves free; never restart a paid room.
    ticker.endFreePractice();
  }
}

/// Self-study tool: intentionally distinct from real-time conversation cards.
class PronunciationEntryCard extends StatelessWidget {
  const PronunciationEntryCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 14),
      child: Material(
        key: const ValueKey('pronunciation-entry-card'),
        color: Sv.hero,
        shape: const RoundedRectangleBorder(borderRadius: Sv.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(builder: (context, box) {
            final inset = SvResponsive.inset(context, box.maxWidth, 18);
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: inset, vertical: 16),
              child: Row(children: [
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SvAdaptiveText('Pronunciation Practice',
                        preferredLines: 2,
                        minFontSize: 16,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            height: 1.3)),
                    const SizedBox(height: 6),
                    Text(practiceUi(context, 'languages'),
                        style: const TextStyle(
                            color: Color(0xFFBDEBE0),
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ],
                )),
                const SizedBox(width: 10),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: Sv.teal.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.graphic_eq,
                      color: Color(0xFFBDEBE0), size: 26),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    color: Colors.white, size: 22),
              ]),
            );
          }),
        ),
      ),
    );
  }
}

class PronunciationList extends StatefulWidget {
  const PronunciationList({super.key});
  @override
  State<PronunciationList> createState() => _PronunciationListState();
}

bool _isPracticeMember() {
  try {
    final user = FirebaseAuth.instance.currentUser;
    return user != null && !user.isAnonymous;
  } catch (_) {
    return false;
  }
}

/// Free practice reflects assessment only; Study Room reflects its existing timer.
class PracticeBillingDot extends StatelessWidget {
  const PracticeBillingDot({
    super.key,
    required this.assessing,
    this.lightSurface = false,
    this.study = false,
  });

  final bool assessing, lightSurface, study;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    if (study && !assessing) {
      return ValueListenableBuilder<int>(
        valueListenable: BillingTicker.instance.billingState,
        builder: (context, state, _) => _dot(context, state == 2),
      );
    }
    return _dot(context, assessing);
  }

  Widget _dot(BuildContext context, bool active) => Tooltip(
        message: practiceUi(
            context,
            assessing
                ? 'processing'
                : study
                    ? 'studyBilling'
                    : 'free'),
        child: !active && lightSurface
            ? Container(
                key: const ValueKey('practice-billing-off'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.transparent,
                  border: Border.all(color: const Color(0xFF34D399), width: 2),
                ),
              )
            : CustomPaint(
                size: const Size(14, 14),
                painter: BillingDotPainter(active ? 2 : 0),
              ),
      );
}

class _PronunciationListState extends State<PronunciationList> {
  bool korean = false;
  String get directory => korean ? 'pronunciation_ko' : 'pronunciation';
  late Future<List<String>> catalog = _loadCatalog();

  Future<List<String>> _loadCatalog({bool cache = true}) => Future.wait([
        rootBundle.loadString('assets/$directory/catalog.json', cache: cache),
        if (korean)
          rootBundle.loadString('assets/$directory/labels.json', cache: cache),
      ]);

  void _select(bool value) {
    if (korean == value) return;
    setState(() {
      korean = value;
      catalog = _loadCatalog();
    });
  }

  String _hangulLabel(BuildContext context) {
    const labels = {
      'ko': '한글',
      'en': 'Hangul',
      'ja': 'ハングル',
      'zh': '韩文字母',
      'es': 'Hangul',
      'fr': 'Hangul',
      'de': 'Hangul',
      'hi': 'हंगुल',
      'ru': 'Хангыль',
      'pt': 'Hangul',
      'it': 'Hangul',
      'nl': 'Hangul',
    };
    return labels[appUiLanguageCode()] ?? 'Hangul';
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        key: ValueKey(korean),
        length: 3,
        child: Scaffold(
          backgroundColor: Sv.canvas,
          appBar: AppBar(
            title: Text(practiceUi(context, 'title'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            backgroundColor: Sv.canvas,
            foregroundColor: Sv.ink,
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 18),
                child: PracticeBillingDot(assessing: false),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(102),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                  child: Row(children: [
                    for (final value in [false, true])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Center(
                              child: Text(value ? '한국어' : 'English',
                                  style: TextStyle(
                                      color: korean == value
                                          ? Colors.white
                                          : Sv.muted,
                                      fontWeight: FontWeight.w700)),
                            ),
                            selected: korean == value,
                            showCheckmark: false,
                            selectedColor: Sv.purple,
                            backgroundColor: Colors.white,
                            side: BorderSide.none,
                            onSelected: (_) => _select(value),
                          ),
                        ),
                      ),
                  ]),
                ),
                TabBar(
                  labelColor: Sv.purple,
                  unselectedLabelColor: Sv.muted,
                  indicatorColor: Sv.purple,
                  tabs: [
                    for (final key in ['letters', 'words', 'sentences'])
                      Tab(
                          text: key == 'letters' && korean
                              ? _hangulLabel(context)
                              : practiceUi(context, key))
                  ],
                ),
              ]),
            ),
          ),
          body: FutureBuilder<List<String>>(
            future: catalog,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                    child: TextButton(
                        onPressed: () => setState(() {
                              catalog = _loadCatalog(cache: false);
                            }),
                        child: Text(practiceUi(context, 'reload'))));
              }
              if (snapshot.connectionState != ConnectionState.done ||
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = (jsonDecode(snapshot.data![0]) as List)
                  .cast<Map<String, dynamic>>();
              final groupLabels = korean
                  ? (jsonDecode(snapshot.data![1]) as Map)['groups'] as Map
                  : const {};
              final language = appUiLanguageCode();
              final labels =
                  (groupLabels[language] ?? groupLabels['en'] ?? {}) as Map;
              final assetDirectory = directory;
              final locale = korean ? 'ko-KR' : 'en-US';
              return TabBarView(
                  children: ['letter', 'word', 'sentence'].map((kind) {
                final items = rows.where((row) => row['kind'] == kind).toList();
                return ListView.builder(
                    key: PageStorageKey('$locale-$kind'),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final row = items[i];
                      final group = row['group'];
                      final heading = korean &&
                          group != null &&
                          (i == 0 || items[i - 1]['group'] != group);
                      final target = PracticeTarget(
                          row['text'], () => _asset(row['id'], assetDirectory),
                          locale: locale,
                          enableProsody: !korean && kind != 'letter',
                          isLetter: !korean && kind == 'letter',
                          reading: row['reading']);
                      final card = Card(
                        margin: const EdgeInsets.only(bottom: 7),
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Sv.line)),
                        child: ListTile(
                          leading: SizedBox(
                            width: 40,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text('${i + 1}',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                      color: Sv.muted,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                          title: Text(target.text,
                              style: const TextStyle(
                                  color: Sv.ink, fontWeight: FontWeight.w700)),
                          onTap: () => showPractice(context, [target]),
                          trailing:
                              const Icon(Icons.chevron_right, color: Sv.muted),
                        ),
                      );
                      return heading
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(6, 10, 6, 8),
                                  child: Text(labels[group] ?? group,
                                      style: const TextStyle(
                                          color: Sv.teal,
                                          fontWeight: FontWeight.w700)),
                                ),
                                card,
                              ],
                            )
                          : card;
                    });
              }).toList());
            },
          ),
        ),
      );
}

Future<void> showPractice(BuildContext context, List<PracticeTarget> targets,
    {bool study = false, bool evaluate = false, Listenable? revoked}) async {
  await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .86),
            child: Material(
              color: Sv.canvas,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              clipBehavior: Clip.antiAlias,
              child: _Sheet(targets, study, evaluate, revoked),
            ),
          ));
}

/// Shows only scores provided by Azure; an unavailable score is not zero.
class PracticeScoreBreakdown extends StatelessWidget {
  const PracticeScoreBreakdown({super.key, required this.scores});

  final Map<String, dynamic> scores;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final key in ['accuracy', 'fluency', 'completeness', 'prosody'])
          if (scores[key] is num && (scores[key] as num).isFinite)
            Text(
              '${practiceUi(context, key)} ${(scores[key] as num).toStringAsFixed(1)}',
              style: const TextStyle(
                color: Color(0xFF4FD0BD),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
      ],
    );
  }
}

/// Exact sound-level results returned by Azure, not inferred corrections.
class PracticePhonemeBreakdown extends StatelessWidget {
  const PracticePhonemeBreakdown(
      {super.key,
      required this.scores,
      this.locale = "en-US",
      this.study = false,
      this.allowGuides = true});
  final Map<String, dynamic> scores;
  final String locale;
  final bool study, allowGuides;

  EnglishPhonemeGuide? _guide(Map ph) =>
      allowGuides && locale == "en-US" && ph["phoneme"] is String
          ? englishPhonemeGuide(ph["phoneme"] as String)
          : null;

  String _soundLabel(BuildContext context, Map ph, int index) {
    final sound = ph['phoneme'];
    if (sound is String && sound.trim().isNotEmpty) return '/$sound/';
    final position = ph['position'];
    return practiceUi(context, 'soundPosition').replaceAll('{n}',
        (position is int && position > 0 ? position : index + 1).toString());
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    final rows = <({String word, List<Map> phonemes})>[];
    final words = scores['words'];
    if (words is List) {
      for (final item in words.whereType<Map>()) {
        final name = item['word'];
        final phones = item['phonemes'];
        if (name is! String || name.isEmpty || phones is! List) continue;
        final measured = phones.whereType<Map>().where((p) {
          final score = p['accuracy'];
          return score is num && score.isFinite && score >= 0 && score <= 100;
        }).toList();
        if (measured.isNotEmpty) rows.add((word: name, phonemes: measured));
      }
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    final unnamed = rows.any((row) => row.phonemes.any((ph) =>
        ph['phoneme'] is! String || (ph['phoneme'] as String).trim().isEmpty));
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(practiceUi(context, 'phonemeAccuracy'),
              style: const TextStyle(
                  color: Sv.ink, fontSize: 14, fontWeight: FontWeight.w700)),
          if (rows.any((row) => row.phonemes.any((ph) => _guide(ph) != null)))
            Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(practiceUi(context, 'tapSoundGuide'),
                    style: const TextStyle(color: Sv.muted, fontSize: 12))),
          if (unnamed) ...[
            const SizedBox(height: 5),
            Text(practiceUi(context, 'unnamedPhonemes'),
                style: const TextStyle(color: Sv.muted, fontSize: 12)),
          ],
          const SizedBox(height: 8),
          for (final row in rows)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Sv.line),
                  borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.word,
                      style: const TextStyle(
                          color: Sv.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                  const SizedBox(height: 7),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (var i = 0; i < row.phonemes.length; i++)
                      _SoundScore(
                        label: _soundLabel(context, row.phonemes[i], i),
                        score: row.phonemes[i]['accuracy'] as num,
                        guide: _guide(row.phonemes[i]),
                        study: study,
                        candidate: row.phonemes[i]['candidatePhoneme'] is String
                            ? row.phonemes[i]['candidatePhoneme'] as String
                            : null,
                      ),
                  ]),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SoundScore extends StatelessWidget {
  const _SoundScore(
      {required this.label,
      required this.score,
      this.candidate,
      this.guide,
      required this.study});
  final bool study;
  final String label;
  final num score;
  final String? candidate;
  final EnglishPhonemeGuide? guide;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFF2F6F5),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: guide == null
              ? null
              : () => showEnglishSoundGuide(context, guide!, study: study),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F6F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(label,
                      style: const TextStyle(
                          color: Sv.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                  if (guide != null)
                    const Padding(
                        padding: EdgeInsets.only(left: 3),
                        child: Icon(Icons.info_outline_rounded,
                            color: Sv.teal, size: 13)),
                ]),
                Text(score.toStringAsFixed(1),
                    style: const TextStyle(
                        color: Sv.teal,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                if (candidate != null &&
                    candidate!.isNotEmpty &&
                    '/$candidate/' != label)
                  Text('${practiceUi(context, 'heardCandidate')} /$candidate/',
                      style: const TextStyle(color: Sv.muted, fontSize: 11)),
              ],
            ),
          ),
        ),
      );
}

Future<void> showEnglishSoundGuide(
    BuildContext context, EnglishPhonemeGuide guide,
    {bool study = false}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Sv.canvas,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('${practiceUi(ctx, 'soundGuide')} /${guide.symbol}/'),
      content: SingleChildScrollView(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(guide.instruction(appUiCodeOf(ctx)),
                  style: const TextStyle(fontSize: 15, height: 1.5)),
              const SizedBox(height: 18),
              Text(practiceUi(ctx, 'focusPractice'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 6),
              for (final example in guide.examples)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                      example.assetId == null
                          ? Icons.text_fields_rounded
                          : Icons.volume_up_outlined,
                      color: Sv.teal),
                  title: Text(example.text),
                  subtitle: example.assetId == null
                      ? Text(practiceUi(ctx, 'noReferenceAudio'))
                      : null,
                  trailing: example.assetId == null
                      ? null
                      : const Icon(Icons.chevron_right),
                  onTap: example.assetId == null
                      ? null
                      : () =>
                          _openEnglishSoundDrill(ctx, example, study: study),
                ),
            ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(practiceUi(ctx, 'close')))
      ],
    ),
  );
}

Future<void> _openEnglishSoundDrill(
    BuildContext context, EnglishSoundExample example,
    {bool study = false}) async {
  final id = example.assetId;
  if (id == null) return;
  final ticker = BillingTicker.instance;
  try {
    if (!study) {
      final paused = await ticker.beginFreePractice();
      if (!context.mounted) return;
      if (!paused) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(practiceUi(context, 'pauseError'))));
        return;
      }
    }
    await showPractice(
        context,
        [
          PracticeTarget(example.text, () => _asset(id, 'pronunciation'),
              allowAssessment: false)
        ],
        study: study);
  } finally {
    if (!study) ticker.endFreePractice();
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet(this.targets, this.study, this.evaluate, this.revoked);
  final List<PracticeTarget> targets;
  final bool study, evaluate;
  final Listenable? revoked;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late PracticeTarget? target =
      widget.study && widget.targets.length != 1 ? null : widget.targets.first;
  Uint8List? take;
  AudioRecorder? mic;
  AudioPlayer? player;
  Completer<void>? interrupt;
  BytesBuilder? samples;
  bool recording = false;
  int token = 0;
  bool busy = false;
  String message = '';
  String? evaluationRequestId;
  Map<String, dynamic>? evaluationResult;
  bool evaluating = false;
  bool playingOriginal = false;
  bool playingMine = false;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onHide: cancel, onPause: cancel);
    widget.revoked?.addListener(cancel);
  }

  void release() {
    token++;
    interrupt?.complete();
    interrupt = null;
    final current = player;
    player = null;
    current?.dispose().ignore();
    final recorder = mic;
    mic = null;
    if (recorder != null) unawaited(_close(recorder));
    recording = false;
    playingOriginal = false;
    playingMine = false;
    samples = null;
    busy = false;
  }

  Future<void> _close(AudioRecorder recorder) async {
    try {
      await recorder.stop();
    } catch (_) {}
    await recorder.dispose().catchError((Object _) {});
  }

  void cancel() {
    if (evaluating) return;
    release();
    if (mounted) {
      setState(() {
        message = '';
      });
    }
  }

  @override
  void dispose() {
    widget.revoked?.removeListener(cancel);
    lifecycle.dispose();
    release();
    super.dispose();
  }

  void done(int id, String status) {
    if (id != token) return;
    release();
    setState(() {
      message = status;
    });
  }

  Future<void> play(bool compare) async {
    if (busy || target == null) return;
    final id = ++token;
    final item = target!;
    setState(() {
      busy = true;
      message = '';
    });
    try {
      final reference = await item.load();
      if (id != token) return;
      if (reference == null ||
          reference.isEmpty ||
          item.valid?.call() == false) {
        throw StateError('missing');
      }
      final copy = compare ? await preparePracticeCopy(reference, take!) : null;
      for (final mine in [false, if (compare) true]) {
        final audio = mine ? copy!.bytes : reference;
        if (id != token) return;
        if (item.valid?.call() == false) {
          throw StateError('missing');
        }
        if (mine) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (id != token) return;
        }
        final active = player = AudioPlayer();
        final signal = interrupt = Completer<void>();
        final complete = active.onPlayerComplete.first;
        setState(() {
          playingOriginal = !mine;
          playingMine = mine;
          message = '';
        });
        await Future.any<void>([
          Future.wait<void>([active.play(BytesSource(audio)), complete],
                  eagerError: true)
              .then<void>((_) {}),
          signal.future
        ]).timeout(const Duration(seconds: 60));
        if (id != token) return;
        player = null;
        interrupt = null;
        await active.dispose();
        if (id != token) return;
      }
      done(id, copy != null && copy.note.isNotEmpty ? 'volume' : '');
    } catch (_) {
      done(id, 'audioError');
    }
  }

  Future<void> start() async {
    if (busy) return;
    final id = ++token;
    setState(() {
      busy = true;
      message = '';
    });
    try {
      final recorder = mic = AudioRecorder();
      if (!await recorder.hasPermission()) {
        done(id, 'micError');
        return;
      }
      if (id != token) return;
      final bytes = samples = BytesBuilder();
      final stream = await recorder.startStream(const RecordConfig(
          encoder: AudioEncoder.pcm16bits, sampleRate: 24000, numChannels: 1));
      if (id != token) {
        await recorder.stop();
        return;
      }
      stream.listen(
          (data) {
            if (id == token) bytes.add(data);
          },
          onError: (Object e) => done(id, 'micError'),
          onDone: () {
            if (recording) done(id, 'quiet');
          });
      setState(() {
        recording = true;
        message = '';
      });
    } catch (_) {
      done(id, 'micError');
    }
  }

  Future<void> finish() async {
    if (!recording) return;
    final id = token;
    setState(() {
      recording = false;
      message = '';
    });
    try {
      await mic!.stop();
      if (id != token) return;
      final pcm = samples!.takeBytes();
      if (pcm.length < 2400 || pcm16Rms(pcm) < .002) {
        done(id, 'quiet');
        return;
      }
      take = pcm16ToWav(pcm, sampleRate: 24000);
      evaluationResult = null;
      evaluationRequestId = null;
      done(id, '');
    } catch (_) {
      done(id, 'micError');
    }
  }

  String t(String key) => practiceUi(context, key);

  Future<void> showAssessment() async {
    if (evaluationResult == null || !mounted) return;
    await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
              backgroundColor: Sv.canvas,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              title: Text(t('azure'),
                  style: const TextStyle(
                      color: Sv.hero,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              content: SingleChildScrollView(child: scorePanel()),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(t('close'),
                        style: const TextStyle(
                            color: Sv.teal, fontWeight: FontWeight.w600)))
              ],
            ));
  }

  Future<void> evaluate() async {
    if (busy ||
        evaluating ||
        target?.locale.isEmpty != false ||
        target?.allowAssessment != true) return;
    if (evaluationResult != null) {
      await showAssessment();
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous || take == null || target == null)
      return;
    if (target!.valid?.call() == false) {
      setState(() => message = 'selectError');
      return;
    }
    final audio = take!, item = target!;
    if (audio.length > 20 * 48000 + 44) {
      setState(() => message = 'long');
      return;
    }
    // The assessment button discloses its exact charge before the user's tap.
    // The footer discloses the selected audio/text transfer and 2x policy.
    final seconds = ((audio.length - 44) / 24000).ceil();
    final id = ++token;
    evaluationRequestId ??= const Uuid().v4();
    setState(() {
      busy = true;
      evaluating = true;
      message = '';
    });
    final ticker = BillingTicker.instance;
    var assessmentHold = false;
    void releaseAssessmentHold() {
      if (!assessmentHold) return;
      assessmentHold = false;
      ticker.endFreePractice(resumePrevious: mounted);
    }

    try {
      // Ordinary Study Room time is billed normally. During the actual
      // assessment request only the server's existing 2x debit applies.
      if (widget.study) {
        assessmentHold = true;
        final paused = await ticker.beginFreePractice();
        if (!mounted || id != token) return;
        if (!paused) {
          done(id, 'pauseError');
          return;
        }
      }
      final result = await FirebaseFunctions.instanceFor(
              region: 'asia-northeast3')
          .httpsCallable('pronunciationScore',
              options:
                  HttpsCallableOptions(timeout: const Duration(seconds: 65)))
          .call<Map<String, dynamic>>({
        ...item.assessmentFields,
        'wav': base64Encode(audio),
        'requestId': evaluationRequestId,
        'billingVersion': 2,
      });
      if (!mounted || id != token) return;
      final data = result.data;
      if (data['overall'] is! num ||
          data['accuracy'] is! num ||
          data['chargedSeconds'] != seconds) {
        throw StateError('Invalid assessment response');
      }
      final remaining = data['remainingTime'];
      if (remaining is num &&
          remaining >= 0 &&
          FirebaseAuth.instance.currentUser?.uid == user.uid) {
        BillingTicker.instance.applyPronunciationBalance(remaining.toInt());
      }
      evaluationResult = data;
      final exhausted = widget.study && ticker.pronunciationStudyExhausted;
      // A successful, already-paid result remains viewable even at zero.
      // No new study operation can run during that result.
      if (!exhausted) releaseAssessmentHold();
      evaluating = false;
      done(id, '');
      if (exhausted) {
        try {
          await showAssessment();
        } finally {
          ticker.finishPronunciationStudyExhaustion();
        }
      } else {
        await showAssessment();
      }
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      final priorCharge = details is Map ? details['chargedSeconds'] : null;
      final priorStatus = details is Map ? details['status'] : null;
      if (priorStatus == 'failed' || e.code == 'invalid-argument')
        evaluationRequestId = null;
      done(
          id,
          switch (e.code) {
            'permission-denied' || 'unauthenticated' => 'notMember',
            'resource-exhausted' => 'limit',
            'invalid-argument' => 'quiet',
            'failed-precondition' => 'balance',
            'already-exists' => priorStatus == 'charged'
                ? 'charged:${priorCharge}'
                : priorStatus == 'failed'
                    ? 'failed'
                    : 'pending',
            _ => 'failed',
          });
    } catch (_) {
      done(id, 'failed');
    } finally {
      releaseAssessmentHold();
      if (mounted) setState(() => evaluating = false);
    }
  }

  static const _navy = Sv.hero;
  static const _ink = Sv.ink;
  static const _muted = Sv.muted;
  static const _teal = Sv.teal;
  static const _line = Sv.line;
  static const _green = Sv.teal;

  Widget scorePanel() {
    final data = evaluationResult!;
    final words = data['words'];
    final measured = words is List
        ? words
            .whereType<Map>()
            .where((w) => w['word'] is String && w['accuracy'] is num)
            .toList()
        : <Map>[];
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: _navy, borderRadius: BorderRadius.circular(18)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('overall'),
                  style: const TextStyle(
                      color: Color(0xFFB5C3D3),
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: (data['overall'] as num).toStringAsFixed(1),
                    style: const TextStyle(
                        fontSize: 36,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const TextSpan(
                    text: ' / 100',
                    style: TextStyle(fontSize: 14, color: Color(0xFFB5C3D3))),
              ])),
              const SizedBox(height: 10),
              PracticeScoreBreakdown(scores: data),
            ]),
          ),
          const SizedBox(height: 18),
          Text(t('wordAccuracy'),
              style: const TextStyle(
                  color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final w in measured)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: _line),
                    borderRadius: BorderRadius.circular(10)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(w['word'] as String,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _ink)),
                  Text((w['accuracy'] as num).toStringAsFixed(1),
                      style: const TextStyle(fontSize: 13, color: _muted)),
                ]),
              ),
          ]),
          PracticePhonemeBreakdown(
              scores: data,
              locale: target?.locale ?? "",
              study: widget.study,
              allowGuides: !widget.study ||
                  !BillingTicker.instance.pronunciationStudyExhausted),
        ]);
  }

  Widget _audioCard({required Widget child, bool active = false}) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active ? Sv.mint : Colors.white,
          border: Border.all(color: active ? _green : _line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      );

  ButtonStyle _controlStyle({bool main = false}) => ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
        shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        elevation: const WidgetStatePropertyAll(0),
        textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? Sv.line
                : main
                    ? Sv.purple
                    : Sv.mint),
        foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? Sv.muted
                : main
                    ? Colors.white
                    : _green),
      );

  Widget controls() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
              child: _audioCard(
                  active: playingOriginal,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: busy ? null : () => play(false),
                    child: Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                              color: Sv.mint, shape: BoxShape.circle),
                          child: Icon(
                              playingOriginal
                                  ? Icons.graphic_eq_rounded
                                  : Icons.volume_up_rounded,
                              size: 23,
                              color: _green)),
                      const SizedBox(height: 7),
                      Text(t('original'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _ink)),
                    ])),
                  ))),
          const SizedBox(width: 10),
          Expanded(
              child: _audioCard(
                  active: recording || playingMine,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                                recording
                                    ? Icons.graphic_eq_rounded
                                    : take != null
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.mic_none_rounded,
                                size: 19,
                                color: _green),
                            const SizedBox(width: 4),
                            Flexible(
                                child: Text(t('mine'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: _ink,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700))),
                          ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                            child: FilledButton(
                                style: _controlStyle(main: true),
                                onPressed: busy ? null : start,
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(t('record'))))),
                        const SizedBox(width: 6),
                        Expanded(
                            child: FilledButton(
                                style: _controlStyle(),
                                onPressed: recording ? finish : null,
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(t('stop'))))),
                      ]),
                    ],
                  ))),
        ])),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: _controlStyle().copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) =>
                  states.contains(WidgetState.disabled)
                      ? Sv.line
                      : Sv.lavender),
              foregroundColor: WidgetStateProperty.resolveWith((states) =>
                  states.contains(WidgetState.disabled)
                      ? Sv.muted
                      : Sv.purple)),
          onPressed: busy || take == null ? null : () => play(true),
          icon: const Icon(Icons.compare_arrows_rounded, size: 20),
          label: Text(t('compare')),
        ),
        if (target?.allowAssessment == true &&
            target?.locale.isNotEmpty == true &&
            _isPracticeMember()) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                side: BorderSide(color: take == null ? _line : _green),
                foregroundColor: _green,
                disabledForegroundColor: Sv.muted,
                textStyle:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
            onPressed: busy || take == null ? null : evaluate,
            icon: evaluating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.graphic_eq_rounded, size: 20),
            label: Text(
                evaluating
                    ? t('processing')
                    : evaluationResult != null
                        ? t('azure')
                        : take == null
                            ? t('evaluate')
                            : "${t('evaluate')} · ${t('charged').replaceAll('{n}', ((take!.length - 44) / 24000).ceil().toString())}",
                textAlign: TextAlign.center),
          ),
        ],
      ]);

  @override
  Widget build(BuildContext context) {
    appUiCodeOf(context);
    return BillingIdlePopupWork(
        busy: widget.study && (busy || recording || evaluating),
        child: PopScope<void>(
            canPop: !evaluating,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) release();
            },
            child: SafeArea(
                top: false,
                child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                    children: [
                      Center(
                          child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                  color: Sv.line,
                                  borderRadius: BorderRadius.circular(4)))),
                      const SizedBox(height: 4),
                      Row(children: [
                        Expanded(
                            child: Text(t('title'),
                                style: const TextStyle(
                                    color: _ink,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -.4))),
                        PracticeBillingDot(
                          assessing: evaluating,
                          lightSurface: true,
                          study: widget.study,
                        ),
                        CloseButton(
                            color: _muted,
                            onPressed: evaluating
                                ? null
                                : () {
                                    cancel();
                                    Navigator.pop(context);
                                  }),
                      ]),
                      if (widget.study && widget.targets.length != 1)
                        DropdownButton<PracticeTarget>(
                            isExpanded: true,
                            value: target,
                            hint: Text(widget.targets.isEmpty
                                ? t('empty')
                                : t('pick')),
                            items: widget.targets
                                .map((item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item.text,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onTap: cancel,
                            onChanged: evaluating
                                ? null
                                : (item) {
                                    cancel();
                                    setState(() {
                                      if (item != target) {
                                        take = null;
                                        evaluationRequestId = null;
                                        evaluationResult = null;
                                      }
                                      target = item;
                                    });
                                  }),
                      if (target != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: Sv.card(),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                    width: 23,
                                    height: 3,
                                    decoration: BoxDecoration(
                                        color: _teal,
                                        borderRadius:
                                            BorderRadius.circular(3))),
                                const SizedBox(height: 10),
                                Text(target!.text,
                                    style: TextStyle(
                                        color: Sv.ink,
                                        fontSize: target!.text.contains(' ')
                                            ? 24
                                            : 32,
                                        height: 1.45,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -.35)),
                                if (target!.isLetter ||
                                    (target!.reading != null &&
                                        appUiLanguageCode() == 'ko'))
                                  Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                          target!.isLetter
                                              ? t('letter')
                                              : target!.reading!,
                                          style: const TextStyle(
                                              color: Sv.muted, fontSize: 13))),
                              ]),
                        ),
                        const SizedBox(height: 14),
                        controls(),
                        if (busy && !recording && !evaluating)
                          TextButton(
                              onPressed: cancel,
                              child: Text(t('cancel'),
                                  style: const TextStyle(
                                      color: _green, fontSize: 13))),
                        if (message.isNotEmpty && !busy)
                          Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                  message.startsWith('charged:')
                                      ? t('charged').replaceAll(
                                          '{n}', message.split(':').last)
                                      : t(message),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: _muted, fontSize: 13))),
                        const SizedBox(height: 14),
                        const Divider(color: _line, height: 1),
                        const SizedBox(height: 10),
                        Text(
                            (widget.study ? '${t('studyBilling')}\n' : '') +
                                (target?.allowAssessment == false
                                    ? (widget.study ? '' : t('free'))
                                    : t(target?.locale.isEmpty == true
                                        ? 'unsupportedAssessment'
                                        : 'notice')),
                            textAlign: TextAlign.start,
                            style: const TextStyle(
                                color: _muted, fontSize: 12, height: 1.42)),
                      ],
                    ]))));
  }
}
