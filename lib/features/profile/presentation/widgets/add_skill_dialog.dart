import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/models/profile_model.dart';

/// Modal dialog for adding a new skill (PROFILE-01-02)
class AddSkillDialog extends StatefulWidget {
  final ValueChanged<SkillModel> onAdd;

  const AddSkillDialog({super.key, required this.onAdd});

  @override
  State<AddSkillDialog> createState() => _AddSkillDialogState();
}

class _AddSkillDialogState extends State<AddSkillDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  int _proficiency = 4;
  int _yearsOfExperience = 2;

  final List<String> _suggestedSkills = [
    'Flutter & Dart',
    'Kotlin / Java',
    'Swift / iOS',
    'React Native',
    'Clean Architecture',
    'BLoC / Riverpod',
    'RESTful API',
    'GraphQL',
    'CI/CD & Fastlane',
    'Unit Testing',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (_formKey.currentState?.validate() ?? false) {
      final skill = SkillModel(
        id: '',
        name: _nameController.text.trim(),
        proficiency: _proficiency,
        yearsOfExperience: _yearsOfExperience,
      );
      widget.onAdd(skill);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Thêm kỹ năng chuyên môn'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Tên kỹ năng *'),
              validator: (v) => v?.trim().isEmpty == true
                  ? 'Vui lòng nhập tên kỹ năng'
                  : null,
            ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              children: [
                for (final skill in _suggestedSkills.take(6))
                  ActionChip(
                    label: Text(skill),
                    onPressed: () =>
                        setState(() => _nameController.text = skill),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text('Mức độ thành thạo', style: context.text.titleSmall),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var star = 1; star <= 5; star++)
                  Flexible(
                    child: IconButton(
                      tooltip: '$star trên 5',
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        star <= _proficiency
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: context.palette.warning.ink,
                        size: 30,
                      ),
                      onPressed: () => setState(() => _proficiency = star),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Số năm kinh nghiệm',
                    style: context.text.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Giảm số năm',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _yearsOfExperience > 1
                      ? () => setState(() => _yearsOfExperience--)
                      : null,
                ),
                Text('$_yearsOfExperience năm'),
                IconButton(
                  tooltip: 'Tăng số năm',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() => _yearsOfExperience++),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(onPressed: _handleSave, child: const Text('Thêm kỹ năng')),
    ],
  );
}
