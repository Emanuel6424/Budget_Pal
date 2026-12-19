class IncomeSource {
  final int id;
  final String name;

  IncomeSource({required this.id, required this.name});

  factory IncomeSource.fromJson(Map<String, dynamic> json) {
    return IncomeSource(id: json['id'], name: json['name']);
  }
}
