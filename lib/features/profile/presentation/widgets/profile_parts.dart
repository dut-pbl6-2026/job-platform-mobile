import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';

/// One profile section: title, add button, optional reorder and menu.
class ProfileSectionCard extends StatelessWidget {
  const ProfileSectionCard({
    super.key,
    required this.title,
    required this.onAdd,
    required this.children,
    this.emptyText,
    this.onReorder,
    this.onRename,
    this.onRemove,
  });

  final String title;
  final VoidCallback onAdd;
  final List<Widget> children;
  final String? emptyText;
  final VoidCallback? onReorder;
  final VoidCallback? onRename;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => SectionCard(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      AppSpace.sm,
      AppSpace.sm,
      AppSpace.lg,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: context.text.titleMedium),
              ),
            ),
            if (onReorder != null)
              IconButton(
                tooltip: 'Sắp xếp $title',
                icon: const Icon(Icons.swap_vert_rounded),
                onPressed: onReorder,
              ),
            TextButton(onPressed: onAdd, child: const Text('Thêm')),
            if (onRename != null || onRemove != null)
              PopupMenuButton<VoidCallback>(
                tooltip: 'Tùy chọn mục $title',
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  if (onRename != null)
                    PopupMenuItem(
                      value: onRename,
                      child: const Text('Đổi tên mục'),
                    ),
                  if (onRemove != null)
                    PopupMenuItem(
                      value: onRemove,
                      child: const Text('Xóa mục'),
                    ),
                ],
              ),
          ],
        ),
        if (children.isEmpty && emptyText != null)
          Text(emptyText!, style: context.text.bodySmall),
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: AppSpace.lg),
          children[i],
        ],
      ],
    ),
  );
}

/// One item of a section with a single overflow menu for edit and delete.
class ProfileEntryTile extends StatelessWidget {
  const ProfileEntryTile({
    super.key,
    required this.title,
    required this.onEdit,
    required this.onDelete,
    this.subtitle,
    this.period,
    this.description,
    this.link,
    this.onCopyLink,
  });

  final String title;
  final String? subtitle;
  final String? period;
  final String? description;
  final String? link;
  final ValueChanged<String>? onCopyLink;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleSmall),
              if (subtitle?.isNotEmpty == true)
                Text(subtitle!, style: context.text.bodyMedium),
              if (period?.isNotEmpty == true)
                Text(period!, style: context.text.bodySmall),
              if (description?.isNotEmpty == true) ...[
                const SizedBox(height: AppSpace.xs),
                Text(description!, style: context.text.bodySmall),
              ],
              if (link?.isNotEmpty == true)
                InkWell(
                  onTap: () => onCopyLink?.call(link!),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            link!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(
                              color: context.palette.accent,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: context.palette.accent,
                          semanticLabel: 'Sao chép liên kết',
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      PopupMenuButton<VoidCallback>(
        tooltip: 'Tùy chọn $title',
        onSelected: (action) => action(),
        itemBuilder: (context) => [
          PopupMenuItem(value: onEdit, child: const Text('Chỉnh sửa')),
          PopupMenuItem(value: onDelete, child: const Text('Xóa')),
        ],
      ),
    ],
  );
}
