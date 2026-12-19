class IncomeSettings {
  final double annualGross;
  final double monthlyGross;
  final double monthlyTakeHome;

  IncomeSettings({
    required this.annualGross,
    required this.monthlyGross,
    required this.monthlyTakeHome,
  });

  factory IncomeSettings.fromJson(Map<String, dynamic> json) {
    return IncomeSettings(
      annualGross: (json['annualGross'] as num).toDouble(),
      monthlyGross: (json['monthlyGross'] as num).toDouble(),
      monthlyTakeHome: (json['monthlyTakeHome'] as num).toDouble(),
    );
  }
}
