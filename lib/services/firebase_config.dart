import 'package:firebase_core/firebase_core.dart';

/// Firebase configuration supplied at build/run time via
/// `--dart-define`, so no Firebase config file is ever committed:
///
/// ```
/// flutter run \
///   --dart-define=FIREBASE_API_KEY=... \
///   --dart-define=FIREBASE_APP_ID=... \
///   --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
///   --dart-define=FIREBASE_PROJECT_ID=...
/// ```
///
/// Optional defines: `FIREBASE_AUTH_DOMAIN` (web),
/// `FIREBASE_STORAGE_BUCKET`, `FIREBASE_IOS_BUNDLE_ID`
/// (defaults to the app's bundle ID). Running
/// `flutterfire configure` and passing the generated values as
/// defines is the supported alternative — see the README.
///
/// With no defines the app runs in local mode: items stay on the
/// device and no account UI is shown. That is a supported state,
/// not a setup dead-end.
abstract final class FirebaseConfig {
  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const String _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const String _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
  );
  static const String _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const String _iosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
    defaultValue: 'com.enonymous1.barcodewizard',
  );

  /// True only when every required define was supplied.
  static bool get isConfigured =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _messagingSenderId.isNotEmpty &&
      _projectId.isNotEmpty;

  static FirebaseOptions get options {
    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      authDomain: _authDomain.isEmpty ? null : _authDomain,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
      iosBundleId: _iosBundleId,
    );
  }

  /// Initializes Firebase when configured. Returns true on
  /// success; false when unconfigured or when initialization
  /// fails, in which case the app stays in local mode instead of
  /// crashing — the state a fresh checkout is in.
  static Future<bool> tryInitialize() async {
    if (!isConfigured) {
      return false;
    }
    try {
      await Firebase.initializeApp(options: options);
      return true;
    } on Object {
      return false;
    }
  }
}
