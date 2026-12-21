import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC1b: episode strings are zero-padded and Russian', () {
    final date = DateTime.utc(2026, 1, 5);

    expect(TitleStrings.airDate(date), '05.01.2026');
    expect(TitleStrings.releasesOn(date), 'Выйдет 05.01');
    expect(TitleStrings.releasesOn(date, withYear: true), 'Выйдет 05.01.2026');
    expect(TitleStrings.runtime(45), '45 мин');
    expect(TitleStrings.episodeFallbackName(3), 'Серия 3');
  });
}
