import 'package:material_ui/material_ui.dart';

import '../controllers/item_list_controller.dart';
import '../models/product_item.dart';
import '../services/demo_items.dart';
import 'item_detail_screen.dart';

/// Saved items: searchable, swipe-to-delete (with confirmation),
/// pull-to-refresh, and loading / empty / error states.
class ItemsScreen extends StatelessWidget {
  const ItemsScreen({
    required this.controller,
    required this.onScanRequested,
    this.showDemoBanner = false,
    this.onDismissDemoBanner,
    super.key,
  });

  final ItemListController controller;
  final VoidCallback onScanRequested;

  /// Eligible (web, local mode, not dismissed); the banner
  /// itself only renders while demo items are in the list.
  final bool showDemoBanner;
  final VoidCallback? onDismissDemoBanner;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          children: <Widget>[
            if (showDemoBanner && DemoItemSeeder.presentIn(controller.items))
              _DemoBanner(onDismiss: onDismissDemoBanner),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SearchBar(
                hintText: 'Search items',
                leading: const Icon(Icons.search),
                onChanged: controller.setSearchText,
              ),
            ),
            Expanded(child: _body(context)),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _MessageState(
        icon: Icons.error_outline,
        title: 'Could not load your items',
        message: controller.errorMessage!,
        actionLabel: 'Retry',
        onAction: controller.load,
      );
    }
    final items = controller.filteredItems;
    if (items.isEmpty) {
      final searching = controller.searchText.isNotEmpty;
      return _MessageState(
        icon: searching ? Icons.search_off : Icons.qr_code_scanner,
        title: searching ? 'No matches' : 'No saved items yet',
        message: searching
            ? 'Nothing matches "${controller.searchText}".'
            : 'Scan a barcode or type one in, look the product up, '
                  'and save it here.',
        actionLabel: searching ? null : 'Scan a barcode',
        onAction: searching ? null : onScanRequested,
      );
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: Scrollbar(
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return Dismissible(
              key: ValueKey<String>(item.code),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Theme.of(context).colorScheme.errorContainer,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                child: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
              confirmDismiss: (_) => _confirmDelete(context, item),
              onDismissed: (_) => controller.delete(item),
              child: ListTile(
                leading: _ItemThumbnail(item: item),
                title: Text(item.displayTitle),
                subtitle: Text(_subtitle(item)),
                trailing: Text(
                  item.code,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => _openDetail(context, item),
              ),
            );
          },
        ),
      ),
    );
  }

  String _subtitle(ProductItem item) {
    final parts = <String>[
      if (item.company.isNotEmpty) item.company,
      if (item.size.isNotEmpty) item.size,
    ];
    return parts.isEmpty ? 'No details yet — tap to edit' : parts.join(' · ');
  }

  Future<bool> _confirmDelete(BuildContext context, ProductItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete this item?'),
          content: Text(
            '"${item.displayTitle}" (${item.code}) will be removed '
            'from your saved items.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  void _openDetail(BuildContext context, ProductItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ItemDetailScreen(item: item, listController: controller),
      ),
    );
  }
}

class _ItemThumbnail extends StatelessWidget {
  const _ItemThumbnail({required this.item});

  final ProductItem item;

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl;
    if (url == null || url.isEmpty) {
      return const CircleAvatar(child: Icon(Icons.qr_code_2));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.image_not_supported_outlined),
          );
        },
      ),
    );
  }
}

/// Explains the seeded items on a first web visit, so demo
/// data is never mistaken for the visitor's own. Dismissal is
/// persisted by the caller.
class _DemoBanner extends StatelessWidget {
  const _DemoBanner({this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline, color: scheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Demo items — delete them, or scan/type a barcode '
              'to add your own.',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss demo items banner',
            icon: const Icon(Icons.close),
            color: scheme.onSecondaryContainer,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
