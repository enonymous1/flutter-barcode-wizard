import 'package:firebase_auth/firebase_auth.dart' as fb;

/// A signed-in user, reduced to what the app actually uses.
/// Everything is keyed by [uid], which survives an email change
/// and does not expose the address in the data layout.
class AuthUser {
  const AuthUser({required this.uid, this.email});

  final String uid;
  final String? email;

  @override
  bool operator ==(Object other) {
    return other is AuthUser && other.uid == uid && other.email == email;
  }

  @override
  int get hashCode => Object.hash(uid, email);
}

/// Email/password authentication, behind an interface so
/// controllers and tests can use a fake instead of Firebase.
abstract interface class AuthService {
  AuthUser? get currentUser;
  Future<AuthUser> signIn(String email, String password);
  Future<AuthUser> register(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

/// Firebase Auth. Only constructed after Firebase has been
/// initialized from supplied configuration.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({this._auth});

  fb.FirebaseAuth? _auth;

  fb.FirebaseAuth get _instance => _auth ??= fb.FirebaseAuth.instance;

  AuthUser _mapUser(fb.User user) {
    return AuthUser(uid: user.uid, email: user.email);
  }

  @override
  AuthUser? get currentUser {
    final user = _instance.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    final result = await _instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _mapUser(result.user!);
  }

  @override
  Future<AuthUser> register(String email, String password) async {
    final result = await _instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _mapUser(result.user!);
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _instance.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> signOut() => _instance.signOut();
}

/// In-memory stand-in for previews and tests. Registering and
/// signing in with the same email succeed; anything else throws.
class FakeAuthService implements AuthService {
  final Map<String, String> _users = <String, String>{};
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signIn(String email, String password) async {
    final stored = _users[email];
    if (stored == null) {
      throw StateError('No account for that email.');
    }
    if (stored != password) {
      throw StateError('Wrong password.');
    }
    return _currentUser = AuthUser(uid: 'uid-$email', email: email);
  }

  @override
  Future<AuthUser> register(String email, String password) async {
    _users[email] = password;
    return _currentUser = AuthUser(uid: 'uid-$email', email: email);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!_users.containsKey(email)) {
      throw StateError('No account for that email.');
    }
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}
