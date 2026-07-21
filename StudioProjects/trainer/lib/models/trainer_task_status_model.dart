class TrainerTaskStatusModel {
  final String trainerId; // <- add this
  final String trainerName;
  final bool loginPhotoUploaded;
  final bool studentPhotoUploaded;
  final bool interventionUploaded;
  final bool attendanceUploaded;
  final bool outTimePhotoUploaded;
  final String? loginPhotoUrl;
  final String? studentPhotoUrl;
  final String? interventionUrl;
  final String? attendanceUrl;
  final String? outTimePhotoUrl;

  TrainerTaskStatusModel({
    required this.trainerId, // now this works
    required this.trainerName,
    required this.loginPhotoUploaded,
    required this.studentPhotoUploaded,
    required this.interventionUploaded,
    required this.attendanceUploaded,
    required this.outTimePhotoUploaded,
    this.loginPhotoUrl,
    this.studentPhotoUrl,
    this.interventionUrl,
    this.attendanceUrl,
    this.outTimePhotoUrl,
  });

  factory TrainerTaskStatusModel.fromJson(Map<String, dynamic> json) {
    return TrainerTaskStatusModel(
      trainerId: json['trainerId']?.toString() ?? '',
      trainerName: json['trainerName']?.toString() ?? 'Unnamed Trainer',
      loginPhotoUploaded: json['loginPhotoUploaded'] ?? false,
      studentPhotoUploaded: json['studentPhotoUploaded'] ?? false,
      interventionUploaded: json['interventionUploaded'] ?? false,
      attendanceUploaded: json['attendanceUploaded'] ?? false,
      outTimePhotoUploaded: json['outTimePhotoUploaded'] ?? false,
      loginPhotoUrl: json['loginPhotoUrl']?.toString(),
      studentPhotoUrl: json['studentPhotoUrl']?.toString(),
      interventionUrl: json['interventionUrl']?.toString(),
      attendanceUrl: json['attendanceUrl']?.toString(),
      outTimePhotoUrl: json['outTimePhotoUrl']?.toString(),
    );
  }
}
