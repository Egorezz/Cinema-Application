abstract final class AuthStrings {
  static const invalidCredentials = 'Неверный email или пароль';
  static const emailNotConfirmed =
      'Почта не подтверждена. Проверьте письмо со ссылкой';
  static const userAlreadyExists =
      'Пользователь с таким email уже зарегистрирован';
  static const weakPassword = 'Слишком простой пароль';
  static const rateLimited = 'Слишком много попыток. Попробуйте позже';
  static const network = 'Нет соединения с сервером. Проверьте интернет';
  static const unknown = 'Что-то пошло не так. Попробуйте ещё раз';

  static const loginTitle = 'Вход';
  static const registerTitle = 'Регистрация';
  static const emailLabel = 'Email';
  static const passwordLabel = 'Пароль';
  static const confirmPasswordLabel = 'Повторите пароль';
  static const loginButton = 'Войти';
  static const registerButton = 'Зарегистрироваться';
  static const logoutButton = 'Выйти';
  static const accountMenu = 'Аккаунт';
  static const signedInAs = 'Вы вошли как';
  static const notSignedIn = 'Вы не вошли';
  static const signInHint =
      'Войдите, чтобы смотреть и продолжать с того же места';
  static const registerShort = 'Регистрация';
  static const signedOut = 'Вы вышли из аккаунта';
  static const cancelRecoveryButton = 'Отменить';
  static const recoveryMovedAway =
      'Восстановление пароля продолжено в другой вкладке';
  static const noAccount = 'Нет аккаунта?';
  static const toRegister = 'Зарегистрироваться';
  static const haveAccount = 'Уже есть аккаунт?';
  static const toLogin = 'Войти';
  static const emailRequired = 'Введите email';
  static const emailInvalid = 'Некорректный email';
  static const confirmPasswordRequired = 'Повторите пароль';
  static const passwordRequired = 'Введите пароль';
  static const passwordTooShort = 'Пароль должен быть не короче 6 символов';
  static const passwordsDoNotMatch = 'Пароли не совпадают';
  static const showPassword = 'Показать пароль';
  static const hidePassword = 'Скрыть пароль';
  static const checkEmailTitle = 'Проверьте почту';
  static const sameBrowserHint = 'Откройте ссылку из письма в этом же браузере';
  static const samePassword = 'Новый пароль должен отличаться от старого';
  static const forgotPasswordLink = 'Забыли пароль?';
  static const forgotPasswordTitle = 'Восстановление пароля';
  static const forgotPasswordHint =
      'Введите email — мы пришлём ссылку для смены пароля';
  static const sendResetLinkButton = 'Отправить ссылку';
  static const rememberedPassword = 'Вспомнили пароль?';
  static const resetPasswordTitle = 'Новый пароль';
  static const newPasswordLabel = 'Новый пароль';
  static const savePasswordButton = 'Сохранить пароль';
  static const resetLinkInvalid = 'Ссылка недействительна или устарела';
  static const requestNewLink = 'Запросить новую ссылку';
  static const passwordChangedSignIn =
      'Пароль изменён. Войдите с новым паролем';

  static String checkEmailBody(String email) =>
      'Мы отправили письмо со ссылкой на $email. '
      'Перейдите по ней, чтобы подтвердить аккаунт';

  static String resetEmailSentBody(String email) =>
      'Если аккаунт с адресом $email существует, '
      'мы отправили на него ссылку для смены пароля';
}
