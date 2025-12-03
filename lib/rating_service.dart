// lib/rating_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:orionflutter/rating.dart';

class RatingService {
  static final CollectionReference _globalRatingsCollection =
      FirebaseFirestore.instance.collection('global_ratings');

  static CollectionReference _userRatingsCollection(String uid) {
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('ratings');
  }

  static Future<void> saveUserRating({
    required String uid,
    required String noteId,
    required String noteTitle,
    required int usefulness,
    required int accuracy,
    required List<String> tags,
    required List<String> categories,
  }) async {
    final userRatingRef = _userRatingsCollection(uid).doc();
    final globalRatingRef = _globalRatingsCollection.doc();

    final ratingData = {
      'userId': uid,
      'noteId': noteId,
      'noteTitle': noteTitle,
      'usefulness': usefulness,
      'accuracy': accuracy,
      'ratedAt': FieldValue.serverTimestamp(),
      'tags': tags,
      'categories': categories,
    };

    await userRatingRef.set(ratingData);
    await globalRatingRef.set(ratingData);
  }

  static Stream<Map<String, dynamic>> getUserStats(String uid) {
    return _userRatingsCollection(uid).snapshots().map((snapshot) {
      final ratings = snapshot.docs;
      if (ratings.isEmpty) {
        return {
          'totalRatings': 0,
          'avgUsefulness': 0.0,
          'avgAccuracy': 0.0,
          'recentRatings': <Rating>[],
        };
      }

      double totalUsefulness = 0;
      double totalAccuracy = 0;
      final recentRatings = <Rating>[];

      for (final doc in ratings) {
        final data = doc.data() as Map<String, dynamic>;
        final rating = Rating.fromMap(doc.id, data);
        totalUsefulness += rating.usefulness;
        totalAccuracy += rating.accuracy;

        if (recentRatings.length < 5) {
          recentRatings.add(rating);
        }
      }

      return {
        'totalRatings': ratings.length,
        'avgUsefulness': totalUsefulness / ratings.length,
        'avgAccuracy': totalAccuracy / ratings.length,
        'recentRatings': recentRatings,
      };
    });
  }
}
