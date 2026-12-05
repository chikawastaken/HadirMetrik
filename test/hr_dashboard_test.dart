import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadirmetrik/api.dart';
import 'package:hadirmetrik/screens/hr_main.dart';
import 'package:hadirmetrik/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'support/memory_session_store.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

Map<String, dynamic> _summary({int present = 37, int late = 4}) => {
      'date': '2026-12-05',
      'division_id': null,
      'total_employees': 42,
      'present': present,
      'late': late,
      'absent': 2,
      'on_leave': 3,
      'not_checked_out': 5,
    };

Map<String, dynamic> _trend() => {
      'from': '2026-12-03',
      'to': '2026-12-05',
      'division_id': null,
      'days': [
        {'date': '2026-12-03', 'present': 30, 'late': 0, 'absent': 0, 'on_leave': 0, 'not_checked_out': 0},
        {'date': '2026-12-04', 'present': 35, 'late': 2, 'absent': 0, 'on_leave': 0, 'not_checked_out': 1},
        {'date': '2026-12-05', 'present': 37, 'late': 4, 'absent': 0, 'on_leave': 0, 'not_checked_out': 5},
      ],
    };

Map<String, dynamic> _queue() => {
      'totals': {'attendance_corrections': 2, 'leave_requests': 3, 'task_submissions': 4, 'all': 9},
      'attendance_corrections': [
        {
          'id': 1,
          'employee_id': 7,
          'employee_name': 'Rina Pratiwi',
          'date': '2026-12-04',
          'clock_in': null,
          'reason': 'Lupa clock-out',
        },
      ],
      'leave_requests': [
        {
          'id': 2,
          'employee_id': 8,
          'employee_name': 'Maya Anggraini',
          'request_type': 'cuti',
          'category': 'tahunan',
          'start_date': '2026-12-08',
          'end_date': '2026-12-09',
          'submitted_at': null,
        },
      ],
      'task_submissions': [
        {
          'id': 3,
          'employee_id': 9,
          'employee_name': 'Fajar Nugroho',
          'task_id': 5,
          'task_title': 'Update stok gudang',
          'submitted_at': null,
        },
      ],
    };

MockClient _client({List<Uri>? calls, int summaryStatus = 200}) => MockClient((request) async {
      calls?.add(request.url);
      final path = request.url.path;
      if (path.endsWith('/hr/employees/create-options')) {
        return _json({
          'success': true,
          'data': {
            'divisions': [
              {'id': 3, 'name': 'Operasional'},
            ],
          },
        });
      }
      if (path.endsWith('/hr/dashboard/summary')) {
        if (summaryStatus != 200) {
          return _json({'success': false, 'message': 'Server sedang sibuk.'}, summaryStatus);
        }
        return _json({'success': true, 'data': _summary()});
      }
      if (path.endsWith('/hr/dashboard/attendance-trend')) {
        return _json({'success': true, 'data': _trend()});
      }
      if (path.endsWith('/hr/dashboard/approval-queue')) {
        return _json({'success': true, 'data': _queue()});
      }
      return _json({'success': false, 'message': 'Not found'}, 404);
    });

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

  testWidgets('renders real summary and approval totals', (tester) async {
    Api.client = _client();

    await tester.pumpWidget(const MaterialApp(home: HrDashboard()));
    await tester.pumpAndSettle();

    expect(find.text('37'), findsOneWidget);
    expect(find.text('4'), findsWidgets);
    expect(find.text('42 karyawan'), findsOneWidget);
    expect(find.text('Antrean persetujuan'), findsOneWidget);
    expect(find.text('9 item'), findsOneWidget);
    expect(find.text('Tren keterlambatan'), findsOneWidget);
  });

  testWidgets('period changes and division filter resend the right query params', (tester) async {
    final calls = <Uri>[];
    Api.client = _client(calls: calls);

    await tester.pumpWidget(const MaterialApp(home: HrDashboard()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Minggu Ini'));
    await tester.pumpAndSettle();

    final weekTrend = calls.lastWhere((uri) => uri.path.endsWith('/hr/dashboard/attendance-trend'));
    final from = DateTime.parse(weekTrend.queryParameters['from']!);
    final to = DateTime.parse(weekTrend.queryParameters['to']!);
    expect(to.difference(from).inDays, 6);

    await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operasional'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    final filtered = calls.lastWhere((uri) => uri.path.endsWith('/hr/dashboard/summary'));
    expect(filtered.queryParameters['division_id'], '3');
    expect(filtered.queryParameters['date'], isNotNull);
  });

  testWidgets('shows a retry banner on error and no mock numbers', (tester) async {
    Api.client = _client(summaryStatus: 500);

    await tester.pumpWidget(const MaterialApp(home: HrDashboard()));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat dashboard'), findsOneWidget);
    expect(find.text('Server sedang sibuk.'), findsOneWidget);
    expect(find.text('186'), findsNothing);
  });
}
