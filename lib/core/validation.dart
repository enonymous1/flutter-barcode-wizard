/// Pure input validation, ported from Swift v2. These functions
/// return a value and nothing else; the views decide how to
/// display a failure.
abstract final class Validation {
  /// The same shape v1 accepted: a local part, an @, a domain, and
  /// a TLD of at least two characters.
  static bool isValidEmail(String email) {
    final pattern = RegExp(
      r'^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}$',
    );
    return pattern.hasMatch(email);
  }

  /// Firebase accepts six characters; this app asks for eight,
  /// which is the current minimum worth enforcing in the UI.
  /// Returns a human-readable reason, or null when the password is
  /// acceptable.
  static String? passwordProblem(String password) {
    if (password.length < 8) {
      return 'Passwords must be at least 8 characters.';
    }
    return null;
  }

  /// Registration check, kept separate from the length check so
  /// the form can report exactly one problem at a time.
  static bool passwordsMatch(String first, String second) {
    return first == second;
  }
}

/// Barcode cleanup. A scanned code is used exactly as scanned,
/// apart from surrounding whitespace — v1's dead lookup dropped
/// the first character of every barcode, which would have
/// corrupted every lookup that used it.
abstract final class Barcode {
  static String normalized(String raw) => raw.trim();

  static bool isUsable(String raw) => normalized(raw).isNotEmpty;
}
