import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../profile/domain/models/profile_sections.dart';
import '../domain/models/cv_model.dart';
import '../domain/repositories/cv_repository.dart';

/// What the builder CV says, read-only, with the rendered PDF one tap away.
/// The app has no PDF renderer, so the file itself opens in the device viewer.
class CvPreviewScreen extends StatefulWidget {
  const CvPreviewScreen({
    super.key,
    required this.cv,
    required this.repository,
    this.fileSaver = const DeviceFileSaver(),
    this.file,
  });

  final CvModel cv;
  final ICvRepository repository;
  final IFileSaver fileSaver;

  /// The exact bytes about to be sent; exported on demand when null.
  final CvFile? file;

  @override
  State<CvPreviewScreen> createState() => _CvPreviewScreenState();
}

class _CvPreviewScreenState extends State<CvPreviewScreen> {
  bool _busy = false;

  Future<void> _savePdf() async {
    setState(() => _busy = true);
    try {
      final file = widget.file ?? await widget.repository.export('pdf');
      final saved = await widget.fileSaver.save(file.name, file.bytes);
      if (saved && mounted) showAppSnack(context, 'Đã lưu ${file.name}');
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Không lưu được tệp trên thiết bị.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cv = widget.cv;
    final contact = [cv.phone, cv.address].nonNulls.join(' · ');
    return Scaffold(
      appBar: AppBar(title: const Text('Xem trước CV')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          Text(cv.fullName, style: context.text.headlineSmall),
          if (cv.headline != null)
            Text(cv.headline!, style: context.text.bodyMedium),
          if (contact.isNotEmpty) Text(contact, style: context.text.bodySmall),
          for (final section in cv.sections) ...[
            const SizedBox(height: AppSpace.md),
            SectionCard(
              title: section.title,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in section.items) _entry(context, item),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('cv_preview_pdf'),
            onPressed: _busy ? null : _savePdf,
            icon: _busy
                ? const ButtonSpinner()
                : const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Lưu tệp PDF để xem'),
          ),
        ),
      ),
    );
  }

  Widget _entry(BuildContext context, CvEntry item) {
    final period = formatPeriod(
      item.startDate ?? '',
      item.endDate ?? '',
      isCurrent: item.isCurrent,
    );
    final lines = [item.subtitle, period].nonNulls.where((v) => v.isNotEmpty);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: context.text.titleSmall),
          if (lines.isNotEmpty)
            Text(lines.join(' · '), style: context.text.bodySmall),
          if (item.description != null)
            Text(item.description!, style: context.text.bodyMedium),
        ],
      ),
    );
  }
}
