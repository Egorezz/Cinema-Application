abstract final class TitleStrings {
  static const notFoundTitle = 'Тайтл не найден';
  static const notFoundMessage =
      'Возможно, он ещё не опубликован или был удалён';
  static const movie = 'Фильм';
  static const series = 'Сериал';
  static const overviewHeading = 'Описание';
  static const specials = 'Спецвыпуски';
  static const seasonPickerLabel = 'Сезон';

  static const watched = 'Просмотрено';
  static const comingSoon = 'Скоро';
  static const noEpisodes = 'Серий пока нет';

  static String season(int number) => number == 0 ? specials : 'Сезон $number';

  static String rating(double value) =>
      value.toStringAsFixed(1).replaceFirst('.', ',');

  static String episodeFallbackName(int number) => 'Серия $number';

  static String episodeName(int number, String name) => '$number. $name';

  static String runtime(int minutes) => '$minutes мин';

  static String releasesOn(DateTime date, {bool withYear = false}) => withYear
      ? 'Выйдет ${airDate(date)}'
      : 'Выйдет ${_twoDigits(date.day)}.${_twoDigits(date.month)}';

  static String airDate(DateTime date) =>
      '${_twoDigits(date.day)}.${_twoDigits(date.month)}.${date.year}';

  static String episodeMeta(List<String> parts) => parts.join(' · ');

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
