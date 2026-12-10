class ActivityModel {
  final int activityId;
  final int categoryId;
  final String? categoryName;
  final int organizerId;
  final String activityName;
  final String? description;
  final String? image;
  final List<String> images;
  final bool? isCharged;
  final String? location;
  final DateTime startTime;
  final DateTime endTime;
  final DateTime registrationDeadline;
  final int maxParticipants;
  final int currentParticipants;
  final String status;
  final DateTime createdAt;

  const ActivityModel({
    required this.activityId,
    required this.categoryId,
    this.categoryName,
    required this.organizerId,
    required this.activityName,
    this.description,
    this.image,
    this.images = const [],
    this.isCharged,
    this.location,
    required this.startTime,
    required this.endTime,
    required this.registrationDeadline,
    required this.maxParticipants,
    this.currentParticipants = 0,
    required this.status,
    required this.createdAt,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    final parsedImage = json['image'] as String?;
    final parsedImages = (json['images'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        (parsedImage != null && parsedImage.trim().isNotEmpty
            ? [parsedImage]
            : const <String>[]);

    return ActivityModel(
      activityId: json['activityId'] as int,
      categoryId: json['categoryId'] as int,
      categoryName: json['categoryName'] as String?,
      organizerId: json['organizerId'] as int,
      activityName: json['activityName'] as String,
      description: json['description'] as String?,
      image: parsedImage,
      images: parsedImages,
      isCharged: json['isCharged'] as bool?,
      location: json['location'] as String?,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      registrationDeadline: DateTime.parse(
        json['registrationDeadline'] as String,
      ),
      maxParticipants: json['maxParticipants'] as int,
      currentParticipants: (json['currentParticipants'] as int?) ?? 0,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activityId': activityId,
      'categoryId': categoryId,
      'organizerId': organizerId,
      'activityName': activityName,
      'description': description,
      'image': image,
      'images': images,
      'isCharged': isCharged,
      'location': location,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'registrationDeadline': registrationDeadline.toIso8601String(),
      'maxParticipants': maxParticipants,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
