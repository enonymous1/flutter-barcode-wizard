import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../controllers/item_list_controller.dart';
import '../controllers/scan_controller.dart';
import 'item_detail_screen.dart';

/// Camera scanning with a manual-entry fallback, so the full
/// look-up-and-save flow works on an emulator, on the web, and
/// for reviewers without a product handy. Camera permission and
/// unavailable states are rendered, never crashed into.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    required this.scanController,
    required this.listController,
    this.enableCamera = true,
    super.key,
  });

  final ScanController scanController;
  final ItemListController listController;

  /// False in tests and anywhere the camera must not start;
  /// manual entry still drives the full flow.
  final bool enableCamera;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final MobileScannerController _camera = MobileScannerController(
    formats: const <BarcodeFormat>[
      BarcodeFormat.ean8,
      BarcodeFormat.ean13,
      BarcodeFormat.upcE,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.code128,
    ],
  );
  final TextEditingController _manualCode = TextEditingController();
  bool _detailOpen = false;

  @override
  void initState() {
    super.initState();
    widget.scanController.addListener(_onScanStateChanged);
  }

  @override
  void dispose() {
    widget.scanController.removeListener(_onScanStateChanged);
    _camera.dispose();
    _manualCode.dispose();
    super.dispose();
  }

  void _onScanStateChanged() {
    final item = widget.scanController.scannedItem;
    if (item == null || _detailOpen || !mounted) {
      return;
    }
    _detailOpen = true;
    final message = widget.scanController.lookupMessage;
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => ItemDetailScreen(
              item: item,
              listController: widget.listController,
              bannerMessage: message,
            ),
          ),
        )
        .then((_) {
          _detailOpen = false;
          widget.scanController.reset();
        });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.scanController,
      builder: (context, _) {
        final scan = widget.scanController;
        return Column(
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  if (!widget.enableCamera)
                    const _CameraUnavailable(denied: false)
                  else
                    MobileScanner(
                      controller: _camera,
                      onDetect: (capture) {
                        for (final barcode in capture.barcodes) {
                          final value = barcode.rawValue;
                          if (value != null && value.isNotEmpty) {
                            scan.didScan(value);
                            break;
                          }
                        }
                      },
                      errorBuilder: (context, error) {
                        final denied =
                            error.errorCode ==
                            MobileScannerErrorCode.permissionDenied;
                        // Report the denial to the controller after
                        // this frame; building must stay pure.
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          scan.setCameraDenied(denied);
                        });
                        return _CameraUnavailable(
                          denied: denied,
                          message: error.errorDetails?.message,
                        );
                      },
                    ),
                  if (widget.enableCamera)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: ListenableBuilder(
                        listenable: _camera,
                        builder: (context, _) {
                          final state = _camera.value.torchState;
                          final unavailable = state == TorchState.unavailable;
                          return IconButton.filledTonal(
                            tooltip: unavailable
                                ? 'Torch unavailable'
                                : 'Toggle torch',
                            onPressed: unavailable
                                ? null
                                : () => _camera.toggleTorch(),
                            icon: Icon(
                              state == TorchState.on
                                  ? Icons.flash_on
                                  : Icons.flash_off,
                            ),
                          );
                        },
                      ),
                    ),
                  if (scan.isLookingUp)
                    const ColoredBox(
                      color: Color(0x66000000),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (scan.lookupMessage != null &&
                      scan.scannedItem == null) ...<Widget>[
                    Text(
                      scan.lookupMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _manualCode,
                          decoration: const InputDecoration(
                            labelText: 'Enter a barcode',
                            hintText: 'e.g. 3017620422003',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (value) =>
                              scan.didScan(value, force: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: scan.isLookingUp
                            ? null
                            : () => scan.didScan(_manualCode.text, force: true),
                        icon: const Icon(Icons.search),
                        label: const Text('Look up'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Point the camera at a barcode, or type one in. '
                    'Supported types: EAN-8, EAN-13, UPC-E, Code 39, '
                    'Code 93, and Code 128.',
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable({required this.denied, this.message});

  final bool denied;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.no_photography_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                denied ? 'Camera access is off' : 'Camera unavailable',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                denied
                    ? 'Allow camera access for Barcode Wizard in '
                          'system settings to scan, or type a barcode '
                          'below.'
                    : 'This device or browser cannot scan with a '
                          'camera right now. Type a barcode below '
                          'instead.',
                textAlign: TextAlign.center,
              ),
              if (message != null && message!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(message!, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
