class RegParser {
  static String extractDigits(String regNumber) {
    return regNumber.replaceAll(RegExp(r'[^0-9]'), '');
  }
}
