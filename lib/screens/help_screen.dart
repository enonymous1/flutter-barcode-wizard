import 'package:material_ui/material_ui.dart';

import '../services/external_link.dart';

/// Which storage mode the app is in right now, shown in Help so
/// the state is never a mystery.
enum StorageMode {
  /// No Firebase configuration: items stay on this device.
  localUnconfigured,

  /// Firebase configured, nobody signed in: items stay local
  /// until sign-in switches the store to Firestore.
  localSignedOut,

  /// Signed in: items live in Firestore under the account.
  firestore,
}

/// Help, as real content: scanning, not-found items, where items
/// live in each mode, account, data sources, and lineage.
class HelpScreen extends StatelessWidget {
  const HelpScreen({
    required this.storageMode,
    this.signedInEmail,
    this.onRestoreDemoItems,
    super.key,
  });

  final StorageMode storageMode;
  final String? signedInEmail;

  /// Web + local mode only; null hides the demo section.
  /// Returns how many demo items were re-added.
  final Future<int> Function()? onRestoreDemoItems;

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const _Section(
            title: 'Scanning',
            children: <Widget>[
              Text(
                'Point the camera at a barcode. Supported types are '
                'EAN-8, EAN-13, UPC-E, Code 39, Code 93, and '
                'Code 128. No camera handy? Type the barcode into '
                'the Scan tab instead — the rest of the flow is '
                'identical.',
              ),
            ],
          ),
          const _Section(
            title: 'When a barcode is not found',
            children: <Widget>[
              Text(
                'Products are looked up in Open Food Facts, then '
                'Open Products Facts. Neither database covers '
                'every barcode. When nothing is found, the app '
                'opens the item in edit mode so you can enter the '
                'company, description, and size yourself, then '
                'save it.',
              ),
            ],
          ),
          _Section(
            title: 'Your items',
            children: <Widget>[
              Text(_storageExplanation),
              const SizedBox(height: 8),
              const Text(
                'Items are keyed by barcode, so saving the same '
                'item twice updates it instead of duplicating it. '
                'Swipe left on an item in the list to delete it.',
              ),
            ],
          ),
          if (onRestoreDemoItems != null)
            _Section(
              title: 'Demo items',
              children: <Widget>[
                const Text(
                  'On the web, a first visit seeds four demo items '
                  'so the list is not empty. They live only in '
                  'this browser, are never uploaded, and deleting '
                  'them stays deleted. Restoring re-adds any '
                  'missing ones without overwriting items you '
                  'already have.',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _restoreDemoItems(context),
                    icon: const Icon(Icons.restore_outlined),
                    label: const Text('Restore demo items'),
                  ),
                ),
              ],
            ),
          if (storageMode != StorageMode.localUnconfigured)
            const _Section(
              title: 'Account',
              children: <Widget>[
                Text(
                  'Sign in from the account button at the top of '
                  'the screen to switch from on-device items to '
                  'your Firestore items. Forgotten passwords can '
                  'be reset from the sign-in form. Signing out '
                  'returns to the on-device list; local items are '
                  'never merged or overwritten automatically.',
                ),
              ],
            ),
          _Section(
            title: 'Data sources',
            children: <Widget>[
              _ExternalLink(
                label: 'Open Food Facts',
                url: 'https://world.openfoodfacts.org',
              ),
              _ExternalLink(
                label: 'Open Products Facts',
                url: 'https://world.openproductsfacts.org',
              ),
            ],
          ),
          _Section(
            title: 'About',
            children: <Widget>[
              const Text(
                'Barcode Wizard v3.0.2, rebuilt in Flutter. The '
                'same app shipped as a 2023 UIKit original (v1) '
                'and a SwiftUI rewrite (v2); v3 keeps the '
                'workflow and behavior, and runs on Android, iOS, '
                'and the web from one codebase.',
              ),
              const SizedBox(height: 8),
              _ExternalLink(
                label: 'SwiftUI predecessor (iOS-barcode-wizard)',
                url: 'https://github.com/enonymous1/iOS-barcode-wizard',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _restoreDemoItems(BuildContext context) async {
    final added = await onRestoreDemoItems!();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? 'Demo items are already here.'
              : 'Restored $added demo item${added == 1 ? '' : 's'}.',
        ),
      ),
    );
  }

  String get _storageExplanation {
    return switch (storageMode) {
      StorageMode.localUnconfigured =>
        'Local mode: no Firebase project is configured, so saved '
            'items stay on this device. Everything works — '
            'scanning, lookup, saving — without an account.',
      StorageMode.localSignedOut =>
        'Local mode: you are signed out, so saved items stay on '
            'this device. Sign in to switch to your Firestore '
            'items.',
      StorageMode.firestore =>
        'Signed in${signedInEmail == null ? '' : ' as $signedInEmail'}: '
            'saved items are stored in Firestore under your '
            'account, so they follow you across devices.',
    };
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _ExternalLink extends StatelessWidget {
  const _ExternalLink({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => openExternalLink(url),
        icon: const Icon(Icons.open_in_new, size: 16),
        label: Text(label),
      ),
    );
  }
}
