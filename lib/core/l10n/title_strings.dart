abstract final class TitleStrings {
  static const notFoundTitle = 'Тайтл не найден';
  static const notFoundMessage =
      'Возможно, он ещё не опубликован или был удалён';
  static const movie = 'Фильм';
  static const series = 'Сериал';
  static const overviewHeading = 'Описание';

  static String rating(double value) =>
      value.toStringAsFixed(1).replaceFirst('.', ',');
}
