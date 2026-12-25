import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Lets the user drag [items] (id and label) into a new order. Returns the ids
/// in that order, or null when dismissed.
Future<List<String>?> showReorderSheet(
  BuildContext context, {
  required String title,
  required List<({String id, String label})> items,
}) => showModalBottomSheet<List<String>>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  builder: (context) => _ReorderSheet(title: title, items: items),
);

class _ReorderSheet extends StatefulWidget {
  const _ReorderSheet({required this.title, required this.items});

  final String title;
  final List<({String id, String label})> items;

  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

class _ReorderSheetState extends State<_ReorderSheet> {
  late final List<({String id, String label})> _items = [...widget.items];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: context.text.titleLarge),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Giữ biểu tượng bên phải rồi kéo để đổi thứ tự.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpace.sm),
          Flexible(
            child: ReorderableListView.builder(
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              itemCount: _items.length,
              onReorder: (from, to) => setState(() {
                final item = _items.removeAt(from);
                _items.insert(to > from ? to - 1 : to, item);
              }),
              itemBuilder: (context, index) => ListTile(
                key: ValueKey(_items[index].id),
                contentPadding: EdgeInsets.zero,
                title: Text(_items[index].label),
                trailing: ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.drag_handle_rounded),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          FilledButton(
            key: const Key('reorder_save'),
            onPressed: () =>
                Navigator.of(context).pop([for (final item in _items) item.id]),
            child: const Text('Lưu thứ tự'),
          ),
        ],
      ),
    ),
  );
}
