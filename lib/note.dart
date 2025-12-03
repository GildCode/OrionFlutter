// lib/note.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Note {
  final String id;
  final String title;
  final DateTime createdAt;
  final bool active;
  final List<String> categories;
  final List<String>? tags;
  final bool completed;
  final DateTime? completedAt;

  Note({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.active,
    required this.categories,
    this.tags,
    this.completed = false,
    this.completedAt,
  });

  factory Note.fromMap(String id, Map<String, dynamic> m) {
    final ts = m['createdAt'];
    final DateTime created =
        ts is Timestamp ? ts.toDate() : (ts is DateTime ? ts : DateTime.now());

    final rawTags = m['tags'];
    List<String>? parsedTags;
    if (rawTags is List) {
      parsedTags = rawTags.map((e) => e.toString()).toList();
    } else if (rawTags is String && rawTags.trim().isNotEmpty) {
      parsedTags = [rawTags.trim()];
    }

    final completedTs = m['completedAt'];
    DateTime? completedAt;
    if (completedTs is Timestamp) {
      completedAt = completedTs.toDate();
    } else if (completedTs is DateTime) {
      completedAt = completedTs;
    }

    return Note(
      id: id,
      title: (m['title'] ?? '') as String,
      createdAt: created,
      active: (m['active'] ?? true) as bool,
      categories:
          (m['categories'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      tags: parsedTags,
      completed: (m['completed'] ?? false) as bool,
      completedAt: completedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'createdAt': createdAt,
      'active': active,
      'categories': categories,
      'completed': completed,
      'completedAt': completedAt,
      if (tags != null) 'tags': tags,
    };
  }
}
