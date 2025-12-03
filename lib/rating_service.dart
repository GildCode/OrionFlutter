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

  /// Obtiene estadísticas del usuario, opcionalmente filtradas por año
  static Stream<Map<String, dynamic>> getUserStats(String uid, {int? year}) {
    Query query = _userRatingsCollection(uid).orderBy('ratedAt', descending: true);

    // Si se especifica un año, filtrar por ese año
    if (year != null) {
      final startOfYear = DateTime(year, 1, 1);
      final endOfYear = DateTime(year + 1, 1, 1);

      query = query
          .where('ratedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfYear))
          .where('ratedAt', isLessThan: Timestamp.fromDate(endOfYear));
    }

    return query.snapshots().map((snapshot) {
      final ratings = snapshot.docs;
      if (ratings.isEmpty) {
        return {
          'totalRatings': 0,
          'avgUsefulness': 0.0,
          'avgAccuracy': 0.0,
          'avgCombined': 0.0,
          'recentRatings': <Rating>[],
          'monthlyData': <MonthlyStats>[],
        };
      }

      double totalUsefulness = 0;
      double totalAccuracy = 0;
      final recentRatings = <Rating>[];
      final monthlyMap = <int, MonthlyStats>{}; // key = mes (1-12)

      for (final doc in ratings) {
        final data = doc.data() as Map<String, dynamic>;
        final rating = Rating.fromMap(doc.id, data);
        
        totalUsefulness += rating.usefulness;
        totalAccuracy += rating.accuracy;

        // Guardar ratings recientes (últimos 10)
        if (recentRatings.length < 10) {
          recentRatings.add(rating);
        }

        // Agrupar por mes
        final month = rating.ratedAt.month;
        if (!monthlyMap.containsKey(month)) {
          monthlyMap[month] = MonthlyStats(month: month, year: rating.ratedAt.year);
        }
        monthlyMap[month]!.addRating(rating.usefulness, rating.accuracy);
      }

      // Convertir mapa mensual a lista ordenada
      final monthlyData = monthlyMap.values.toList()
        ..sort((a, b) => a.month.compareTo(b.month));

      return {
        'totalRatings': ratings.length,
        'avgUsefulness': totalUsefulness / ratings.length,
        'avgAccuracy': totalAccuracy / ratings.length,
        'avgCombined': (totalUsefulness + totalAccuracy) / (ratings.length * 2),
        'recentRatings': recentRatings,
        'monthlyData': monthlyData,
      };
    });
  }

  /// Obtiene los años disponibles con calificaciones para un usuario
  static Future<List<int>> getAvailableYears(String uid) async {
    final snapshot = await _userRatingsCollection(uid)
        .orderBy('ratedAt', descending: true)
        .get();

    final years = <int>{};
    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final ratedAt = data['ratedAt'];
      if (ratedAt is Timestamp) {
        years.add(ratedAt.toDate().year);
      }
    }

    return years.toList()..sort((a, b) => b.compareTo(a)); // Descendente
  }

  /// Obtiene estadísticas globales (todos los usuarios), opcionalmente por año
  static Stream<Map<String, dynamic>> getGlobalStats({int? year}) {
    Query query = _globalRatingsCollection.orderBy('ratedAt', descending: true);

    if (year != null) {
      final startOfYear = DateTime(year, 1, 1);
      final endOfYear = DateTime(year + 1, 1, 1);

      query = query
          .where('ratedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfYear))
          .where('ratedAt', isLessThan: Timestamp.fromDate(endOfYear));
    }

    return query.snapshots().map((snapshot) {
      final ratings = snapshot.docs;
      if (ratings.isEmpty) {
        return {
          'totalRatings': 0,
          'uniqueUsers': 0,
          'avgUsefulness': 0.0,
          'avgAccuracy': 0.0,
          'avgCombined': 0.0,
          'monthlyData': <MonthlyStats>[],
        };
      }

      double totalUsefulness = 0;
      double totalAccuracy = 0;
      final uniqueUsers = <String>{};
      final monthlyMap = <int, MonthlyStats>{};

      for (final doc in ratings) {
        final data = doc.data() as Map<String, dynamic>;
        final rating = Rating.fromMap(doc.id, data);
        
        totalUsefulness += rating.usefulness;
        totalAccuracy += rating.accuracy;
        uniqueUsers.add(rating.userId);

        final month = rating.ratedAt.month;
        if (!monthlyMap.containsKey(month)) {
          monthlyMap[month] = MonthlyStats(month: month, year: rating.ratedAt.year);
        }
        monthlyMap[month]!.addRating(rating.usefulness, rating.accuracy);
      }

      final monthlyData = monthlyMap.values.toList()
        ..sort((a, b) => a.month.compareTo(b.month));

      return {
        'totalRatings': ratings.length,
        'uniqueUsers': uniqueUsers.length,
        'avgUsefulness': totalUsefulness / ratings.length,
        'avgAccuracy': totalAccuracy / ratings.length,
        'avgCombined': (totalUsefulness + totalAccuracy) / (ratings.length * 2),
        'monthlyData': monthlyData,
      };
    });
  }

  /// Obtiene años disponibles en las calificaciones globales
  static Future<List<int>> getGlobalAvailableYears() async {
    final snapshot = await _globalRatingsCollection
        .orderBy('ratedAt', descending: true)
        .get();

    final years = <int>{};
    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final ratedAt = data['ratedAt'];
      if (ratedAt is Timestamp) {
        years.add(ratedAt.toDate().year);
      }
    }

    return years.toList()..sort((a, b) => b.compareTo(a));
  }
}

/// Clase para almacenar estadísticas mensuales
class MonthlyStats {
  final int month;
  final int year;
  int count = 0;
  double totalUsefulness = 0;
  double totalAccuracy = 0;

  MonthlyStats({required this.month, required this.year});

  void addRating(int usefulness, int accuracy) {
    count++;
    totalUsefulness += usefulness;
    totalAccuracy += accuracy;
  }

  double get avgUsefulness => count > 0 ? totalUsefulness / count : 0.0;
  double get avgAccuracy => count > 0 ? totalAccuracy / count : 0.0;
  double get avgCombined => count > 0 ? (totalUsefulness + totalAccuracy) / (count * 2) : 0.0;

  String get monthName {
    const months = [
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
    ];
    return months[month - 1];
  }

  String get monthNameFull {
    const months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return months[month - 1];
  }
}