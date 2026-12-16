class InputValidators {
  InputValidators._();

  static String? account(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return '請輸入帳號或電子郵件';
    if (input.length < 3) return '帳號至少需要 3 個字元';
    if (input.length > 254) return '輸入內容太長';
    return null;
  }

  static String? password(String? value) {
    final input = value ?? '';
    if (input.isEmpty) return '請輸入密碼';
    if (input.length < 8) return '密碼至少需要 8 個字元';
    if (input.length > 128) return '密碼不可超過 128 個字元';
    return null;
  }

  static String? displayName(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return '請輸入暱稱';
    if (input.length < 2) return '暱稱至少需要 2 個字元';
    if (input.length > 24) return '暱稱不可超過 24 個字元';
    return null;
  }
}
