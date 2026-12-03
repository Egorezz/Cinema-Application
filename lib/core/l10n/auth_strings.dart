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

  static String checkEmailBody(String email) =>
      'Мы отправили письмо со ссылкой на $email. '
      'Перейдите по ней, чтобы подтвердить аккаунт';
}
