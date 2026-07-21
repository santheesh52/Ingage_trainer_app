class TrainerTaskStatusModel {
  final String trainerId;
  final String trainerName;

  final bool loginPhotoUploaded;
  final bool studentPhotoUploaded;
  final bool interventionUploaded;
  final bool attendanceUploaded;
  final bool outTimePhotoUploaded;

  TrainerTaskStatusModel({
    required this.trainerId,
    required this.trainerName,
    required this.loginPhotoUploaded,
    required this.studentPhotoUploaded,
    required this.interventionUploaded,
    required this.attendanceUploaded,
    required this.outTimePhotoUploaded,
  });

  /// 🔹 API → MODEL
  factory TrainerTaskStatusModel.fromApi(Map<String, dynamic> json) {
    return TrainerTaskStatusModel(
      trainerId: json['trainer']?.toString() ?? '',
      trainerName: json['trainer_name'] ?? '',
      loginPhotoUploaded: json['login_photo'] != null,
      studentPhotoUploaded: json['student_photo'] != null,
      interventionUploaded: json['intervention_sheet'] != null,
      attendanceUploaded: json['attendance_file'] != null,
      outTimePhotoUploaded: json['out_time_photo'] != null,
    );
  }

  /// 🔹 GREEN TICK / RED CROSS
  bool get isCompleted =>
      loginPhotoUploaded &&
          studentPhotoUploaded &&
          interventionUploaded &&
          attendanceUploaded &&
          outTimePhotoUploaded;
}
