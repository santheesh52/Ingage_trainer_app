class Trainer {
  final int id;
  final String name;

  Trainer({required this.id, required this.name});

  factory Trainer.fromJson(Map<String, dynamic> json) {
    return Trainer(
      id: json['id'],
      name: json['name'],
    );
  }
}
