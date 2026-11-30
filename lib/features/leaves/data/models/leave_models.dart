class LeaveBalance {
  final String leaveType;
  final double total;
  final double used;
  final double remaining;

  LeaveBalance({
    required this.leaveType,
    required this.total,
    required this.used,
    required this.remaining,
  });

  factory LeaveBalance.fromJson(Map<String, dynamic> json) {
    return LeaveBalance(
      leaveType: json['leave_type'] ?? json['type_name'] ?? 'Leave',
      total: (json['total_days'] ?? json['total'] ?? 0).toDouble(),
      used: (json['used_days'] ?? json['used'] ?? 0).toDouble(),
      remaining: (json['balance'] ?? json['remaining'] ?? 0).toDouble(),
    );
  }
}

