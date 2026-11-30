class PayslipItem {
  final String title;
  final double amount;

  PayslipItem({required this.title, required this.amount});

  factory PayslipItem.fromJson(Map<String, dynamic> json) {
    return PayslipItem(
      title: json['name']?.toString() ?? json['title']?.toString() ?? json['component']?.toString() ?? 'Item',
      amount: _toDouble(json['amount'] ?? json['value']),
    );
  }

  static double _toDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) {
      final cleaned = val.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }
}

class PayslipModel {
  final int id;
  final String month;
  final int year;
  final double basicSalary;
  final double grossSalary;
  final double netSalary;
  final double totalAllowances;
  final double totalDeductions;
  final String status;
  final String? paymentDate;
  final String? pdfUrl;
  final List<PayslipItem> earnings;
  final List<PayslipItem> deductions;

  PayslipModel({
    required this.id,
    required this.month,
    required this.year,
    required this.basicSalary,
    required this.grossSalary,
    required this.netSalary,
    required this.totalAllowances,
    required this.totalDeductions,
    required this.status,
    this.paymentDate,
    this.pdfUrl,
    required this.earnings,
    required this.deductions,
  });

  String get periodFormatted {
    final m = month.trim();
    if (m.isEmpty) return '$year';
    // If month is a number (e.g. "10"), format to full name
    final monthNum = int.tryParse(m);
    if (monthNum != null && monthNum >= 1 && monthNum <= 12) {
      const months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return '${months[monthNum - 1]} $year';
    }
    return '$m $year';
  }

  factory PayslipModel.fromJson(Map<String, dynamic> json) {
    final rawEarnings = json['earnings'] as List<dynamic>? ?? [];
    final rawDeductions = json['deductions'] as List<dynamic>? ?? [];

    return PayslipModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      month: json['month']?.toString() ?? json['pay_period']?.toString() ?? '',
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? '2026') ?? 2026,
      basicSalary: PayslipItem._toDouble(json['basic_salary'] ?? json['basic_pay'] ?? json['basic']),
      grossSalary: PayslipItem._toDouble(json['gross_salary'] ?? json['gross_pay'] ?? json['gross']),
      netSalary: PayslipItem._toDouble(json['net_salary'] ?? json['net_pay'] ?? json['net']),
      totalAllowances: PayslipItem._toDouble(json['total_allowances'] ?? json['allowances']),
      totalDeductions: PayslipItem._toDouble(json['total_deductions'] ?? json['deductions_total']),
      status: (json['status']?.toString() ?? 'paid').toLowerCase(),
      paymentDate: json['payment_date']?.toString() ?? json['paid_at']?.toString(),
      pdfUrl: json['pdf_url']?.toString() ?? json['download_url']?.toString(),
      earnings: rawEarnings.map((e) => PayslipItem.fromJson(e as Map<String, dynamic>)).toList(),
      deductions: rawDeductions.map((e) => PayslipItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

