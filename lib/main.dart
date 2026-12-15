import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'controllers/theme_controller.dart';
import 'services/auth_service.dart';
import 'services/firebase_config.dart';
import 'services/item_store.dart';

/// Entry point. Firebase is initialized only when configuration
/// was supplied via `--dart-define` (see [FirebaseConfig]);
/// otherwise the app runs in local mode with zero setup.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = ThemeController();
  await themeController.load();
  final firebaseReady = await FirebaseConfig.tryInitialize();
  runApp(
    BarcodeWizardApp(
      themeController: themeController,
      firebaseConfigured: firebaseReady,
      authService: firebaseReady ? FirebaseAuthService() : null,
      firestoreStore: firebaseReady ? FirestoreItemStore() : null,
    ),
  );
}
