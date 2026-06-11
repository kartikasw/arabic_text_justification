library;

import '../bundled_fonts.dart';
import '../ffi/ffi_shaper.dart';
import '../justify/hb_shaper.dart';

final Map<String, Future<HbShaper>> _cache = {};

Future<HbShaper> resolveShaper(
  String? fontPath, {
  JustificationFont font = JustificationFont.defaultFont,
}) {
  if (fontPath != null) {
    return _cache.putIfAbsent(fontPath, () async => FfiShaper.load(fontPath));
  }
  final key = font.assetKey;
  return _cache.putIfAbsent(key, () async {
    final bytes = await font.loadBytes();
    return FfiShaper.loadBytes(bytes);
  });
}
