int _int(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return num.tryParse(value)?.toInt() ?? 0;
  return 0;
}

int? _intOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  if (value is String) return num.tryParse(value)?.toInt();
  return null;
}

String _string(dynamic value) => value?.toString() ?? '';

String? _stringOrNull(dynamic value) {
  final text = value?.toString();
  return text == null || text.isEmpty ? null : text;
}

DateTime? _date(dynamic value) => value is String ? DateTime.tryParse(value) : null;

class DashboardSummary {
  const DashboardSummary({
    required this.date,
    required this.totalEmployees,
    required this.present,
    required this.late,
    required this.absent,
    required this.onLeave,
    required this.notCheckedOut,
    this.divisionId,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) => DashboardSummary(
        date: _string(json['date']),
        divisionId: _intOrNull(json['division_id']),
        totalEmployees: _int(json['total_employees']),
        present: _int(json['present']),
        late: _int(json['late']),
        absent: _int(json['absent']),
        onLeave: _int(json['on_leave']),
        notCheckedOut: _int(json['not_checked_out']),
      );

  final String date;
  final int? divisionId;
  final int totalEmployees, present, late, absent, onLeave, notCheckedOut;

  DateTime? get dateValue => DateTime.tryParse(date);
}

class AttendanceTrendPoint {
  const AttendanceTrendPoint({
    required this.date,
    required this.present,
    required this.late,
    required this.absent,
    required this.onLeave,
    required this.notCheckedOut,
  });

  factory AttendanceTrendPoint.fromJson(Map<String, dynamic> json) => AttendanceTrendPoint(
        date: _string(json['date']),
        present: _int(json['present']),
        late: _int(json['late']),
        absent: _int(json['absent']),
        onLeave: _int(json['on_leave']),
        notCheckedOut: _int(json['not_checked_out']),
      );

  final String date;
  final int present, late, absent, onLeave, notCheckedOut;

  DateTime? get dateValue => DateTime.tryParse(date);
}

class AttendanceTrend {
  const AttendanceTrend({
    required this.from,
    required this.to,
    required this.days,
    this.divisionId,
  });

  factory AttendanceTrend.fromJson(Map<String, dynamic> json) => AttendanceTrend(
        from: _string(json['from']),
        to: _string(json['to']),
        divisionId: _intOrNull(json['division_id']),
        days: [
          for (final day in (json['days'] as List? ?? const []))
            AttendanceTrendPoint.fromJson((day as Map).cast<String, dynamic>()),
        ],
      );

  final String from, to;
  final int? divisionId;
  final List<AttendanceTrendPoint> days;
}

class ApprovalTotals {
  const ApprovalTotals({
    required this.attendanceCorrections,
    required this.leaveRequests,
    required this.taskSubmissions,
    required this.all,
  });

  factory ApprovalTotals.fromJson(Map<String, dynamic> json) => ApprovalTotals(
        attendanceCorrections: _int(json['attendance_corrections']),
        leaveRequests: _int(json['leave_requests']),
        taskSubmissions: _int(json['task_submissions']),
        all: _int(json['all']),
      );

  final int attendanceCorrections, leaveRequests, taskSubmissions, all;
}

class ApprovalItem {
  const ApprovalItem({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    this.date,
    this.clockIn,
    this.reason,
    this.requestType,
    this.category,
    this.startDate,
    this.endDate,
    this.taskId,
    this.taskTitle,
    this.submittedAt,
  });

  factory ApprovalItem.fromJson(Map<String, dynamic> json) => ApprovalItem(
        id: _int(json['id']),
        employeeId: _int(json['employee_id']),
        employeeName: _string(json['employee_name']),
        date: _stringOrNull(json['date']),
        clockIn: _date(json['clock_in']),
        reason: _stringOrNull(json['reason']),
        requestType: _stringOrNull(json['request_type']),
        category: _stringOrNull(json['category']),
        startDate: _stringOrNull(json['start_date']),
        endDate: _stringOrNull(json['end_date']),
        taskId: _intOrNull(json['task_id']),
        taskTitle: _stringOrNull(json['task_title']),
        submittedAt: _date(json['submitted_at']),
      );

  final int id, employeeId;
  final String employeeName;
  final String? date, reason, requestType, category, startDate, endDate, taskTitle;
  final DateTime? clockIn, submittedAt;
  final int? taskId;

  String get leaveLabel {
    final type = requestType == 'izin' ? 'Izin' : 'Cuti';
    final window = startDate == null
        ? ''
        : endDate == null || endDate == startDate
            ? ' · $startDate'
            : ' · $startDate – $endDate';
    return '$type$window';
  }
}

class ApprovalQueue {
  const ApprovalQueue({
    required this.totals,
    required this.attendanceCorrections,
    required this.leaveRequests,
    required this.taskSubmissions,
  });

  factory ApprovalQueue.fromJson(Map<String, dynamic> json) => ApprovalQueue(
        totals: ApprovalTotals.fromJson((json['totals'] as Map? ?? const {}).cast<String, dynamic>()),
        attendanceCorrections: _items(json['attendance_corrections']),
        leaveRequests: _items(json['leave_requests']),
        taskSubmissions: _items(json['task_submissions']),
      );

  static List<ApprovalItem> _items(dynamic value) => [
        for (final item in (value as List? ?? const []))
          ApprovalItem.fromJson((item as Map).cast<String, dynamic>()),
      ];

  final ApprovalTotals totals;
  final List<ApprovalItem> attendanceCorrections, leaveRequests, taskSubmissions;
}
