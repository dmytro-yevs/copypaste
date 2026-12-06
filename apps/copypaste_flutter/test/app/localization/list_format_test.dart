import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lists and detail lines join in the separators of the language', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ja = lookupAppLocalizations(const Locale('ja'));

    expect(en.joinList(['Work', 'Home']), 'Work, Home');
    expect(ja.joinList(['Work', 'Home']), 'Work、Home');
    expect(en.joinDetails(['1.2.0', '4 MB']), '1.2.0 · 4 MB');
  });

  test('counts take the plural form of the language', () {
    final uk = lookupAppLocalizations(const Locale('uk'));

    expect(uk.transformsPipelineSteps(1), '1 крок');
    expect(uk.transformsPipelineSteps(3), '3 кроки');
    expect(uk.transformsPipelineSteps(5), '5 кроків');
  });
}
