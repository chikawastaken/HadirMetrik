import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadirmetrik/api.dart';
import 'package:hadirmetrik/models/salary_statement.dart';
import 'package:hadirmetrik/screens/me.dart';
import 'package:hadirmetrik/session.dart';
import 'package:hadirmetrik/state.dart';
import 'package:hadirmetrik/theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/memory_session_store.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

Map<String, dynamic> _summary({int id = 17, String period = '2026-10'}) => {
      'id': id,
      'period': period,
      'pay_date': '2026-10-25',
      'employee': {
        'id': 3,
        'name': 'Rina Pratiwi',
        'employee_number': 'HM-0247',
        'division': 'Operasional',
      },
      'status': 'published',
      'currency': 'IDR',
      'version': 1,
      'total_earnings': '5200000.00',
      'total_deductions': '52000.00',
      'net_salary': '5148000.00',
      'flags': [],
      'reviewed_at': '2026-10-23T09:00:00+07:00',
      'published_at': '2026-10-24T10:00:00+07:00',
    };

Map<String, dynamic> _detail({int id = 17, String period = '2026-10'}) => {
      ..._summary(id: id, period: period),
      'earnings': [
        {
          'id': 1,
          'kind': 'earning',
          'code': 'BASIC_SALARY',
          'label': 'Gaji Pokok',
          'explanation': 'Sesuai kontrak',
          'quantity': null,
          'rate': null,
          'amount': '5200000.00',
          'source': 'compensation',
          'source_ref': null,
          'sort_order': 1,
        },
      ],
      'deductions': [
        {
          'id': 2,
          'kind': 'deduction',
          'code': 'BPJS',
          'label': 'BPJS Kesehatan',
          'explanation': '1% dari gaji pokok',
          'quantity': null,
          'rate': null,
          'amount': '52000.00',
          'source': 'compensation',
          'source_ref': null,
          'sort_order': 1,
        },
      ],
    };

Widget _app() => MaterialApp(theme: buildTheme(), home: const Pay());

void main() {
  setUp(() {
    Session.store = MemorySessionStore();
    Api.token = 'token';
    Api.onSessionExpired = null;
    app.hideSalary = false;
  });

  tearDown(() {
    Api.client = http.Client();
    Api.token = null;
    Api.onSessionExpired = null;
    Session.store = SecureSessionStore();
    app.hideSalary = true;
  });

  testWidgets('shows the published statement and its components from the API', (tester) async {
    final paths = <String>[];
    Api.client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path == '/api/v1/salary-statements') {
        return _json({
          'success': true,
          'data': {
            'statements': [_summary()],
          },
        });
      }
      if (request.url.path == '/api/v1/salary-statements/17') {
        return _json({
          'success': true,
          'data': {'statement': _detail()},
        });
      }
      return _json({'success': false, 'message': 'Tidak ditemukan.'}, 404);
    });

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(paths, containsAll(['/api/v1/salary-statements', '/api/v1/salary-statements/17']));
    expect(find.text('Oktober 2026'), findsWidgets);
    expect(find.text('Take-home pay'), findsOneWidget);
    expect(find.text('Rp 5.148.000'), findsWidgets);
    expect(find.text('Gaji Pokok'), findsWidgets);
    expect(find.text('Sesuai kontrak'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('BPJS Kesehatan'), 300);
    expect(find.text('BPJS Kesehatan'), findsOneWidget);
  });

  testWidgets('opens one historical slip with server components', (tester) async {
    final summary = SalaryStatementSummary.fromJson(_summary());
    Api.client = MockClient((request) async {
      expect(request.url.path, '/api/v1/salary-statements/17');
      return _json({
        'success': true,
        'data': {'statement': _detail()},
      });
    });

    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: SalarySlipScreen(summary)));
    await tester.pumpAndSettle();

    expect(find.text('SLIP GAJI Oktober 2026'), findsOneWidget);
    expect(find.text('Gaji bersih'), findsOneWidget);
    expect(find.text('Rp 5.148.000'), findsOneWidget);
    expect(find.textContaining('Dipublikasikan'), findsOneWidget);
  });

  testWidgets('downloads a published slip through the signed PDF URL', (tester) async {
    final summary = SalaryStatementSummary.fromJson(_summary());
    Uri? opened;
    final paths = <String>[];
    Api.client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path == '/api/v1/salary-statements/17') {
        return _json({
          'success': true,
          'data': {'statement': _detail()},
        });
      }
      if (request.url.path == '/api/v1/salary-statements/17/pdf') {
        return _json({
          'success': true,
          'data': {
            'url': 'https://hadirmetrik.test/api/v1/salary-statements/17/pdf/download?signature=abc',
            'expires_at': '2026-12-02T10:10:00+07:00',
          },
        });
      }
      return _json({'success': false, 'message': 'Tidak ditemukan.'}, 404);
    });

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: SalarySlipScreen(summary, openUrl: (uri) async {
        opened = uri;
        return true;
      }),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Unduh PDF'), 300);
    await tester.ensureVisible(find.text('Unduh PDF'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unduh PDF'));
    await tester.pumpAndSettle();

    expect(paths, contains('/api/v1/salary-statements/17/pdf'));
    expect(opened, Uri.parse('https://hadirmetrik.test/api/v1/salary-statements/17/pdf/download?signature=abc'));
  });

  testWidgets('shows an empty state when no slip has been published', (tester) async {
    Api.client = MockClient((request) async => _json({
          'success': true,
          'data': {'statements': []},
        }));

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada slip gaji'), findsOneWidget);
    expect(find.textContaining('HR mempublikasikan'), findsOneWidget);
  });

  testWidgets('shows an error with retry when the list cannot be loaded', (tester) async {
    Api.client = MockClient((request) async => _json({
          'success': false,
          'message': 'Server sedang sibuk.',
        }, 500));

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat slip gaji'), findsOneWidget);
    expect(find.text('Server sedang sibuk.'), findsOneWidget);
    expect(find.text('Muat ulang'), findsOneWidget);
  });
}
