import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/features/cv/data/repositories/api_cv_repository.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter({this.status = 200, this.body = '{}', this.headers = const {}});

  final int status;
  final String body;
  final Map<String, List<String>> headers;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiCvRepository _repository(_Adapter adapter, {bool mocks = false}) =>
    ApiCvRepository(
      dio: Dio()..httpClientAdapter = adapter,
      enableMockFallback: mocks,
    );

void main() {
  test('reads the CV and its templates', () async {
    final cv = await _repository(
      _Adapter(
        body: jsonEncode({
          'locale': 'en',
          'personal': {'fullName': 'An'},
          'documentVersion': 3,
        }),
      ),
    ).getCv();
    final catalog = await _repository(
      _Adapter(
        body: jsonEncode({
          'templates': [
            {'code': 'ats-single', 'name': 'ATS'},
          ],
          'sections': ['skills'],
        }),
      ),
    ).getTemplates();

    expect((cv.locale, cv.fullName, cv.documentVersion), ('en', 'An', 3));
    expect(catalog.templates.single.code, 'ats-single');
    expect(catalog.sections, ['skills']);
  });

  test(
    'falls back to the mock CV only for server failures with mocks',
    () async {
      final fallback = await _repository(
        _Adapter(status: 503),
        mocks: true,
      ).getCv();

      expect(fallback.sections, isNotEmpty);
      await expectLater(
        _repository(_Adapter(status: 503)).getCv(),
        throwsA(isA<DioException>()),
      );
    },
  );

  test('reads supplements', () async {
    final items = await _repository(
      _Adapter(
        body: jsonEncode([
          {
            'id': 's1',
            'sectionType': 'skills',
            'title': 'Rust',
            'payloadJson': '{"level":"advanced"}',
            'isPromoted': true,
          },
        ]),
      ),
    ).getSupplements();

    expect(items.single.values['title'], 'Rust');
    expect(items.single.payload, {'level': 'advanced'});
    expect(items.single.isPromoted, isTrue);
  });

  test('sends every write to its route', () async {
    final adapter = _Adapter();
    final repository = _repository(adapter);

    await repository.updateConfig(templateCode: 'ats-single', version: 2);
    await repository.createSupplement({'title': 'Rust'});
    await repository.updateSupplement('s1', {'title': 'Go'});
    await repository.deleteSupplement('s1');
    await repository.promoteSupplement('s1');

    expect(
      [for (final r in adapter.requests) '${r.method} ${r.path}'],
      [
        'PUT /api/cv',
        'POST /api/cv/supplements',
        'PUT /api/cv/supplements/s1',
        'DELETE /api/cv/supplements/s1',
        'POST /api/cv/supplements/s1/promote',
      ],
    );
    expect(adapter.requests.first.data, {
      'templateCode': 'ats-single',
      'version': 2,
    });
  });

  test('reports a refused write as a SaveFailure', () async {
    await expectLater(
      _repository(_Adapter(status: 409)).updateConfig(locale: 'vi'),
      throwsA(isA<SaveFailure>()),
    );
  });

  test('names an exported file from the response, else by format', () async {
    final named = await _repository(
      _Adapter(
        body: 'pdf',
        headers: {
          'content-disposition': ['attachment; filename="an-cv.pdf"'],
        },
      ),
    ).export('pdf');
    final unnamed = await _repository(
      _Adapter(body: '# CV'),
    ).export('markdown');

    expect(named.name, 'an-cv.pdf');
    expect(unnamed.name, 'cv.md');
    await expectLater(
      _repository(_Adapter(status: 503)).export('pdf'),
      throwsA(isA<SaveFailure>()),
    );
  });
}
