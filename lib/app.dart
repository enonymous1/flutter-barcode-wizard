import 'package:material_ui/material_ui.dart';

import 'controllers/auth_controller.dart';
import 'controllers/item_list_controller.dart';
import 'controllers/scan_controller.dart';
import 'controllers/theme_controller.dart';
import 'screens/auth_screen.dart';
import 'screens/help_screen.dart';
import 'screens/items_screen.dart';
import 'screens/scan_screen.dart';
import 'services/auth_service.dart';
import 'services/demo_items.dart';
import 'services/item_store.dart';
import 'services/lookup_service.dart';
import 'theme.dart';
import 'widgets/theme_picker.dart';

/// Root widget. Owns the controllers and the storage-mode
/// switch:
///
/// * Firebase unconfigured or signed out: local store, no
///   account UI beyond Help's explanation. A supported state,
///   never a setup dead-end.
/// * Firebase configured and signed in: Firestore store keyed
///   by the user's UID.
///
/// Local items are never silently migrated into Firestore.
class BarcodeWizardApp extends StatefulWidget {
  const BarcodeWizardApp({
    required this.themeController,
    this.lookupService,
    this.localStore,
    this.firestoreStore,
    this.authService,
    this.demoSeeder,
    this.firebaseConfigured = false,
    this.enableCamera = true,
    super.key,
  });

  final ThemeController themeController;

  /// Injectable for tests; defaults to Open Food/Products Facts.
  final ProductLookupService? lookupService;

  /// Injectable for tests; defaults to the on-device store.
  final ItemStore? localStore;

  /// Only supplied when Firebase initialized successfully.
  final ItemStore? firestoreStore;
  final AuthService? authService;

  /// Injectable for tests; defaults to the real platform
  /// (web seeds demo items on first visit, native never does).
  final DemoItemSeeder? demoSeeder;
  final bool firebaseConfigured;

  /// False in widget tests; manual entry still works.
  final bool enableCamera;

  @override
  State<BarcodeWizardApp> createState() => _BarcodeWizardAppState();
}

class _BarcodeWizardAppState extends State<BarcodeWizardApp> {
  late final ItemStore _localStore;
  late final ItemListController _listController;
  late final ScanController _scanController;
  late final DemoItemSeeder _demoSeeder;
  AuthController? _authController;
  int _tabIndex = 0;
  bool _demoBannerDismissed = true;

  bool get _signedIn => _authController?.user != null;

  StorageMode get _storageMode {
    if (!widget.firebaseConfigured) {
      return StorageMode.localUnconfigured;
    }
    return _signedIn ? StorageMode.firestore : StorageMode.localSignedOut;
  }

  @override
  void initState() {
    super.initState();
    _localStore = widget.localStore ?? LocalItemStore();
    _demoSeeder = widget.demoSeeder ?? DemoItemSeeder();
    _listController = ItemListController(store: _localStore, userId: 'local');
    _scanController = ScanController(
      lookup: widget.lookupService ?? OpenFactsLookupService(),
    );
    if (widget.firebaseConfigured && widget.authService != null) {
      _authController = AuthController(service: widget.authService!);
      _authController!.addListener(_onAuthChanged);
      if (_signedIn) {
        _applyStoreForAuthState();
      }
    }
    _initialize();
  }

  /// Seeds web demo items (first visit, local mode only) before
  /// the first load, so the list never flashes empty then fills.
  Future<void> _initialize() async {
    if (_storageMode != StorageMode.firestore) {
      await _demoSeeder.seedIfFirstVisit();
    }
    _demoBannerDismissed = await _demoSeeder.bannerDismissed();
    await _listController.load();
    if (mounted) {
      setState(() {});
    }
  }

  bool get _demoBannerEligible {
    return _demoSeeder.isWeb &&
        !_demoBannerDismissed &&
        _storageMode != StorageMode.firestore;
  }

  Future<void> _dismissDemoBanner() async {
    await _demoSeeder.dismissBanner();
    if (mounted) {
      setState(() => _demoBannerDismissed = true);
    }
  }

  Future<int> _restoreDemoItems() async {
    final added = await _demoSeeder.restoreMissing();
    await _listController.load();
    return added;
  }

  @override
  void dispose() {
    _authController?.removeListener(_onAuthChanged);
    _listController.dispose();
    _scanController.dispose();
    _authController?.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    _applyStoreForAuthState();
    if (mounted) {
      setState(() {});
    }
  }

  void _applyStoreForAuthState() {
    final user = _authController?.user;
    if (user != null && widget.firestoreStore != null) {
      _listController.switchStore(widget.firestoreStore!, user.uid);
    } else {
      _listController.switchStore(_localStore, 'local');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Barcode Wizard',
          debugShowCheckedModeBanner: false,
          theme: wizardTheme(Brightness.light),
          darkTheme: wizardTheme(Brightness.dark),
          themeMode: widget.themeController.mode,
          home: Builder(builder: (context) => _shell(context)),
        );
      },
    );
  }

  Widget _shell(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = switch (_tabIndex) {
      0 => ItemsScreen(
        controller: _listController,
        onScanRequested: () => setState(() => _tabIndex = 1),
        showDemoBanner: _demoBannerEligible,
        onDismissDemoBanner: _dismissDemoBanner,
      ),
      1 => ScanScreen(
        scanController: _scanController,
        listController: _listController,
        enableCamera: widget.enableCamera,
      ),
      _ => HelpScreen(
        storageMode: _storageMode,
        signedInEmail: _authController?.user?.email,
        onRestoreDemoItems:
            _demoSeeder.isWeb && _storageMode != StorageMode.firestore
            ? _restoreDemoItems
            : null,
      ),
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barcode Wizard'),
        actions: <Widget>[
          ThemePicker(controller: widget.themeController),
          if (widget.firebaseConfigured && _authController != null)
            _accountAction(context),
        ],
      ),
      body: wide
          ? Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (index) {
                    setState(() => _tabIndex = index);
                  },
                  labelType: NavigationRailLabelType.all,
                  destinations: const <NavigationRailDestination>[
                    NavigationRailDestination(
                      icon: Icon(Icons.list_alt_outlined),
                      selectedIcon: Icon(Icons.list_alt),
                      label: Text('Items'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.qr_code_scanner_outlined),
                      selectedIcon: Icon(Icons.qr_code_scanner),
                      label: Text('Scan'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.help_outline),
                      selectedIcon: Icon(Icons.help),
                      label: Text('Help'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (index) {
                setState(() => _tabIndex = index);
              },
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.list_alt_outlined),
                  selectedIcon: Icon(Icons.list_alt),
                  label: 'Items',
                ),
                NavigationDestination(
                  icon: Icon(Icons.qr_code_scanner_outlined),
                  selectedIcon: Icon(Icons.qr_code_scanner),
                  label: 'Scan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.help_outline),
                  selectedIcon: Icon(Icons.help),
                  label: 'Help',
                ),
              ],
            ),
    );
  }

  Widget _accountAction(BuildContext context) {
    if (!_signedIn) {
      return IconButton(
        tooltip: 'Sign in',
        icon: const Icon(Icons.account_circle_outlined),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AuthScreen(controller: _authController!),
            ),
          );
        },
      );
    }
    return PopupMenuButton<String>(
      tooltip: 'Account',
      icon: const Icon(Icons.account_circle),
      onSelected: (value) {
        if (value == 'sign-out') {
          _authController!.signOut();
        }
      },
      itemBuilder: (context) {
        final email = _authController!.user?.email;
        return <PopupMenuEntry<String>>[
          if (email != null)
            PopupMenuItem<String>(enabled: false, child: Text(email)),
          const PopupMenuItem<String>(
            value: 'sign-out',
            child: Text('Sign Out'),
          ),
        ];
      },
    );
  }
}
