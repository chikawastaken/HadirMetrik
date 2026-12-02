import '../data.dart';

double _number(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

DateTime? _date(dynamic value) => value is String ? DateTime.tryParse(value) : null;

String _quantity(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(2);

class SalaryEmployee {
  const SalaryEmployee({
    required this.id,
    required this.name,
    required this.employeeNumber,
    this.division,
  });

  factory SalaryEmployee.fromJson(Map<String, dynamic> json) => SalaryEmployee(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        employeeNumber: json['employee_number'] as String? ?? '',
        division: json['division'] as String?,
      );

  final int id;
  final String name, employeeNumber;
  final String? division;
}

class SalaryComponent {
  const SalaryComponent({
    required this.id,
    required this.kind,
    required this.code,
    required this.label,
    required this.amount,
    required this.source,
    required this.sortOrder,
    this.explanation,
    this.quantity,
    this.rate,
    this.sourceRef,
  });

  factory SalaryComponent.fromJson(Map<String, dynamic> json) => SalaryComponent(
        id: (json['id'] as num?)?.toInt() ?? 0,
        kind: json['kind'] as String? ?? '',
        code: json['code'] as String? ?? '',
        label: json['label'] as String? ?? '',
        explanation: json['explanation'] as String?,
        quantity: json['quantity'] == null ? null : _number(json['quantity']),
        rate: json['rate'] == null ? null : _number(json['rate']),
        amount: _number(json['amount']),
        source: json['source'] as String? ?? '',
        sourceRef: json['source_ref'] as String?,
        sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      );

  final int id;
  final String kind, code, label, source;
  final String? explanation, sourceRef;
  final double? quantity, rate;
  final double amount;
  final int sortOrder;

  String get note {
    final text = explanation?.trim();
    if (text != null && text.isNotEmpty) return text;
    if (quantity != null && rate != null) {
      return '${_quantity(quantity!)} x ${rp(rate!.round())}';
    }
    if (rate != null) return 'Tarif ${rp(rate!.round())}';
    return '';
  }
}

class SalaryStatementSummary {
  const SalaryStatementSummary({
    required this.id,
    required this.period,
    required this.status,
    required this.currency,
    required this.version,
    required this.totalEarnings,
    required this.totalDeductions,
    required this.netSalary,
    required this.flags,
    this.payDate,
    this.employee,
    this.reviewedAt,
    this.publishedAt,
  });

  factory SalaryStatementSummary.fromJson(Map<String, dynamic> json) => SalaryStatementSummary(
        id: (json['id'] as num?)?.toInt() ?? 0,
        period: json['period'] as String? ?? '',
        payDate: _date(json['pay_date']),
        employee: json['employee'] is Map<String, dynamic>
            ? SalaryEmployee.fromJson(json['employee'] as Map<String, dynamic>)
            : null,
        status: json['status'] as String? ?? '',
        currency: json['currency'] as String? ?? 'IDR',
        version: (json['version'] as num?)?.toInt() ?? 1,
        totalEarnings: _number(json['total_earnings']),
        totalDeductions: _number(json['total_deductions']),
        netSalary: _number(json['net_salary']),
        flags: (json['flags'] as List?)?.whereType<String>().toList() ?? const [],
        reviewedAt: _date(json['reviewed_at']),
        publishedAt: _date(json['published_at']),
      );

  final int id;
  final String period, status, currency;
  final DateTime? payDate, reviewedAt, publishedAt;
  final SalaryEmployee? employee;
  final int version;
  final double totalEarnings, totalDeductions, netSalary;
  final List<String> flags;

  bool get isPublished => status == 'published';

  String get periodLabel {
    final parts = period.split('-');
    if (parts.length == 2) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      if (year != null && month != null && month >= 1 && month <= 12) {
        return '${bulan[month - 1]} $year';
      }
    }
    return period;
  }

  String get payDateLabel {
    final date = payDate;
    if (date == null) return 'Tanggal bayar belum tersedia';
    final prefix = isPublished ? 'Dibayar' : 'Dijadwalkan';
    return '$prefix ${date.day} ${bulanPendek[date.month - 1]} ${date.year}';
  }
}

class SalaryStatementDetail {
  const SalaryStatementDetail({
    required this.summary,
    required this.earnings,
    required this.deductions,
  });

  factory SalaryStatementDetail.fromJson(Map<String, dynamic> json) => SalaryStatementDetail(
        summary: SalaryStatementSummary.fromJson(json),
        earnings: _components(json['earnings']),
        deductions: _components(json['deductions']),
      );

  final SalaryStatementSummary summary;
  final List<SalaryComponent> earnings, deductions;

  Payslip toPayslip() => Payslip(
        summary.periodLabel,
        summary.payDateLabel,
        [for (final component in earnings) PayLine(component.label, component.note, component.amount.round())],
        [for (final component in deductions) PayLine(component.label, component.note, component.amount.round())],
        final_: summary.isPublished,
        publishedAt: summary.publishedAt,
      );
}

List<SalaryComponent> _components(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map<String, dynamic>>()
      .map(SalaryComponent.fromJson)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
}
