import 'package:material_ui/material_ui.dart';

import '../controllers/item_list_controller.dart';
import '../models/product_item.dart';

/// One item, viewed and edited. Items that came from a failed
/// lookup open here in edit mode with a banner, so "not found"
/// becomes "enter it yourself" instead of a dead end. Ported from
/// Swift v2's `ItemDetailView`, plus delete.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({
    required this.item,
    required this.listController,
    this.bannerMessage,
    super.key,
  });

  final ProductItem item;
  final ItemListController listController;

  /// Shown above the form, e.g. the not-found message from a scan.
  final String? bannerMessage;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late final TextEditingController _company;
  late final TextEditingController _description;
  late final TextEditingController _size;
  late bool _isEditing;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _company = TextEditingController(text: widget.item.company);
    _description = TextEditingController(text: widget.item.description);
    _size = TextEditingController(text: widget.item.size);
    _isEditing = widget.item.isPlaceholder;
  }

  @override
  void dispose() {
    _company.dispose();
    _description.dispose();
    _size.dispose();
    super.dispose();
  }

  ProductItem get _currentItem {
    return widget.item.copyWith(
      company: _company.text.trim(),
      description: _description.text.trim(),
      size: _size.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      appBar: AppBar(title: Text(item.displayTitle)),
      body: Scrollbar(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...<Widget>[
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: Image.network(
                    item.imageUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          children: <Widget>[
                            Icon(Icons.image_not_supported_outlined, size: 40),
                            SizedBox(height: 8),
                            Text('Image unavailable'),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text('Barcode', style: Theme.of(context).textTheme.labelLarge),
            SelectableText(
              item.code,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (widget.bannerMessage != null) ...<Widget>[
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.bannerMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_isEditing) ...<Widget>[
              TextField(
                controller: _company,
                decoration: const InputDecoration(
                  labelText: 'Company',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _description,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _size,
                decoration: const InputDecoration(
                  labelText: 'Size',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.done,
              ),
            ] else ...<Widget>[
              _DetailRow(label: 'Company', value: _company.text),
              _DetailRow(label: 'Description', value: _description.text),
              _DetailRow(label: 'Size', value: _size.text),
            ],
            const SizedBox(height: 24),
            if (_isEditing) ...<Widget>[
              FilledButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Save'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _isSaving ? null : _cancel,
                child: const Text('Cancel'),
              ),
            ] else ...<Widget>[
              FilledButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await widget.listController.save(_currentItem);
    if (!mounted) {
      return;
    }
    setState(() {
      _isSaving = false;
      _isEditing = false;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved.')));
  }

  void _cancel() {
    setState(() {
      _company.text = widget.item.company;
      _description.text = widget.item.description;
      _size.text = widget.item.size;
      _isEditing = false;
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete this item?'),
          content: Text(
            '"${widget.item.displayTitle}" (${widget.item.code}) '
            'will be removed from your saved items.',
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
    if (confirmed != true || !mounted) {
      return;
    }
    await widget.listController.delete(widget.item);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
          Expanded(child: Text(value.isEmpty ? '—' : value)),
        ],
      ),
    );
  }
}
