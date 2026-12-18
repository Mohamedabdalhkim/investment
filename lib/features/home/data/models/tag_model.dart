import 'package:equatable/equatable.dart';

class TagModel extends Equatable {
  final int id;
  final String name;
  final String slug;
  final String? category;

  const TagModel({
    required this.id,
    required this.name,
    required this.slug,
    this.category,
  });

  /// The formatted tag display string for UI chips (e.g. "#FinTech").
  String get displayName => name.startsWith('#') ? name : '#$name';

  /// The clean normalized tag name for API requests (e.g. "FinTech").
  String get normalizedName => name.replaceAll(RegExp(r'^#+'), '').trim();

  factory TagModel.fromJson(Map<String, dynamic> json) {
    return TagModel(
      id: ((json['id'] ?? json['Id']) as num).toInt(),
      name: (json['name'] ?? json['Name'] ?? '') as String,
      slug: (json['slug'] ?? json['Slug'] ?? '') as String,
      category: (json['category'] ?? json['Category']) as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        if (category != null) 'category': category,
      };

  @override
  List<Object?> get props => [id, name, slug, category];
}
