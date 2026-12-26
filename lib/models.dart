class ChatUser {
  const ChatUser({
    required this.id,
    required this.username,
    required this.online,
  });
  final String id;
  final String username;
  final bool online;
  factory ChatUser.fromJson(Map<String, dynamic> j) => ChatUser(
    id: j['id'] as String,
    username: j['username'] as String,
    online: j['online'] as bool? ?? true,
  );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.from,
    required this.to,
    required this.text,
    required this.createdAt,
    required this.status,
  });
  final String id;
  final String from;
  final String to;
  final String text;
  final DateTime createdAt;
  final String status; // sent | delivered | read

  ChatMessage copyWith({String? status}) => ChatMessage(
    id: id,
    from: from,
    to: to,
    text: text,
    createdAt: createdAt,
    status: status ?? this.status,
  );

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    from: j['from'] as String,
    to: j['to'] as String,
    text: j['text'] as String,
    createdAt:
        DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    status: j['status'] as String? ?? 'sent',
  );

  String get ticks => status == 'read'
      ? '✓✓ read'
      : status == 'delivered'
      ? '✓✓'
      : '✓';
  String get timeLabel {
    final h = createdAt.toLocal().hour.toString().padLeft(2, '0');
    final m = createdAt.toLocal().minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
