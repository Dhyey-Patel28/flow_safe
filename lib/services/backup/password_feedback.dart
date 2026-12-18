/// Offline feedback on a new backup password. Nothing here is stored or
/// sent anywhere.
///
/// A backup file can be attacked offline for as long as someone likes, so
/// length matters more than anything else. The feedback is deliberately
/// modest: it can catch obviously guessable choices, but it can't prove a
/// password is safe.
enum PasswordStrength { tooWeak, fair, strong }

class PasswordFeedback {
  const PasswordFeedback._(this.strength, this.message);

  /// New backups need at least this many characters. Older backups made
  /// with shorter passwords still open.
  static const minimumLength = 12;

  static const _strongLength = 16;

  final PasswordStrength strength;

  /// Why the password can't be used, or a short hint about how to improve
  /// it.
  final String message;

  bool get acceptable => strength != PasswordStrength.tooWeak;

  static PasswordFeedback check(String password) {
    final chars = password.runes.toList();
    if (chars.length < minimumLength) {
      return const PasswordFeedback._(
        PasswordStrength.tooWeak,
        'Use at least $minimumLength characters.',
      );
    }
    if (chars.toSet().length < 5 ||
        _isRun(chars) ||
        _isRepeat(chars) ||
        _isMostlyRepeat(chars) ||
        _isMostlyRepeat(chars.reversed.toList())) {
      return const PasswordFeedback._(
        PasswordStrength.tooWeak,
        'This is too easy to guess. Try a few unrelated words.',
      );
    }
    final lower = password.toLowerCase();
    if (_common.any(lower.contains) &&
        lower.replaceAll(RegExp(_common.join('|')), '').runes.length < 8) {
      return const PasswordFeedback._(
        PasswordStrength.tooWeak,
        'This is mostly a common word. Try a few unrelated words.',
      );
    }
    if (chars.length >= _strongLength) {
      return const PasswordFeedback._(
        PasswordStrength.strong,
        'Long, which makes guessing much harder.',
      );
    }
    return const PasswordFeedback._(
      PasswordStrength.fair,
      'Okay. Adding another word makes it much harder to guess.',
    );
  }

  /// "aaaa…", "1234…", "abcd…" and their reverses.
  static bool _isRun(List<int> chars) {
    final steps = {
      for (var i = 1; i < chars.length; i++) chars[i] - chars[i - 1],
    };
    return steps.length == 1 && steps.single.abs() <= 1;
  }

  /// Mostly the same short piece typed over and over, like
  /// "abcdeabcdeabcde", "abcdeabcdeabcde!" or "abcdeabcdeabcde1234": at
  /// least 2/3 of the characters after the first copy repeat the one [unit]
  /// places earlier. Only the first 256 characters are scanned, so a huge
  /// paste can't freeze the screen.
  static bool _isRepeat(List<int> all) {
    final chars = all.length > 256 ? all.sublist(0, 256) : all;
    final n = chars.length;
    for (var unit = 1; unit <= n ~/ 2 && unit <= 64; unit++) {
      var same = 0;
      for (var i = unit; i < n; i++) {
        if (chars[i] == chars[i - unit]) same++;
      }
      if (same * 3 >= (n - unit) * 2) return true;
    }
    return false;
  }

  /// A repeated piece that makes up at least 70% of the password, with
  /// something else added at the end ("abcdeabcdeabcde123456"). Checked on
  /// the reversed password too, for something added at the start.
  static bool _isMostlyRepeat(List<int> all) {
    final chars = all.length > 256 ? all.sublist(0, 256) : all;
    final n = chars.length;
    for (var len = n - 1; len * 10 >= n * 7 && len >= 8; len--) {
      if (_isRepeat(chars.sublist(0, len))) return true;
    }
    return false;
  }

  static const _common = [
    'password',
    'flowsafe',
    'qwerty',
    'letmein',
    'iloveyou',
    'period',
    '123456',
  ];
}
