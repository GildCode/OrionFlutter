class Tag {
  final String id;
  final String name;            // nombre normalizado (minúsculas)
  final List<String> categories;
  final int usageCount;

  Tag({
    required this.id,
    required this.name,
    required this.categories,
    required this.usageCount,
  });

  factory Tag.fromMap(String id, Map<String, dynamic> m) {
    return Tag(
      id: id,
      name: (m['name'] ?? '').toString(),
      categories: (m['categories'] as List?)
              ?.map((e) => e.toString())
              .toList() ?? const [],
      usageCount: (m['usageCount'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'categories': categories,
    'usageCount': usageCount,
  };
}
