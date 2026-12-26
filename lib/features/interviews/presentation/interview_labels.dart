import 'package:flutter/material.dart';

const interviewModeLabels = {
  'online': 'Trực tuyến',
  'onsite': 'Tại văn phòng',
  'phone': 'Điện thoại',
};

const recommendationLabels = {
  'StrongNo': 'Không nên tuyển',
  'No': 'Nghiêng về không',
  'Yes': 'Nghiêng về có',
  'StrongYes': 'Rất nên tuyển',
};

String interviewModeLabel(String mode) =>
    interviewModeLabels[mode.toLowerCase()] ?? 'Khác';

IconData interviewModeIcon(String mode) => switch (mode.toLowerCase()) {
  'onsite' => Icons.location_on_outlined,
  'phone' => Icons.phone_outlined,
  _ => Icons.videocam_outlined,
};

/// The device offset as `GMT+7`.
String gmtLabel(DateTime value) {
  final offset = value.toLocal().timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final minutes = offset.inMinutes.abs() % 60;
  return 'GMT$sign${offset.inHours.abs()}${minutes == 0 ? '' : ':$minutes'}';
}

/// Names the zone the times are shown in, so nobody has to guess.
String timeZoneLabel(DateTime value) =>
    value.toLocal().timeZoneOffset == const Duration(hours: 7)
    ? 'giờ Việt Nam (${gmtLabel(value)})'
    : 'giờ thiết bị (${gmtLabel(value)})';
