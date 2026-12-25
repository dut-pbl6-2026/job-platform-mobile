import 'dart:convert';

import 'package:flutter/foundation.dart';

String? _text(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

List<T> _list<T>(Object? raw, T Function(Map<String, dynamic> json) parse) => [
  if (raw is List)
    for (final item in raw.whereType<Map>())
      parse(Map<String, dynamic>.from(item)),
];

Map<String, String> _stringMap(Object? raw) => {
  if (raw is Map)
    for (final entry in raw.entries)
      if (entry.value != null) entry.key.toString(): entry.value.toString(),
};

@immutable
class CvEntry {
  final String id;
  final String source;
  final String title;
  final String? subtitle;
  final String? description;
  final String? startDate;
  final String? endDate;
  final bool isCurrent;
  final String? url;
  final Map<String, String> meta;

  const CvEntry({
    required this.id,
    required this.source,
    required this.title,
    this.subtitle,
    this.description,
    this.startDate,
    this.endDate,
    this.isCurrent = false,
    this.url,
    this.meta = const {},
  });

  bool get isSupplement => source == 'supplement';

  factory CvEntry.fromJson(Map<String, dynamic> json) => CvEntry(
    id: (json['id'] ?? '').toString(),
    source: (json['source'] ?? 'profile').toString(),
    title: (json['title'] ?? '').toString(),
    subtitle: _text(json['subtitle']),
    description: _text(json['description']),
    startDate: _text(json['startDate']),
    endDate: _text(json['endDate']),
    isCurrent: json['isCurrent'] == true,
    url: _text(json['url']),
    meta: _stringMap(json['meta']),
  );
}

@immutable
class CvSection {
  final String type;
  final String title;
  final List<CvEntry> items;

  const CvSection({
    required this.type,
    required this.title,
    this.items = const [],
  });

  factory CvSection.fromJson(Map<String, dynamic> json) => CvSection(
    type: (json['type'] ?? '').toString(),
    title: (json['title'] ?? '').toString(),
    items: _list(json['items'], CvEntry.fromJson),
  );
}

@immutable
class CvModel {
  final String locale;
  final String fullName;
  final String? headline;
  final String? phone;
  final String? address;
  final String? dateOfBirth;
  final String templateCode;
  final String templateName;
  final String styleJson;
  final List<String> sectionOrder;
  final List<CvSection> sections;
  final int documentVersion;

  const CvModel({
    required this.locale,
    required this.fullName,
    this.headline,
    this.phone,
    this.address,
    this.dateOfBirth,
    this.templateCode = '',
    this.templateName = '',
    this.styleJson = '{}',
    this.sectionOrder = const [],
    this.sections = const [],
    this.documentVersion = 0,
  });

  factory CvModel.fromJson(Map<String, dynamic> json) {
    final personal = json['personal'];
    final map = personal is Map
        ? Map<String, dynamic>.from(personal)
        : const <String, dynamic>{};
    final template = json['template'];
    final order = json['sectionOrder'];

    return CvModel(
      locale: (json['locale'] ?? 'vi').toString(),
      fullName: (map['fullName'] ?? '').toString(),
      headline: _text(map['headline']),
      phone: _text(map['phone']),
      address: _text(map['address']),
      dateOfBirth: _text(map['dateOfBirth']),
      templateCode: template is Map ? '${template['code'] ?? ''}' : '',
      templateName: template is Map ? '${template['name'] ?? ''}' : '',
      styleJson: template is Map ? '${template['styleJson'] ?? '{}'}' : '{}',
      sectionOrder: order is List
          ? [for (final key in order) '$key']
          : const [],
      sections: _list(json['sections'], CvSection.fromJson),
      documentVersion: (json['documentVersion'] as num?)?.toInt() ?? 0,
    );
  }

  /// [styleJson] as a map; anything unreadable is an empty style.
  Map<String, Object?> get style {
    try {
      final decoded = jsonDecode(styleJson);
      return decoded is Map ? Map<String, Object?>.from(decoded) : {};
    } on FormatException {
      return {};
    }
  }
}

@immutable
class CvTemplate {
  const CvTemplate({required this.code, required this.name});

  final String code;
  final String name;

  factory CvTemplate.fromJson(Map<String, dynamic> json) =>
      CvTemplate(code: '${json['code']}', name: '${json['name'] ?? ''}');
}

@immutable
class CvCatalog {
  const CvCatalog({this.templates = const [], this.sections = const []});

  final List<CvTemplate> templates;

  /// Every section key the CV can hold.
  final List<String> sections;

  factory CvCatalog.fromJson(Map<String, dynamic> json) => CvCatalog(
    templates: _list(json['templates'], CvTemplate.fromJson),
    sections: [
      if (json['sections'] is List)
        for (final key in json['sections'] as List) '$key',
    ],
  );
}

/// Content that exists only in the CV until it is saved to the profile.
@immutable
class CvSupplement {
  const CvSupplement({
    required this.id,
    required this.sectionType,
    required this.values,
    this.payload = const {},
    this.isPromoted = false,
  });

  final String id;
  final String sectionType;

  /// `title`, `subtitle`, dates, `isCurrent`, `description` and `url`.
  final Map<String, Object?> values;
  final Map<String, String> payload;
  final bool isPromoted;

  factory CvSupplement.fromJson(Map<String, dynamic> json) {
    Object? payload;
    try {
      payload = jsonDecode('${json['payloadJson'] ?? '{}'}');
    } on FormatException {
      payload = null;
    }
    return CvSupplement(
      id: '${json['id']}',
      sectionType: '${json['sectionType']}',
      values: {
        for (final key in const [
          'title',
          'subtitle',
          'startDate',
          'endDate',
          'isCurrent',
          'description',
          'url',
        ])
          key: json[key],
      },
      payload: _stringMap(payload),
      isPromoted: json['isPromoted'] == true,
    );
  }
}

@immutable
class CvFile {
  const CvFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}
