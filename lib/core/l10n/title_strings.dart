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

  static const watch = 'Смотреть';
  static const continueWatching = 'Продолжить';

  static const share = 'Поделиться';
  static const linkCopied = 'Ссылка скопирована';
  static const shareFailed = 'Не удалось поделиться ссылкой';

  static String season(int number) => number == 0 ? specials : 'Сезон $number';

  static String rating(double value) =>
      value.toStringAsFixed(1).replaceFirst('.', ',');

  static String episodeFallbackName(int number) => 'Серия $number';

  static String episodeName(int number, String name) => '$number. $name';

  static String runtime(int minutes) => '$minutes мин';

  static String releasesOn(DateTime date, {bool withYear = false}) => withYear
      ? 'Выйдет ${airDate(date)}'
      : 'Выйдет ${_twoDigits(date.day)}.${_twoDigits(date.month)}';

  static String continueEpisode(int season, int episode) =>
      'Продолжить S${season}E$episode';

  static String episodeReleasesOn(DateTime date, {bool withYear = false}) =>
      withYear
      ? 'Серия выйдет ${airDate(date)}'
      : 'Серия выйдет ${_twoDigits(date.day)}.${_twoDigits(date.month)}';

  static String airDate(DateTime date) =>
      '${_twoDigits(date.day)}.${_twoDigits(date.month)}.${date.year}';

  static String episodeMeta(List<String> parts) => parts.join(' · ');

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
