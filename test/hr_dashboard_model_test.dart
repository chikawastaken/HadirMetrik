import 'package:flutter_test/flutter_test.dart';
import 'package:hadirmetrik/models/hr_dashboard.dart';

void main() {
  test('parses summary with numeric strings and nulls', () {
    final summary = DashboardSummary.fromJson({
      'date': '2026-12-05',
      'division_id': 3,
      'total_employees': '42',
      'present': 37,
      'late': '4',
      'absent': 2,
      'on_leave': 3,
      'not_checked_out': 5,
    });

    expect(summary.totalEmployees, 42);
    expect(summary.present, 37);
    expect(summary.late, 4);
    expect(summary.divisionId, 3);
    expect(summary.dateValue, DateTime(2026, 12, 5));
  });

  test('defaults missing summary fields to zero', () {
    final summary = DashboardSummary.fromJson({'date': '2026-12-05'});

    expect(summary.totalEmployees, 0);
    expect(summary.divisionId, isNull);
    expect(summary.notCheckedOut, 0);
  });

  test('parses trend days and queue lists', () {
    final trend = AttendanceTrend.fromJson({
      'from': '2026-12-04',
      'to': '2026-12-05',
      'division_id': null,
      'days': [
        {'date': '2026-12-04', 'present': 1, 'late': 0, 'absent': 0, 'on_leave': 0, 'not_checked_out': 0},
        {'date': '2026-12-05', 'present': 2, 'late': 1, 'absent': 0, 'on_leave': 0, 'not_checked_out': 1},
      ],
    });
    expect(trend.days, hasLength(2));
    expect(trend.days.last.present, 2);
    expect(trend.days.last.notCheckedOut, 1);

    final queue = ApprovalQueue.fromJson({
      'totals': {'attendance_corrections': 1, 'leave_requests': 1, 'task_submissions': 1, 'all': 3},
      'attendance_corrections': [
        {'id': 1, 'employee_id': 7, 'employee_name': 'Rina', 'date': '2026-12-04', 'clock_in': null, 'reason': 'Lupa'},
      ],
      'leave_requests': [
        {
          'id': 2,
          'employee_id': 7,
          'employee_name': 'Rina',
          'request_type': 'cuti',
          'category': 'tahunan',
          'start_date': '2026-12-08',
          'end_date': '2026-12-09',
          'submitted_at': null,
        },
      ],
      'task_submissions': [
        {'id': 3, 'employee_id': 7, 'employee_name': 'Rina', 'task_id': 5, 'task_title': 'Stok', 'submitted_at': null},
      ],
    });

    expect(queue.totals.all, 3);
    expect(queue.attendanceCorrections.single.reason, 'Lupa');
    expect(queue.leaveRequests.single.leaveLabel, 'Cuti · 2026-12-08 – 2026-12-09');
    expect(queue.taskSubmissions.single.taskTitle, 'Stok');
  });

  test('tolerates an empty queue payload', () {
    final queue = ApprovalQueue.fromJson({});

    expect(queue.totals.all, 0);
    expect(queue.attendanceCorrections, isEmpty);
    expect(queue.leaveRequests, isEmpty);
    expect(queue.taskSubmissions, isEmpty);
  });
}
