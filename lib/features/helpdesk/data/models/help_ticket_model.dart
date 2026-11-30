class HelpCategory {
  final String key;
  final String label;

  const HelpCategory({required this.key, required this.label});

  factory HelpCategory.fromJson(Map<String, dynamic> json) {
    return HelpCategory(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
    );
  }
}

class HelpPriority {
  final String key;
  final String label;

  const HelpPriority({required this.key, required this.label});

  factory HelpPriority.fromJson(Map<String, dynamic> json) {
    return HelpPriority(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
    );
  }
}

class HelpTicketMessage {
  final int id;
  final String senderName;
  final String senderRole;
  final String message;
  final String createdAt;
  final bool isStaffReply;

  const HelpTicketMessage({
    required this.id,
    required this.senderName,
    required this.senderRole,
    required this.message,
    required this.createdAt,
    this.isStaffReply = false,
  });

  factory HelpTicketMessage.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'] as Map<String, dynamic>?;
    final role = sender?['role']?.toString() ?? json['sender_role']?.toString() ?? 'staff';
    return HelpTicketMessage(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      senderName: sender?['name']?.toString() ?? json['sender_name']?.toString() ?? 'Support Staff',
      senderRole: role,
      message: json['message']?.toString() ?? json['reply']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      isStaffReply: role.toLowerCase() != 'employee',
    );
  }
}

class HelpTicket {
  final int id;
  final String ticketNumber;
  final String subject;
  final String category;
  final String? categoryLabel;
  final String priority;
  final String status;
  final String description;
  final String createdAt;
  final String? updatedAt;
  final List<HelpTicketMessage> messages;

  const HelpTicket({
    required this.id,
    required this.ticketNumber,
    required this.subject,
    required this.category,
    this.categoryLabel,
    required this.priority,
    required this.status,
    required this.description,
    required this.createdAt,
    this.updatedAt,
    this.messages = const [],
  });

  factory HelpTicket.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] ?? json['replies'];
    final parsedMessages = <HelpTicketMessage>[];
    if (rawMessages is List) {
      for (final m in rawMessages) {
        if (m is Map<String, dynamic>) {
          parsedMessages.add(HelpTicketMessage.fromJson(m));
        }
      }
    }

    return HelpTicket(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      ticketNumber: json['ticket_number']?.toString() ??
          json['code']?.toString() ??
          '#TK-${json['id']}',
      subject: json['subject']?.toString() ?? 'No Subject',
      category: json['category']?.toString() ?? 'general',
      categoryLabel: json['category_label']?.toString() ?? json['category_name']?.toString(),
      priority: json['priority']?.toString().toLowerCase() ?? 'medium',
      status: json['status']?.toString().toLowerCase() ?? 'open',
      description: json['description']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString(),
      messages: parsedMessages,
    );
  }

  bool get isOpen => status == 'open' || status == 'reopened';
  bool get isInProgress => status == 'in_progress';
  bool get isResolved => status == 'resolved' || status == 'closed';
}
