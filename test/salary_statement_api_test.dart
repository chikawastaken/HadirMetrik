import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hadirmetrik/api.dart';
import 'package:hadirmetrik/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/memory_session_store.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  setUp(() {
    Session.store = MemorySessionStore();
    Api.onSessionExpired = null;
  });

  tearDown(() {
    Api.client = http.Client();
    Api.token = null;
    Api.onSessionExpired = null;
    Session.store = SecureSessionStore();
  });

  test('salaryStatements reads the employee list endpoint', () async {
    Api.client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/salary-statements');
      return _json({
        'success': true,
        'data': {
          'statements': [
            {'id': 17, 'period': '2026-10', 'status': 'published', 'net_salary': '5698000.00'},
          ],
        },
      });
    });

    final data = await Api.salaryStatements();

    expect(data['statements'], hasLength(1));
    expect((data['statements'] as List).first['id'], 17);
  });

  test('salaryStatement reads one detail endpoint by id', () async {
    Api.client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/salary-statements/17');
      return _json({
        'success': true,
        'data': {
          'statement': {
            'id': 17,
            'status': 'published',
            'earnings': [],
            'deductions': [],
          },
        },
      });
    });

    final data = await Api.salaryStatement(17);

    expect(data['statement']['id'], 17);
  });

  test('salaryStatementPdf asks for a signed URL for one statement', () async {
    Api.client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/salary-statements/17/pdf');
      return _json({
        'success': true,
        'data': {
          'url': 'https://hadirmetrik.test/api/v1/salary-statements/17/pdf/download?signature=abc',
          'expires_at': '2026-12-02T10:10:00+07:00',
        },
      });
    });

    final data = await Api.salaryStatementPdf(17);

    expect(data['url'], contains('/salary-statements/17/pdf/download'));
    expect(data['expires_at'], isNotNull);
  });

  test('a 401 on the slip list notifies the global session expiry handler', () async {
    final expired = Completer<void>();
    Api.token = 'expired';
    Api.onSessionExpired = () async {
      if (!expired.isCompleted) expired.complete();
    };
    Api.client = MockClient((request) async => _json({
          'success': false,
          'message': 'Unauthenticated.',
        }, 401));

    await expectLater(
      Api.salaryStatements(),
      throwsA(isA<ApiError>()
          .having((e) => e.statusCode, 'statusCode', 401)
          .having((e) => e.message, 'message', 'Unauthenticated.')),
    );
    await expired.future.timeout(const Duration(seconds: 1));
  });
}
