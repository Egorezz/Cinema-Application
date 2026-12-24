abstract final class AboutStrings {
  static const tagline =
      'Онлайн-кинотеатр: фильмы и сериалы в браузере, на компьютере и телефоне';
  static const openCatalog = 'Перейти в каталог';
  static const tmdbName = 'TMDB';
  static const tmdbNotice =
      'This application uses TMDB and the TMDB APIs but is not endorsed, '
      'certified, or otherwise approved by TMDB.';
  static const viewer = 'Вы';
  static const List<({String role, List<String> names})> credits = [
    (role: 'В главных ролях', names: ['Фильмы', 'Сериалы']),
    (role: 'Режиссёр перемотки', names: ['Кнопка «10 секунд назад»']),
    (role: 'Каскадёр', names: ['Кнопка «На весь экран»']),
    (role: 'Хранитель памяти', names: ['Продолжить просмотр']),
    (role: 'Монтаж серий', names: ['Следующая серия']),
    (role: 'Отдел «ещё одну — и спать»', names: ['Список серий']),
    (role: 'Кейтеринг', names: ['Ваш попкорн']),
    (role: 'В роли зрителя', names: [viewer]),
    (role: 'Ни одна серия не пострадала', names: ['при перемотке']),
    (role: 'Сцена после титров', names: ['Снова титры']),
  ];
}
