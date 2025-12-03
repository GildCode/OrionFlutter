// lib/rating.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Rating {
  final String id;
  final String userId;
  final String noteId;
  final String noteTitle;
  final int usefulness;
  final int accuracy;
  final DateTime ratedAt;
  final List<String> tags;
  final List<String> categories;

  Rating({
    required this.id,
    required this.userId,
    required this.noteId,
    required this.noteTitle,
    required this.usefulness,
    required this.accuracy,
    required this.ratedAt,
    required this.tags,
    required this.categories,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'noteId': noteId,
      'noteTitle': noteTitle,
      'usefulness': usefulness,
      'accuracy': accuracy,
      'ratedAt': ratedAt,
      'tags': tags,
      'categories': categories,
    };
  }

  static Rating fromMap(String id, Map<String, dynamic> map) {
    final ratedAtRaw = map['ratedAt'];
    final DateTime ratedAt = ratedAtRaw is Timestamp
        ? ratedAtRaw.toDate()
        : (ratedAtRaw is DateTime ? ratedAtRaw : DateTime.now());

    return Rating(
      id: id,
      userId: (map['userId'] ?? '') as String,
      noteId: (map['noteId'] ?? '') as String,
      noteTitle: (map['noteTitle'] ?? '') as String,
      usefulness: (map['usefulness'] ?? 0) as int,
      accuracy: (map['accuracy'] ?? 0) as int,
      ratedAt: ratedAt,
      tags: (map['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
      categories:
          (map['categories'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}
