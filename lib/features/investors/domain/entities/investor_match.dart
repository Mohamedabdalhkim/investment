class InvestorMatch {
  final int id;
  final String name;
  final String title;
  final String organization;
  final String? avatarAssetPath;
  final int matchPercentage;

  const InvestorMatch({
    required this.id,
    required this.name,
    required this.title,
    required this.organization,
    this.avatarAssetPath,
    required this.matchPercentage,
  });

  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();
}
