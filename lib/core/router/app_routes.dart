/// Single source of route paths. Only registered routes are listed here.
abstract final class AppRoutes {
  static const home = '/';
  static const about = '/about';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const watchEpisode = '/watch/:episodeId';
  static const watchMovie = '/watch/movie/:titleId';
  static const subscriptions = '/subscriptions';
  static const profile = '/profile';
  static const admin = '/admin';

  static const returnToParam = 'from';

  /// Debug builds only: showcase of the ui-kit components.
  static const uiKit = '/ui-kit';
}
