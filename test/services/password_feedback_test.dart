import 'package:flow_safe/services/backup/password_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PasswordStrength s(String p) => PasswordFeedback.check(p).strength;

  test('short passwords are refused', () {
    expect(s('elevenchars'), PasswordStrength.tooWeak);
    expect(s('twelve chars'), isNot(PasswordStrength.tooWeak));
  });

  test('obvious patterns are refused even when long', () {
    expect(s('aaaaaaaaaaaaaaaa'), PasswordStrength.tooWeak);
    expect(s('123456789012'), PasswordStrength.tooWeak);
    expect(s('abcdefghijklmnop'), PasswordStrength.tooWeak);
    expect(s('password1234'), PasswordStrength.tooWeak);
    expect(s('FlowSafe2026!'), PasswordStrength.tooWeak);
    expect(s('abcdeabcdeabcdeabcde'), PasswordStrength.tooWeak);
    expect(s('maple1maple1maple1'), PasswordStrength.tooWeak);
    expect(s('abcdeabcdeabcde!'), PasswordStrength.tooWeak);
    expect(s('abcdeabcdeabcde1234'), PasswordStrength.tooWeak);
    expect(s('abcdeabcdeabcde123456'), PasswordStrength.tooWeak);
    expect(s('123456abcdeabcdeabcde'), PasswordStrength.tooWeak);
    final huge = List.filled(5000, 'pond cedar').join(' ');
    final watch = Stopwatch()..start();
    s(huge);
    expect(watch.elapsedMilliseconds, lessThan(200));
    expect(s('!xyzw7xyzw7xyzw7xyzw7'), PasswordStrength.tooWeak);
  });

  test('longer passphrases are rated higher', () {
    expect(s('maple cloud 42x'), PasswordStrength.fair);
    expect(s('maple cloud river lamp'), PasswordStrength.strong);
  });

  test('counts characters, not UTF-16 code units', () {
    expect(s('🌸🌧️🌙🍵🌼🍂'), PasswordStrength.tooWeak);
  });
}
