/// Mirrors NestJS `NotificationResponseDto`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
    this.link,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'];
    final link = payload is Map ? payload['link'] : null;
    return AppNotification(
      id: json['id'] as String,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      readAt: DateTime.tryParse(json['readAt'] as String? ?? '')?.toLocal(),
      link: link is String && link.isNotEmpty ? link : null,
    );
  }

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;
  final String? link;

  bool get isRead => readAt != null;

  AppNotification markedRead() => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    createdAt: createdAt,
    readAt: readAt ?? DateTime.now(),
    link: link,
  );
}
