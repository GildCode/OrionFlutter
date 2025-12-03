import 'package:cloud_firestore/cloud_firestore.dart';
import 'tag.dart';

class TagService {
  static CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tags')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (s, _) => s.data() ?? {},
            toFirestore: (m, _) => m,
          );

  /// Stream de todas las etiquetas del usuario (ordenadas por nombre).
  static Stream<List<Tag>> watchAll(String uid) {
    return _col(uid).orderBy('name').snapshots().map(
      (snap) => snap.docs
          .map((d) => Tag.fromMap(d.id, d.data()))
          .toList(),
    );
  }

  /// Crea si no existe una etiqueta con ese nombre (normalizado), y la retorna.
  static Future<Tag> ensureTag({
    required String uid,
    required String name,
    required List<String> categories,
  }) async {
    final norm = name.trim().toLowerCase();
    if (norm.isEmpty) {
      throw ArgumentError('Tag vacío');
    }

    final q = await _col(uid)
        .where('name', isEqualTo: norm)
        .limit(1)
        .get();
    if (q.docs.isNotEmpty) {
      return Tag.fromMap(q.docs.first.id, q.docs.first.data());
    }

    final doc = await _col(uid).add({
      'name': norm,
      'categories': categories,
      'usageCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final snap = await doc.get();
    return Tag.fromMap(doc.id, snap.data()!);
  }

  /// Incrementa usageCount de una etiqueta.
  static Future<void> bumpUsage(String uid, String tagId) async {
    await _col(uid).doc(tagId).update({
      'usageCount': FieldValue.increment(1),
    });
  }
}
