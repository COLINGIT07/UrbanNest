class PasswordPolicy {
  static bool isLongEnough(String password) => password.length >= 8;
  static bool hasUppercase(String password) => RegExp(r'[A-Z]').hasMatch(password);
  static bool hasLowercase(String password) => RegExp(r'[a-z]').hasMatch(password);
  static bool hasNumber(String password) => RegExp(r'\d').hasMatch(password);
  static bool hasSymbol(String password) => RegExp(r'''[!@#$%^&*()_+\-=\[\]{};:'"\\|<>?,./]''').hasMatch(password);

  static bool isValid(String password) =>
      isLongEnough(password) &&
      hasUppercase(password) &&
      hasLowercase(password) &&
      hasNumber(password) &&
      hasSymbol(password);

  static String? validate(String password) {
    if (!isLongEnough(password)) return 'Password must be at least 8 characters.';
    if (!hasUppercase(password)) return 'Add at least one uppercase letter.';
    if (!hasLowercase(password)) return 'Add at least one lowercase letter.';
    if (!hasNumber(password)) return 'Add at least one number.';
    if (!hasSymbol(password)) return 'Add at least one symbol.';
    return null;
  }
}
