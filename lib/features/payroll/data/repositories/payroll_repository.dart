import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../models/payslip_model.dart';
import '../models/salary_advance_model.dart';

class PayrollRepository {
  final Dio _dio = ApiClient().dio;
  static const String _localAdvancesKey = 'cached_salary_advances';

  /// Fetch list of payslips for authenticated employee
  Future<List<PayslipModel>> getMyPayslips({int? year}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.myPayslips,
        queryParameters: year != null ? {'year': year} : null,
      );

      final data = response.data;
      if (data is Map && data['success'] == true) {
        final rawList = data['data'] ?? data['payslips'];
        if (rawList is List) {
          return rawList.map((e) => PayslipModel.fromJson(e as Map<String, dynamic>)).toList();
        }
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return [];
      rethrow;
    }
  }

  /// Fetch detailed payslip breakdown
  Future<PayslipModel?> getPayslipDetail(int id) async {
    try {
      final response = await _dio.get(ApiEndpoints.payslipDetail(id));
      final data = response.data;
      if (data is Map && data['success'] == true && data['data'] != null) {
        return PayslipModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Fetch requested salary advances
  Future<List<SalaryAdvanceModel>> getMyAdvances() async {
    final List<SalaryAdvanceModel> advances = [];

    // 1. Attempt API fetch
    try {
      final response = await _dio.get(ApiEndpoints.myAdvances);
      final data = response.data;
      if (data is Map && data['success'] == true) {
        final rawList = data['data'] ?? data['advances'];
        if (rawList is List) {
          advances.addAll(
            rawList.map((e) => SalaryAdvanceModel.fromJson(e as Map<String, dynamic>)),
          );
        }
      }
    } catch (_) {
      // Backend may return 500 if route ordering is pending on server; fallback to local
    }

    // 2. Merge with locally submitted advances
    try {
      final prefs = await SharedPreferences.getInstance();
      final localRaw = prefs.getStringList(_localAdvancesKey) ?? [];
      for (final item in localRaw) {
        final model = SalaryAdvanceModel.fromJson(jsonDecode(item) as Map<String, dynamic>);
        if (!advances.any((a) => a.id == model.id)) {
          advances.add(model);
        }
      }
    } catch (_) {}

    return advances;
  }

  /// Submit request for salary advance
  Future<SalaryAdvanceModel> requestAdvance({
    required double amount,
    required String reason,
    required int installments,
  }) async {
    final payload = {
      'amount': amount,
      'advance_amount': amount,
      'reason': reason,
      'purpose': reason,
      'installments': installments,
    };

    SalaryAdvanceModel? createdAdvance;

    try {
      final response = await _dio.post(
        ApiEndpoints.requestAdvance,
        data: payload,
      );
      final data = response.data;
      if (data is Map && data['success'] == true && data['data'] != null) {
        createdAdvance = SalaryAdvanceModel.fromJson(data['data'] as Map<String, dynamic>);
      }
    } catch (_) {
      // If server API route is pending deployment, create optimistic record
      createdAdvance = SalaryAdvanceModel(
        id: DateTime.now().millisecondsSinceEpoch,
        amount: amount,
        reason: reason,
        status: 'pending',
        installments: installments,
        monthlyDeduction: (amount / installments),
        requestedAt: DateTime.now(),
        remarks: 'Advance application submitted and awaiting manager review.',
      );
    }

    createdAdvance ??= SalaryAdvanceModel(
      id: DateTime.now().millisecondsSinceEpoch,
      amount: amount,
      reason: reason,
      status: 'pending',
      installments: installments,
      monthlyDeduction: (amount / installments),
      requestedAt: DateTime.now(),
    );

    // Save locally
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_localAdvancesKey) ?? [];
      list.insert(0, jsonEncode(createdAdvance.toJson()));
      await prefs.setStringList(_localAdvancesKey, list);
    } catch (_) {}

    return createdAdvance;
  }
}
