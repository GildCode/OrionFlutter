import 'package:cloud_firestore/cloud_firestore.dart';

class Note {
  final String id;
  final String title;
  final DateTime createdAt;
  final Map<String, dynamic>? location;

  Note({
    required this.id,
    required this.title,
    required this.createdAt,
    this.location,
  });

  /// 🔄 Convierte un documento de Firestore en un objeto Note
  factory Note.fromMap(String id, Map<String, dynamic> data) {
    return Note(
      id: id,
      title: data['title'] ?? '',
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      location: data['location'] as Map<String, dynamic>?,
    );
  }

  /// 🔄 Convierte un Note a un mapa para guardarlo en Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'createdAt': createdAt,
      'location': location,
    };
  }
}
