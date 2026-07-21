class MappingModel {
  final int id;
  final int? courseId;
  final int? teamleadId;
  final int? trainerId;
  final List<int> collegeIds;

  MappingModel({
    required this.id,
    this.courseId,
    this.teamleadId,
    this.trainerId,
    required this.collegeIds,
  });

  factory MappingModel.fromJson(Map<String, dynamic> json) {
    return MappingModel(
      id: json['id'],
      courseId: json['course'],
      teamleadId: json['trainer_incharge'],
      trainerId: json['trainer'],
      collegeIds: (json['colleges'] as List?)?.map((e) => e as int).toList() ?? [],
    );
  }
}
