abstract final class PlayerStrings {
  static const noSources = 'Видео пока недоступно';
  static const playbackError = 'Не удалось воспроизвести видео';
  static const play = 'Воспроизвести';
  static const pause = 'Пауза';
  static const mute = 'Выключить звук';
  static const unmute = 'Включить звук';
  static const volume = 'Громкость';
  static const seek = 'Перемотка';
  static const back = 'Назад';
  static const fullscreen = 'На весь экран';
  static const exitFullscreen = 'Выйти из полноэкранного режима';
  static const seekBackward = 'Назад на 10 секунд';
  static const seekForward = 'Вперёд на 10 секунд';
  static const seekBackwardHint = '−10 сек';
  static const seekForwardHint = '+10 сек';
  static const previousEpisode = 'Предыдущая серия';
  static const nextEpisode = 'Следующая серия';
  static const episodes = 'Серии';
  static const closeEpisodes = 'Закрыть список серий';
  static const resume = 'Продолжить';
  static const dismissResume = 'Закрыть';

  static String resumePrompt(String time) => 'Продолжить просмотр с $time?';
}
