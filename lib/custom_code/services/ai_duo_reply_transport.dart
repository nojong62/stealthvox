import 'dart:async';
import 'dart:convert';

/// Same wire format as Circle Talk. The UI and turns still belong to Duo.
Future<String?> readAiDuoReplyStream(
  Stream<List<int>> stream, {
  required bool Function() isCurrent,
  required Duration budget,
}) async {
  if (budget <= Duration.zero || !isCurrent()) return null;
  final elapsed = Stopwatch()..start();
  final parts = StringBuffer();
  final lines = StreamIterator(stream
      .transform(utf8.decoder)
      .transform(const LineSplitter()));
  try {
    while (isCurrent()) {
      final remaining = budget - elapsed.elapsed;
      if (remaining <= Duration.zero) throw TimeoutException('reply body');
      if (!await lines.moveNext().timeout(remaining)) break;
      final line = lines.current;
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload == '[DONE]') break;
      if (payload.isEmpty) continue;
      try {
        final decoded = jsonDecode(payload);
        final choices = decoded is Map ? decoded['choices'] : null;
        if (choices is! List || choices.isEmpty || choices.first is! Map) continue;
        final choice = choices.first as Map;
        final delta = choice['delta'];
        final text = delta is Map ? delta['content'] : null;
        if (text is String) parts.write(text);
        if (choice['finish_reason'] == 'stop') break;
      } on FormatException {
        // A duplicated or malformed frame does not poison the whole reply.
      }
    }
    final reply = parts.toString().trim();
    return isCurrent() && reply.isNotEmpty && reply != '...' ? reply : null;
  } finally {
    await lines.cancel();
  }
}
