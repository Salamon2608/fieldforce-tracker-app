import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/help_ticket_model.dart';
import '../../data/repositories/helpdesk_repository.dart';

final helpdeskRepositoryProvider = Provider<HelpdeskRepository>((ref) {
  return HelpdeskRepository();
});

final helpCategoriesProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(helpdeskRepositoryProvider);
  return repo.getCategories();
});

final helpTicketStatusFilterProvider = StateProvider<String>((ref) => 'all');

final helpTicketsProvider = FutureProvider.autoDispose<List<HelpTicket>>((ref) async {
  final repo = ref.watch(helpdeskRepositoryProvider);
  final status = ref.watch(helpTicketStatusFilterProvider);
  return repo.getMyTickets(status: status);
});

final ticketDetailProvider = FutureProvider.autoDispose.family<HelpTicket?, int>((ref, id) async {
  final repo = ref.watch(helpdeskRepositoryProvider);
  return repo.getTicketDetail(id);
});

class HelpdeskActionNotifier extends StateNotifier<AsyncValue<void>> {
  final HelpdeskRepository _repo;
  final Ref _ref;

  HelpdeskActionNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<bool> createTicket({
    required String subject,
    required String category,
    required String priority,
    required String description,
  }) async {
    state = const AsyncValue.loading();
    try {
      final success = await _repo.createTicket(
        subject: subject,
        category: category,
        priority: priority,
        description: description,
      );
      if (success) {
        state = const AsyncValue.data(null);
        _ref.invalidate(helpTicketsProvider);
        return true;
      }
      state = AsyncValue.error('Failed to create ticket', StackTrace.current);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> replyTicket({
    required int ticketId,
    required String message,
  }) async {
    state = const AsyncValue.loading();
    try {
      final success = await _repo.replyTicket(ticketId, message);
      if (success) {
        state = const AsyncValue.data(null);
        _ref.invalidate(ticketDetailProvider(ticketId));
        _ref.invalidate(helpTicketsProvider);
        return true;
      }
      state = AsyncValue.error('Failed to send reply', StackTrace.current);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final helpdeskActionProvider = StateNotifierProvider<HelpdeskActionNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(helpdeskRepositoryProvider);
  return HelpdeskActionNotifier(repo, ref);
});
