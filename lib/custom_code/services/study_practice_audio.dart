import 'dart:typed_data';

/// Resolve a shared role-exchange/pronunciation sample without opening a billing
/// session. The caller supplies the existing, access-gated study TTS route.
/// An invalidated popup/account must not receive or cache the fetched audio.
Future<Uint8List?> loadStudyPracticeReference({
  required bool Function() current,
  required Future<Uint8List?> Function() readCache,
  required Future<Uint8List?> Function() generate,
  required Future<void> Function(Uint8List) writeCache,
}) async {
  if (!current()) return null;
  final cached = await readCache();
  if (!current()) return null;
  if (cached != null && cached.isNotEmpty) return cached;
  final fresh = await generate();
  if (!current() || fresh == null || fresh.isEmpty) return null;
  await writeCache(fresh);
  return current() ? fresh : null;
}
