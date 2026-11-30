class SalaryAdvanceModel {
  final int id;
  final double amount;
  final String reason;
  final String status;
  final int installments;
  final double monthlyDeduction;
  final DateTime? requestedAt;
  final DateTime? approvedAt;
  final String? remarks;

  SalaryAdvanceModel({
    required this.id,
    required this.amount,
    required this.reason,
    required this.status,
    this.installments = 1,
    this.monthlyDeduction = 0.0,
    this.requestedAt,
    this.approvedAt,
    this.remarks,
  });

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';

  factory SalaryAdvanceModel.fromJson(Map<String, dynamic> json) {
    return SalaryAdvanceModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      amount: _toDouble(json['amount'] ?? json['advance_amount']),
      reason: json['reason']?.toString() ?? json['purpose']?.toString() ?? 'General Advance',
      status: (json['status']?.toString() ?? 'pending').toLowerCase(),
      installments: json['installments'] is int
          ? json['installments']
          : int.tryParse(json['installments']?.toString() ?? '1') ?? 1,
      monthlyDeduction: _toDouble(json['monthly_deduction'] ?? json['deduction_per_month']),
      requestedAt: json['requested_at'] != null || json['created_at'] != null
          ? DateTime.tryParse(json['requested_at']?.toString() ?? json['created_at']?.toString() ?? '')
          : null,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at']?.toString() ?? '')
          : null,
      remarks: json['remarks']?.toString() ?? json['manager_notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'reason': reason,
      'status': status,
      'installments': installments,
      'monthly_deduction': monthlyDeduction,
      'requested_at': requestedAt?.toIso8601String(),
      'remarks': remarks,
    };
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

