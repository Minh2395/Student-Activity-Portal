class NotificationItemModel {
  final int notificationId;
  final String title;
  final String content;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;
  final int recipientCount;
  final int readCount;

  const NotificationItemModel({
    required this.notificationId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.isRead,
    this.readAt,
    this.recipientCount = 0,
    this.readCount = 0,
  });

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      notificationId: json['notificationId'] as int,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isRead: json['isRead'] as bool? ?? false,
      readAt: json['readAt'] != null
          ? DateTime.parse(json['readAt'] as String)
          : null,
      recipientCount: json['recipientCount'] as int? ?? 0,
      readCount: json['readCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationId': notificationId,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'readAt': readAt?.toIso8601String(),
      'recipientCount': recipientCount,
      'readCount': readCount,
    };
  }
}
