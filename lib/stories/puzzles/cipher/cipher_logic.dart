class CipherConfig {
  const CipherConfig({required this.plain, required this.shift, required this.keyClue});

  /// The real message.
  final String plain;

  /// How far each letter was moved forward to hide it.
  final int shift;

  /// Shown above the dial: where the key can be found.
  final String keyClue;
}

/// A letter-shift code. Turn the dial until the message reads right.
class Cipher {
  Cipher(this.config) : secret = encode(config.plain, config.shift);

  final CipherConfig config;
  final String secret;
  int dial = 0;

  /// Moves every letter forward by [shift]; everything else stays.
  static String encode(String text, int shift) {
    final k = ((shift % 26) + 26) % 26;
    final out = StringBuffer();
    for (final unit in text.codeUnits) {
      if (unit >= 97 && unit <= 122) {
        out.writeCharCode(97 + (unit - 97 + k) % 26);
      } else if (unit >= 65 && unit <= 90) {
        out.writeCharCode(65 + (unit - 65 + k) % 26);
      } else {
        out.writeCharCode(unit);
      }
    }
    return out.toString();
  }

  void turn(int by) => dial = ((dial + by) % 26 + 26) % 26;

  /// The secret read back with the dial's setting.
  String get shown => encode(secret, -dial);

  bool get solved => dial == ((config.shift % 26) + 26) % 26;
}
