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

  test('sends date and division filters to the summary endpoint', () async {
    late Uri captured;
    Api.client = MockClient((request) async {
      captured = request.url;
      return _json({'success': true, 'data': {'present': 1}});
    });

    final data = await Api.hrDashboardSummary(date: '2026-12-05', divisionId: 3);

    expect(captured.path, '/api/v1/hr/dashboard/summary');
    expect(captured.queryParameters, {'date': '2026-12-05', 'division_id': '3'});
    expect(data['present'], 1);
  });

  test('omits empty filters from the summary endpoint', () async {
    late Uri captured;
    Api.client = MockClient((request) async {
      captured = request.url;
      return _json({'success': true, 'data': {}});
    });

    await Api.hrDashboardSummary();

    expect(captured.path, '/api/v1/hr/dashboard/summary');
    expect(captured.hasQuery, isFalse);
  });

  test('sends the trend range and division', () async {
    late Uri captured;
    Api.client = MockClient((request) async {
      captured = request.url;
      return _json({'success': true, 'data': {'days': []}});
    });

    await Api.hrDashboardTrend(from: '2026-12-01', to: '2026-12-05', divisionId: 3);

    expect(captured.path, '/api/v1/hr/dashboard/attendance-trend');
    expect(captured.queryParameters, {
      'from': '2026-12-01',
      'to': '2026-12-05',
      'division_id': '3',
    });
  });

  test('reads the approval queue and employee options', () async {
    final paths = <String>[];
    Api.client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path.endsWith('approval-queue')) {
        return _json({
          'success': true,
          'data': {
            'totals': {'all': 0},
            'attendance_corrections': [],
            'leave_requests': [],
            'task_submissions': [],
          },
        });
      }
      return _json({
        'success': true,
        'data': {
          'divisions': [
            {'id': 3, 'name': 'Operasional'},
          ],
        },
      });
    });

    final queue = await Api.hrDashboardApprovalQueue(divisionId: 3);
    final options = await Api.hrEmployeeOptions();

    expect(paths, ['/api/v1/hr/dashboard/approval-queue', '/api/v1/hr/employees/create-options']);
    expect(queue['totals']['all'], 0);
    expect((options['divisions'] as List).single['name'], 'Operasional');
  });
}
