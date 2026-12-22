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
  static const search = '/search';
  static const admin = '/admin';

  static const title = '/title/:id';
  static const titles = '/titles';

  static const returnToParam = 'from';
  static const typeParam = 'type';
  static const typeMovie = 'movie';
  static const typeSeries = 'series';
  static const seasonParam = 'season';
  static const timeParam = 't';

  static final _startSeconds = RegExp(r'^[1-9]\d{0,5}$');

  static Duration? startAtOf(Map<String, String> query) {
    final raw = query[timeParam];
    if (raw == null || !_startSeconds.hasMatch(raw)) return null;
    return Duration(seconds: int.parse(raw));
  }

  static String titleLocation(int id, {int? season}) => Uri(
    path: '/title/$id',
    queryParameters: season == null ? null : {seasonParam: '$season'},
  ).toString();

  static String titlesLocation({String? type}) => Uri(
    path: titles,
    queryParameters: type == null ? null : {typeParam: type},
  ).toString();

  static String watchEpisodeLocation(int episodeId, {int? t}) => Uri(
    path: '/watch/$episodeId',
    queryParameters: t == null ? null : {timeParam: '$t'},
  ).toString();

  static String watchMovieLocation(int titleId, {int? t}) => Uri(
    path: '/watch/movie/$titleId',
    queryParameters: t == null ? null : {timeParam: '$t'},
  ).toString();

  /// Debug builds only: showcase of the ui-kit components.
  static const uiKit = '/ui-kit';
}
