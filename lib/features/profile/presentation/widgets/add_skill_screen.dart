import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/flow_parts.dart';
import '../../domain/models/profile_model.dart';

/// Full page for adding a new skill (PROFILE-01-02), so the keyboard never
/// squeezes the form into a dialog.
class AddSkillScreen extends StatefulWidget {
  final ValueChanged<SkillModel> onAdd;

  const AddSkillScreen({super.key, required this.onAdd});

  @override
  State<AddSkillScreen> createState() => _AddSkillScreenState();
}

class _AddSkillScreenState extends State<AddSkillScreen> {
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
      // `pop` passes the unsaved-input guard.
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _nameController.text.trim().isNotEmpty,
    listenable: _nameController,
    child: Scaffold(
      appBar: AppBar(title: const Text('Thêm kỹ năng chuyên môn')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Tên kỹ năng *'),
              validator: (v) => v?.trim().isEmpty == true
                  ? 'Vui lòng nhập tên kỹ năng'
                  : null,
            ),
            const SizedBox(height: AppSpace.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final skill in _suggestedSkills)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpace.sm),
                      child: ActionChip(
                        label: Text(skill),
                        onPressed: () => _nameController.text = skill,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text('Mức độ thành thạo', style: context.text.titleSmall),
            Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: '$star trên 5',
                    isSelected: star <= _proficiency,
                    icon: Icon(
                      star <= _proficiency
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: context.palette.warning.ink,
                      size: 30,
                    ),
                    onPressed: () => setState(() => _proficiency = star),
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
      bottomNavigationBar: KeyboardSafe(
        child: BottomActionBar(
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _handleSave,
              child: const Text('Thêm kỹ năng'),
            ),
          ),
        ),
      ),
    ),
  );
}
