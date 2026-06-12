library;

import '../bundled_fonts.dart';
import '../justify/hb_shaper.dart';
import '../web/web_shaper.dart';

final Map<String, Future<HbShaper>> _cache = {};

Future<HbShaper> resolveShaper(
  String? fontPath, {
  JustificationFont font = JustificationFont.defaultFont,
}) {
  final key = font.assetKey;
  return _cache.putIfAbsent(key, () async {
    final bytes = await font.loadBytes();
    return WebShaper.load(bytes);
  });
}
