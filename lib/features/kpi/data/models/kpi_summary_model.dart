class KpiScoreCard {
  final double finalKpi;
  final double completionScore;
  final double ratingScore;
  final double cascadePenalty;
  final String performanceGrade;

  KpiScoreCard({
    required this.finalKpi,
    required this.completionScore,
    required this.ratingScore,
    required this.cascadePenalty,
    required this.performanceGrade,
  });

  factory KpiScoreCard.fromJson(Map<String, dynamic> json) {
    return KpiScoreCard(
      finalKpi: _toDouble(json['final_kpi']),
      completionScore: _toDouble(json['completion_score']),
      ratingScore: _toDouble(json['rating_score']),
      cascadePenalty: _toDouble(json['cascade_penalty']),
      performanceGrade: json['performance_grade']?.toString() ?? 'Pending',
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

class KpiTasksOverview {
  final int total;
  final int completed;
  final int pending;
  final int rejected;
  final double averageProgressPct;

  KpiTasksOverview({
    required this.total,
    required this.completed,
    required this.pending,
    required this.rejected,
    required this.averageProgressPct,
  });

  factory KpiTasksOverview.fromJson(Map<String, dynamic> json) {
    return KpiTasksOverview(
      total: _toInt(json['total']),
      completed: _toInt(json['completed']),
      pending: _toInt(json['pending']),
      rejected: _toInt(json['rejected']),
      averageProgressPct: KpiScoreCard._toDouble(json['average_progress_pct']),
    );
  }

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? 0;
    return 0;
  }
}

class KpiSummaryModel {
  final String period;
  final KpiScoreCard scoreCard;
  final KpiTasksOverview tasksOverview;

  KpiSummaryModel({
    required this.period,
    required this.scoreCard,
    required this.tasksOverview,
  });

  factory KpiSummaryModel.fromJson(Map<String, dynamic> json) {
    return KpiSummaryModel(
      period: json['period']?.toString() ?? '',
      scoreCard: json['score_card'] != null
          ? KpiScoreCard.fromJson(Map<String, dynamic>.from(json['score_card'] as Map))
          : KpiScoreCard(
              finalKpi: 0,
              completionScore: 0,
              ratingScore: 0,
              cascadePenalty: 0,
              performanceGrade: 'N/A',
            ),
      tasksOverview: json['tasks_overview'] != null
          ? KpiTasksOverview.fromJson(Map<String, dynamic>.from(json['tasks_overview'] as Map))
          : KpiTasksOverview(
              total: 0,
              completed: 0,
              pending: 0,
              rejected: 0,
              averageProgressPct: 0,
            ),
    );
  }
}

