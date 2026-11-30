class KpiTaskModel {
  final int id;
  final String title;
  final String? notes;
  final double targetValue;
  final double achievedValue;
  final int progressPercentage;
  final String status;
  final String priority;
  final String? period;
  final String? sopLink;
  final int? rating;
  final String? feedback;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  KpiTaskModel({
    required this.id,
    required this.title,
    this.notes,
    required this.targetValue,
    required this.achievedValue,
    required this.progressPercentage,
    required this.status,
    required this.priority,
    this.period,
    this.sopLink,
    this.rating,
    this.feedback,
    this.createdAt,
    this.updatedAt,
  });

  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isInProgress => status.toLowerCase() == 'in_progress';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isRejected => status.toLowerCase() == 'rejected';

  factory KpiTaskModel.fromJson(Map<String, dynamic> json) {
    // Metric name or title
    String title = 'KPI Task';
    if (json['kra_metric'] is Map && json['kra_metric']['name'] != null) {
      title = json['kra_metric']['name'].toString();
    } else if (json['metric_name'] != null) {
      title = json['metric_name'].toString();
    } else if (json['title'] != null) {
      title = json['title'].toString();
    } else if (json['name'] != null) {
      title = json['name'].toString();
    }

    return KpiTaskModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: title,
      notes: json['notes']?.toString() ?? json['description']?.toString(),
      targetValue: _toDouble(json['target_value'] ?? json['target']),
      achievedValue: _toDouble(json['achieved_value'] ?? json['current_value'] ?? json['achieved']),
      progressPercentage: _toInt(json['progress_percentage'] ?? json['progress'] ?? 0),
      status: (json['status']?.toString() ?? 'pending').toLowerCase(),
      priority: (json['priority']?.toString() ?? 'medium').toLowerCase(),
      period: json['performance_period']?.toString() ?? json['period']?.toString(),
      sopLink: json['sop_link']?.toString() ?? json['sop_url']?.toString(),
      rating: json['stars'] is int ? json['stars'] : int.tryParse(json['stars']?.toString() ?? ''),
      feedback: json['feedback']?.toString() ?? json['review']?.toString(),
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null,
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

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? 0;
    return 0;
  }
}

