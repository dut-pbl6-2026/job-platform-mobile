import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/features/collaboration/domain/models/mention_text.dart';

void main() {
  const lan = '11111111-1111-1111-1111-111111111111';
  const lanAnh = '22222222-2222-2222-2222-222222222222';

  test('hides ids from the reader and restores them on save', () {
    const body = 'Nhờ @[Lan](11111111-1111-1111-1111-111111111111) xem';
    final decoded = decodeMentions(body);

    expect(decoded.text, 'Nhờ @Lan xem');
    expect(encodeMentions(decoded.text, decoded.mentions), body);
  });

  test('prefers the longest name', () {
    expect(
      encodeMentions('@Lan Anh và @Lan', {'Lan': lan, 'Lan Anh': lanAnh}),
      '@[Lan Anh]($lanAnh) và @[Lan]($lan)',
    );
  });
}
