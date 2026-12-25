import 'package:flutter/services.dart';

Future<void> loadAppFonts() async {
  final loader = FontLoader('BeVietnamPro');
  for (final weight in [400, 500, 600, 700, 800]) {
    loader.addFont(rootBundle.load('assets/fonts/BeVietnamPro-$weight.ttf'));
  }
  await loader.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  await (FontLoader('NotoSymbols')
        ..addFont(rootBundle.load('assets/fonts/NotoSansSymbols2-Regular.ttf')))
      .load();
}
