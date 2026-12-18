/// The AI counterpart transport has no human room id or peer credentials.
/// It translates both directions and keeps only a short in-memory AI context.
typedef AiDuoTranslate = Future<String?> Function({
  required String text,
  required String sourceLanguage,
  required String targetLanguage,
});

typedef AiDuoReply = Future<String?> Function({
  required String topic,
  required String partnerLanguage,
  required String message,
  required List<AiDuoContextLine> context,
});

class AiDuoContextLine {
  const AiDuoContextLine(this.text, {required this.fromAi});
  final String text;
  final bool fromAi;
}

class AiDuoInterpretedTurn {
  const AiDuoInterpretedTurn({
    required this.userOriginal,
    required this.userToPartner,
    required this.aiOriginal,
    required this.aiToUser,
  });

  final String userOriginal;
  final String userToPartner;
  final String aiOriginal;
  final String aiToUser;
}

class AiDuoInterpreterTurns {
  AiDuoInterpreterTurns({
    required this.userLanguage,
    required this.partnerLanguage,
    required this.topic,
    required AiDuoTranslate translate,
    required AiDuoReply reply,
    required bool Function() active,
  })  : _translate = translate,
        _reply = reply,
        _active = active;

  final String userLanguage;
  final String partnerLanguage;
  final String topic;
  final AiDuoTranslate _translate;
  final AiDuoReply _reply;
  final bool Function() _active;
  final List<AiDuoContextLine> _context = [];
  bool _busy = false;
  bool _closed = false;

  bool get _open => !_closed && _active();

  Future<String?> _interpret(String text, String source, String target) async {
    if (!_open) return null;
    if (source.trim().toLowerCase() == target.trim().toLowerCase()) return text;
    final result = (await _translate(
      text: text,
      sourceLanguage: source,
      targetLanguage: target,
    ))
        ?.trim();
    return _open && result != null && result.isNotEmpty ? result : null;
  }

  /// A catalog opener is in the AI partner's language, not the learner's.
  Future<String?> interpretOpener(String opener) async {
    final clean = opener.trim();
    if (clean.isEmpty || !_open || _busy) return null;
    _busy = true;
    try {
      final interpreted = await _interpret(clean, partnerLanguage, userLanguage);
      if (interpreted == null || !_open) return null;
      _append(AiDuoContextLine(clean, fromAi: true));
      return interpreted;
    } finally {
      _busy = false;
    }
  }

  /// Call only with accepted microphone transcripts from the Duo capture path.
  Future<AiDuoInterpretedTurn?> acceptUserSpeech(String transcript) async {
    final raw = transcript.trim();
    if (raw.isEmpty || !_open || _busy) return null;
    _busy = true;
    try {
      final toAi = await _interpret(raw, userLanguage, partnerLanguage);
      if (toAi == null || !_open) return null;
      final ai = (await _reply(
        topic: topic,
        partnerLanguage: partnerLanguage,
        message: toAi,
        context: List<AiDuoContextLine>.unmodifiable(_context),
      ))
          ?.trim();
      if (!_open || ai == null || ai.isEmpty) return null;
      final toUser = await _interpret(ai, partnerLanguage, userLanguage);
      if (toUser == null || !_open) return null;
      _append(AiDuoContextLine(toAi, fromAi: false));
      _append(AiDuoContextLine(ai, fromAi: true));
      return AiDuoInterpretedTurn(
        userOriginal: raw,
        userToPartner: toAi,
        aiOriginal: ai,
        aiToUser: toUser,
      );
    } finally {
      _busy = false;
    }
  }

  void _append(AiDuoContextLine line) {
    _context.add(line);
    if (_context.length > 8) _context.removeAt(0);
  }

  void close() {
    _closed = true;
    _context.clear();
  }
}