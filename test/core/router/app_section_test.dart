import 'package:cinema_app/core/router/app_section.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC189: fromUri maps section URLs and location round-trips', () {
    expect(AppSection.fromUri(Uri.parse('/')), AppSection.home);
    expect(
      AppSection.fromUri(Uri.parse('/titles?type=movie')),
      AppSection.movies,
    );
    expect(
      AppSection.fromUri(Uri.parse('/titles?type=series')),
      AppSection.series,
    );
    expect(AppSection.fromUri(Uri.parse('/titles')), isNull);
    expect(AppSection.fromUri(Uri.parse('/title/5')), isNull);
    for (final section in AppSection.values) {
      expect(AppSection.fromUri(Uri.parse(section.location)), section);
    }
  });
}
