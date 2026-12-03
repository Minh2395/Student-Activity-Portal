class RegistrationModel {
  final int registrationId;
  final int studentId;
  final String? studentCode;
  final String? studentName;
  final int activityId;
  final String? activityName;
  final DateTime registeredAt;
  final String status;

  const RegistrationModel({
    required this.registrationId,
    required this.studentId,
    this.studentCode,
    this.studentName,
    required this.activityId,
    this.activityName,
    required this.registeredAt,
    required this.status,
  });

  factory RegistrationModel.fromJson(Map<String, dynamic> json) {
    return RegistrationModel(
      registrationId: json['registrationId'] as int,
      studentId: json['studentId'] as int,
      studentCode: json['studentCode'] as String?,
      studentName: json['studentName'] as String?,
      activityId: json['activityId'] as int,
      activityName: json['activityName'] as String?,
      registeredAt: DateTime.parse(json['registeredAt'] as String),
      status: json['status'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'registrationId': registrationId,
      'studentId': studentId,
      'activityId': activityId,
      'registeredAt': registeredAt.toIso8601String(),
      'status': status,
    };
  }
}
