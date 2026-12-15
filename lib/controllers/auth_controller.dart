import 'package:flutter/foundation.dart';

import '../core/validation.dart';
import '../services/auth_service.dart';

enum AuthMode { signIn, register }

/// Auth screen state. Validation produces a message string (or
/// null) and the view renders it inline; Firebase only ever sees
/// strings that have already passed validation. Ported from
/// Swift v2's `AuthViewModel`.
class AuthController extends ChangeNotifier {
  AuthController({required AuthService service}) : _service = service {
    user = service.currentUser;
  }

  final AuthService _service;

  AuthMode mode = AuthMode.signIn;
  String email = '';
  String password = '';
  String passwordConfirmation = '';
  String? message;
  bool isBusy = false;

  /// Set after a successful sign-in or registration; the shell
  /// switches the item store to Firestore when this is non-null.
  AuthUser? user;

  /// The one validation message for the current form, or null.
  /// Checked in order so the form reports a single problem.
  String? get formProblem {
    if (email.isEmpty || password.isEmpty) {
      return 'Please fill in all fields.';
    }
    if (!Validation.isValidEmail(email)) {
      return 'Please enter a valid email address.';
    }
    final problem = Validation.passwordProblem(password);
    if (problem != null) {
      return problem;
    }
    if (mode == AuthMode.register) {
      if (passwordConfirmation.isEmpty) {
        return 'Please confirm your password.';
      }
      if (!Validation.passwordsMatch(password, passwordConfirmation)) {
        return "Passwords don't match.";
      }
    }
    return null;
  }

  void setMode(AuthMode value) {
    mode = value;
    message = null;
    notifyListeners();
  }

  Future<void> submit() async {
    final problem = formProblem;
    if (problem != null) {
      message = problem;
      notifyListeners();
      return;
    }
    isBusy = true;
    notifyListeners();
    try {
      user = switch (mode) {
        AuthMode.signIn => await _service.signIn(email, password),
        AuthMode.register => await _service.register(email, password),
      };
      message = null;
    } on Object catch (error) {
      message = error.toString();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> sendPasswordReset() async {
    if (!Validation.isValidEmail(email)) {
      message = 'Enter a valid email address first.';
      notifyListeners();
      return;
    }
    isBusy = true;
    notifyListeners();
    try {
      await _service.sendPasswordReset(email);
      message = 'Password reset email sent.';
    } on Object catch (error) {
      message = error.toString();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      await _service.signOut();
      user = null;
      message = null;
    } on Object catch (error) {
      message = error.toString();
    }
    notifyListeners();
  }
}
