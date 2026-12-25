import 'package:flutter/material.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/entry_form.dart';

/// One item of an optional profile section. [values] keeps every server field,
/// so a full-replace update never drops one.
@immutable
class ProfileEntry {
  const ProfileEntry({
    required this.id,
    required this.values,
    this.sortOrder = 0,
    this.entries = const [],
  });

  final String id;
  final Map<String, Object?> values;
  final int sortOrder;

  /// Entries of a custom section.
  final List<ProfileEntry> entries;

  String text(String key) => values[key]?.toString().trim() ?? '';

  factory ProfileEntry.fromJson(Map<String, dynamic> json) => ProfileEntry(
    id: json['id']?.toString() ?? '',
    sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    values: {
      for (final entry in json.entries)
        if (!const {'id', 'sortOrder', 'entries'}.contains(entry.key))
          entry.key: entry.value,
    },
    entries: listFromJson(json['entries']),
  );

  static List<ProfileEntry> listFromJson(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw.whereType<Map>())
        ProfileEntry.fromJson(Map<String, dynamic>.from(item)),
    ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'sortOrder': sortOrder,
    ...values,
    if (entries.isNotEmpty)
      'entries': [for (final entry in entries) entry.toJson()],
  };
}

const languageLevels = {
  'Basic': 'Cơ bản',
  'Intermediate': 'Trung cấp',
  'Advanced': 'Nâng cao',
  'Fluent': 'Thành thạo',
  'Native': 'Bản ngữ',
};

/// `MM/yyyy - MM/yyyy`, with "Hiện tại" for an ongoing item.
String formatPeriod(String start, String end, {bool isCurrent = false}) {
  String month(String raw) {
    final date = DateTime.tryParse(raw);
    return date == null
        ? raw
        : '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  final from = start.isEmpty ? '' : month(start);
  final to = isCurrent ? 'Hiện tại' : (end.isEmpty ? '' : month(end));
  if (from.isEmpty) return to;
  return to.isEmpty ? from : '$from - $to';
}

/// How one optional section is named, edited and summarised.
@immutable
class ProfileSectionType {
  const ProfileSectionType({
    required this.key,
    required this.path,
    required this.title,
    required this.noun,
    required this.icon,
    required this.fields,
    this.primary = 'title',
    this.secondary,
    this.url,
  });

  /// Array name in `GET /api/profiles/me`.
  final String key;

  /// Route segment under `/api/profiles`.
  final String path;
  final String title;

  /// Used in "Thêm …" and "Xóa …".
  final String noun;
  final IconData icon;
  final List<FieldSpec> fields;
  final String primary;
  final String? secondary;
  final String? url;

  String subtitleOf(ProfileEntry item) {
    final value = secondary == null ? '' : item.text(secondary!);
    return key == 'languages' ? languageLevels[value] ?? value : value;
  }

  String dateOf(ProfileEntry item) {
    String day(String key) {
      final value = item.text(key);
      return value.isEmpty ? '' : FormatUtils.formatIsoText(value);
    }

    if (day('issuedOn').isNotEmpty || day('expiresOn').isNotEmpty) {
      return [
        if (day('issuedOn').isNotEmpty) 'Cấp ngày ${day('issuedOn')}',
        if (day('expiresOn').isNotEmpty) 'Hết hạn ${day('expiresOn')}',
      ].join(' · ');
    }
    if (day('awardedOn').isNotEmpty) return day('awardedOn');
    if (day('publishedOn').isNotEmpty) return day('publishedOn');
    return formatPeriod(
      item.text('startDate'),
      item.text('endDate'),
      isCurrent: item.values['isCurrent'] == true,
    );
  }
}

const _start = FieldSpec('startDate', 'Ngày bắt đầu', kind: FieldKind.date);
const _end = FieldSpec('endDate', 'Ngày kết thúc', kind: FieldKind.date);
const _current = FieldSpec(
  'isCurrent',
  'Đang thực hiện',
  kind: FieldKind.toggle,
);
FieldSpec _description(int max) => FieldSpec(
  'description',
  'Mô tả',
  kind: FieldKind.multiline,
  maxLength: max,
);

final profileSectionTypes = <ProfileSectionType>[
  ProfileSectionType(
    key: 'projects',
    path: 'projects',
    title: 'Dự án',
    noun: 'dự án',
    icon: Icons.rocket_launch_outlined,
    primary: 'name',
    secondary: 'role',
    url: 'url',
    fields: [
      const FieldSpec('name', 'Tên dự án', required: true, maxLength: 200),
      const FieldSpec('role', 'Vai trò', maxLength: 128),
      _start,
      _end,
      _current,
      _description(2000),
      const FieldSpec('url', 'Liên kết', kind: FieldKind.url, maxLength: 512),
    ],
  ),
  const ProfileSectionType(
    key: 'certifications',
    path: 'certifications',
    title: 'Chứng chỉ',
    noun: 'chứng chỉ',
    icon: Icons.workspace_premium_outlined,
    primary: 'name',
    secondary: 'issuer',
    url: 'credentialUrl',
    fields: [
      FieldSpec('name', 'Tên chứng chỉ', required: true, maxLength: 200),
      FieldSpec('issuer', 'Đơn vị cấp', maxLength: 200),
      FieldSpec('credentialId', 'Mã chứng chỉ', maxLength: 128),
      FieldSpec(
        'credentialUrl',
        'Liên kết xác thực',
        kind: FieldKind.url,
        maxLength: 512,
      ),
      FieldSpec('issuedOn', 'Ngày cấp', kind: FieldKind.date),
      FieldSpec('expiresOn', 'Ngày hết hạn', kind: FieldKind.date),
    ],
  ),
  const ProfileSectionType(
    key: 'languages',
    path: 'languages',
    title: 'Ngoại ngữ',
    noun: 'ngoại ngữ',
    icon: Icons.translate_rounded,
    primary: 'name',
    secondary: 'level',
    fields: [
      FieldSpec('name', 'Ngôn ngữ', required: true, maxLength: 100),
      FieldSpec(
        'level',
        'Trình độ',
        kind: FieldKind.choice,
        required: true,
        choices: languageLevels,
      ),
    ],
  ),
  ProfileSectionType(
    key: 'awards',
    path: 'awards',
    title: 'Giải thưởng',
    noun: 'giải thưởng',
    icon: Icons.emoji_events_outlined,
    secondary: 'issuer',
    fields: [
      const FieldSpec(
        'title',
        'Tên giải thưởng',
        required: true,
        maxLength: 200,
      ),
      const FieldSpec('issuer', 'Đơn vị trao', maxLength: 200),
      const FieldSpec('awardedOn', 'Ngày trao', kind: FieldKind.date),
      _description(1000),
    ],
  ),
  ProfileSectionType(
    key: 'volunteer',
    path: 'volunteer',
    title: 'Hoạt động cộng đồng',
    noun: 'hoạt động',
    icon: Icons.volunteer_activism_outlined,
    primary: 'organization',
    secondary: 'role',
    fields: [
      const FieldSpec(
        'organization',
        'Tổ chức',
        required: true,
        maxLength: 200,
      ),
      const FieldSpec('role', 'Vai trò', maxLength: 128),
      _start,
      _end,
      _current,
      _description(2000),
    ],
  ),
  ProfileSectionType(
    key: 'publications',
    path: 'publications',
    title: 'Công bố khoa học',
    noun: 'công bố',
    icon: Icons.menu_book_outlined,
    secondary: 'venue',
    url: 'url',
    fields: [
      const FieldSpec('title', 'Tiêu đề', required: true, maxLength: 300),
      const FieldSpec('venue', 'Nơi công bố', maxLength: 200),
      const FieldSpec('publishedOn', 'Ngày công bố', kind: FieldKind.date),
      const FieldSpec('url', 'Liên kết', kind: FieldKind.url, maxLength: 512),
      const FieldSpec('doi', 'DOI', maxLength: 128),
      _description(1000),
    ],
  ),
  const ProfileSectionType(
    key: 'links',
    path: 'links',
    title: 'Liên kết',
    noun: 'liên kết',
    icon: Icons.link_rounded,
    primary: 'label',
    url: 'url',
    fields: [
      FieldSpec('label', 'Tên hiển thị', required: true, maxLength: 50),
      FieldSpec(
        'url',
        'Địa chỉ',
        kind: FieldKind.url,
        required: true,
        maxLength: 512,
      ),
    ],
  ),
];

const customSectionsKey = 'customSections';
const customSectionsPath = 'custom-sections';

const customSectionFields = [
  FieldSpec('title', 'Tên mục', required: true, maxLength: 100),
];

/// Entries of one user-named section.
ProfileSectionType customSectionType(ProfileEntry section) =>
    ProfileSectionType(
      key: 'entries',
      path: '$customSectionsPath/${section.id}/entries',
      title: section.text('title'),
      noun: 'nội dung',
      icon: Icons.bookmark_border_rounded,
      secondary: 'subtitle',
      fields: [
        const FieldSpec('title', 'Tiêu đề', required: true, maxLength: 200),
        const FieldSpec('subtitle', 'Phụ đề', maxLength: 200),
        _start,
        _end,
        _description(2000),
      ],
    );
