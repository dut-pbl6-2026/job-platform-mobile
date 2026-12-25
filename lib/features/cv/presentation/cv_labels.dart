import '../../../core/widgets/entry_form.dart';
import '../../profile/domain/models/profile_sections.dart';

const cvSectionLabels = {
  'summary': 'Giới thiệu',
  'experience': 'Kinh nghiệm làm việc',
  'education': 'Học vấn',
  'skills': 'Kỹ năng',
  'projects': 'Dự án',
  'certifications': 'Chứng chỉ',
  'languages': 'Ngôn ngữ',
  'awards': 'Giải thưởng',
  'volunteer': 'Hoạt động cộng đồng',
  'publications': 'Công bố khoa học',
  'links': 'Liên kết',
  'custom': 'Mục tùy chỉnh',
};

/// A key this build does not know is shown as "Mục khác", never raw.
String cvSectionLabel(String key) => cvSectionLabels[key] ?? 'Mục khác';

const _templateLabels = {
  'ats-single': 'Một cột, thân thiện ATS',
  'modern-two-column': 'Hiện đại hai cột',
  'minimal-academic': 'Học thuật tối giản',
};

String cvTemplateLabel(String code, String serverName) =>
    _templateLabels[code] ?? serverName;

const _proficiency = {
  '1': 'Mới làm quen',
  '2': 'Cơ bản',
  '3': 'Thành thạo vừa',
  '4': 'Thành thạo',
  '5': 'Chuyên gia',
};

/// Input fields of a CV-only item. Keys outside the request body go to
/// `payloadJson`.
List<FieldSpec> supplementFields(String sectionType) {
  FieldSpec title(String label) =>
      FieldSpec('title', label, required: true, maxLength: 200);
  FieldSpec subtitle(String label) =>
      FieldSpec('subtitle', label, maxLength: 200);
  FieldSpec start(String label) =>
      FieldSpec('startDate', label, kind: FieldKind.date);
  FieldSpec end(String label) =>
      FieldSpec('endDate', label, kind: FieldKind.date);
  const current = FieldSpec(
    'isCurrent',
    'Đang thực hiện',
    kind: FieldKind.toggle,
  );
  const description = FieldSpec(
    'description',
    'Mô tả',
    kind: FieldKind.multiline,
    maxLength: 2000,
  );
  const url = FieldSpec('url', 'Liên kết', kind: FieldKind.url, maxLength: 512);
  final period = [start('Ngày bắt đầu'), end('Ngày kết thúc'), current];

  return switch (sectionType) {
    'experience' => [
      title('Chức danh'),
      subtitle('Công ty'),
      ...period,
      description,
    ],
    'education' => [
      title('Trường / cơ sở đào tạo'),
      subtitle('Bằng cấp'),
      const FieldSpec('field', 'Chuyên ngành'),
      const FieldSpec('grade', 'Xếp loại / GPA'),
      ...period,
      description,
    ],
    'skills' => [
      title('Kỹ năng'),
      const FieldSpec(
        'proficiency',
        'Mức độ thành thạo',
        kind: FieldKind.choice,
        choices: _proficiency,
      ),
      const FieldSpec(
        'yearsOfExperience',
        'Số năm kinh nghiệm',
        kind: FieldKind.number,
      ),
    ],
    'projects' => [
      title('Tên dự án'),
      subtitle('Vai trò'),
      ...period,
      description,
      url,
    ],
    'certifications' => [
      title('Tên chứng chỉ'),
      subtitle('Đơn vị cấp'),
      const FieldSpec('credentialId', 'Mã chứng chỉ', maxLength: 128),
      start('Ngày cấp'),
      end('Ngày hết hạn'),
      url,
    ],
    'languages' => [
      title('Ngôn ngữ'),
      const FieldSpec(
        'subtitle',
        'Trình độ',
        kind: FieldKind.choice,
        choices: languageLevels,
      ),
    ],
    'awards' => [
      title('Tên giải thưởng'),
      subtitle('Đơn vị trao'),
      start('Ngày trao'),
      description,
    ],
    'volunteer' => [
      title('Tổ chức'),
      subtitle('Vai trò'),
      ...period,
      description,
    ],
    'publications' => [
      title('Tiêu đề'),
      subtitle('Nơi công bố'),
      start('Ngày công bố'),
      url,
      const FieldSpec('doi', 'DOI', maxLength: 128),
      description,
    ],
    'links' => [title('Tên hiển thị'), url],
    'custom' => [
      const FieldSpec('section', 'Tên mục trong CV', maxLength: 100),
      title('Tiêu đề'),
      subtitle('Phụ đề'),
      start('Ngày bắt đầu'),
      end('Ngày kết thúc'),
      description,
    ],
    _ => [title('Tiêu đề'), description],
  };
}
