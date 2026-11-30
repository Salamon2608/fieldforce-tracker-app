import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../models/help_ticket_model.dart';

class HelpdeskRepository {
  final Dio _dio;

  HelpdeskRepository([Dio? dio]) : _dio = dio ?? ApiClient().dio;

  /// Fetch categories, priorities, and statuses
  Future<Map<String, dynamic>> getCategories() async {
    try {
      final res = await _dio.get(ApiEndpoints.helpCategories);
      if (res.data is Map && res.data['success'] == true) {
        final data = res.data['data'] as Map<String, dynamic>? ?? {};
        final rawCats = data['categories'] as List<dynamic>? ?? [];
        final rawPrios = data['priorities'] as List<dynamic>? ?? [];

        return {
          'categories': rawCats.map((c) => HelpCategory.fromJson(c as Map<String, dynamic>)).toList(),
          'priorities': rawPrios.map((p) => HelpPriority.fromJson(p as Map<String, dynamic>)).toList(),
        };
      }
    } catch (_) {}

    // Fallback default categories if offline or backend error
    return {
      'categories': const [
        HelpCategory(key: 'general', label: 'General'),
        HelpCategory(key: 'it', label: 'IT / Systems'),
        HelpCategory(key: 'payroll', label: 'Payroll'),
        HelpCategory(key: 'attendance', label: 'Attendance'),
        HelpCategory(key: 'leave', label: 'Leave'),
        HelpCategory(key: 'hr', label: 'HR'),
        HelpCategory(key: 'facilities', label: 'Facilities'),
      ],
      'priorities': const [
        HelpPriority(key: 'low', label: 'Low'),
        HelpPriority(key: 'medium', label: 'Medium'),
        HelpPriority(key: 'high', label: 'High'),
        HelpPriority(key: 'urgent', label: 'Urgent'),
      ],
    };
  }

  /// Fetch employee's tickets
  Future<List<HelpTicket>> getMyTickets({int page = 1, String? status}) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
      };
      if (status != null && status.isNotEmpty && status != 'all') {
        queryParams['status'] = status;
      }

      final res = await _dio.get(
        ApiEndpoints.myHelpTickets,
        queryParameters: queryParams,
      );

      if (res.data is Map && res.data['success'] == true) {
        final data = res.data['data'];
        List<dynamic> list = [];
        if (data is Map && data.containsKey('tickets')) {
          list = data['tickets'] as List<dynamic>? ?? [];
        } else if (data is List) {
          list = data;
        }

        return list.map((item) => HelpTicket.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Create a new support ticket
  Future<bool> createTicket({
    required String subject,
    required String category,
    required String priority,
    required String description,
  }) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.createHelpTicket,
        data: {
          'subject': subject.trim(),
          'category': category,
          'priority': priority,
          'description': description.trim(),
        },
      );

      return res.data is Map && res.data['success'] == true;
    } catch (e) {
      if (e is DioException && e.response?.data is Map) {
        final msg = e.response!.data['message'] ?? e.response!.data['error'];
        if (msg != null) throw Exception(msg.toString());
      }
      rethrow;
    }
  }

  /// Fetch ticket detail with discussion thread
  Future<HelpTicket?> getTicketDetail(int id) async {
    try {
      final res = await _dio.get(ApiEndpoints.helpTicketDetail(id));
      if (res.data is Map && res.data['success'] == true) {
        final data = res.data['data'] as Map<String, dynamic>? ?? res.data['ticket'] as Map<String, dynamic>?;
        if (data != null) {
          return HelpTicket.fromJson(data);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Send a reply message to an existing ticket
  Future<bool> replyTicket(int ticketId, String message) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.helpReplyTicket(ticketId),
        data: {
          'message': message.trim(),
          'reply': message.trim(),
        },
      );
      return res.data is Map && res.data['success'] == true;
    } catch (e) {
      if (e is DioException && e.response?.data is Map) {
        final msg = e.response!.data['message'] ?? e.response!.data['error'];
        if (msg != null) throw Exception(msg.toString());
      }
      rethrow;
    }
  }
}
