/// User-facing UI strings (Russian).
abstract final class AppStrings {
  static const brandName = 'ДУБЛЬ';
  static const appTitle = 'Дубль — онлайн-кинотеатр';
  static const aboutLink = 'О приложении';
  static const aboutTitle = 'О приложении';
  static const toHome = 'На главную';
  static const notFoundTitle = 'Страница не найдена';
  static const retry = 'Повторить';
  static const errorTitle = 'Что-то пошло не так';
  static const errorMessage = 'Попробуйте ещё раз';
  static const emptyTitle = 'Ничего не найдено';
  static const offlineTitle = 'Нет сети';
  static const offlineMessage =
      'Проверьте подключение к интернету и попробуйте ещё раз';
  static const startupErrorTitle = 'Не удалось запустить приложение';
  static const startupErrorMessage = 'Попробуйте обновить страницу позже';
  static const comingSoon = 'Раздел скоро появится';
  static const playerEpisodeTitle = 'Плеер — эпизод';
  static const playerMovieTitle = 'Плеер — фильм';
  static const subscriptionsTitle = 'Подписки';
  static const profileTitle = 'Профиль';
  static const adminTitle = 'Админка';
  static const titlePageTitle = 'Тайтл';

  static String titleDetail(String id) => 'Тайтл $id';

  static String episodeDetail(String id) => 'Эпизод $id';

  static String movieDetail(String id) => 'Фильм $id';
}
