import 'package:flutter_test/flutter_test.dart';
import 'package:hadirmetrik/models/salary_statement.dart';

void main() {
  group('SalaryStatementSummary.fromJson', () {
    test('maps the published statement envelope and formats the period', () {
      final summary = SalaryStatementSummary.fromJson({
        'id': 17,
        'period': '2026-10',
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
        'total_earnings': '5750000.00',
        'total_deductions': '52000.00',
        'net_salary': '5698000.00',
        'flags': ['manual_adjustment'],
        'reviewed_at': '2026-10-23T09:00:00+07:00',
        'published_at': '2026-10-24T10:00:00+07:00',
      });

      expect(summary.id, 17);
      expect(summary.periodLabel, 'Oktober 2026');
      expect(summary.payDateLabel, 'Dibayar 25 Okt 2026');
      expect(summary.employee?.employeeNumber, 'HM-0247');
      expect(summary.totalEarnings, 5750000);
      expect(summary.totalDeductions, 52000);
      expect(summary.netSalary, 5698000);
      expect(summary.flags, ['manual_adjustment']);
      expect(summary.publishedAt, DateTime.parse('2026-10-24T10:00:00+07:00'));
    });

    test('keeps a missing employee and pay date safe', () {
      final summary = SalaryStatementSummary.fromJson({
        'id': 18,
        'period': '2026-09',
        'pay_date': null,
        'employee': null,
        'status': 'published',
        'currency': 'IDR',
        'net_salary': '0.00',
      });

      expect(summary.employee, isNull);
      expect(summary.payDate, isNull);
      expect(summary.payDateLabel, 'Tanggal bayar belum tersedia');
      expect(summary.netSalary, 0);
    });
  });

  group('SalaryStatementDetail.fromJson', () {
    test('maps earnings and deductions to a payslip', () {
      final detail = SalaryStatementDetail.fromJson({
        'id': 17,
        'period': '2026-10',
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
        'total_earnings': '5750000.00',
        'total_deductions': '52000.00',
        'net_salary': '5698000.00',
        'flags': [],
        'published_at': '2026-10-24T10:00:00+07:00',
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
          {
            'id': 2,
            'kind': 'earning',
            'code': 'TRANSPORT',
            'label': 'Tunjangan Transport',
            'explanation': null,
            'quantity': '22.00',
            'rate': '25000.00',
            'amount': '550000.00',
            'source': 'compensation',
            'source_ref': null,
            'sort_order': 2,
          },
        ],
        'deductions': [
          {
            'id': 3,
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
      });

      expect(detail.summary.periodLabel, 'Oktober 2026');
      expect(detail.earnings, hasLength(2));
      expect(detail.deductions, hasLength(1));
      expect(detail.earnings[1].note, '22 x Rp 25.000');

      final slip = detail.toPayslip();
      expect(slip.month, 'Oktober 2026');
      expect(slip.paid, 'Dibayar 25 Okt 2026');
      expect(slip.earnings, hasLength(2));
      expect(slip.deductions, hasLength(1));
      expect(slip.gross, 5750000);
      expect(slip.cut, 52000);
      expect(slip.net, 5698000);
      expect(slip.final_, isTrue);
      expect(slip.publishedAt, DateTime.parse('2026-10-24T10:00:00+07:00'));
    });
  });
}
