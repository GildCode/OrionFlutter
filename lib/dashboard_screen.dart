// lib/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:orionflutter/auth_service.dart';
import 'package:orionflutter/rating_service.dart';
import 'package:orionflutter/rating.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final uid = AuthService.currentUser!.uid;

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Card(
      color: Colors.grey.shade900,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFffc40c), size: 32),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: Colors.grey.shade400)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingItem(int usefulness, int accuracy, String noteTitle, DateTime date) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(noteTitle,
                    style: const TextStyle(color: Colors.white),
                    overflow: TextOverflow.ellipsis),
                Text('${date.day}/${date.month}/${date.year}',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
              ],
            ),
          ),
          Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.thumb_up, color: Colors.green, size: 16),
                  const SizedBox(width: 4),
                  Text('$usefulness/5', style: const TextStyle(color: Colors.white)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.blue, size: 16),
                  const SizedBox(width: 4),
                  Text('$accuracy/5', style: const TextStyle(color: Colors.white)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Mi Dashboard', style: TextStyle(color: Colors.white)),
      ),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: RatingService.getUserStats(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!['totalRatings'] == 0) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assessment, color: Colors.grey.shade600, size: 64),
                  const SizedBox(height: 16),
                  Text('No hay calificaciones aún', style: TextStyle(color: Colors.grey.shade400)),
                  const SizedBox(height: 8),
                  Text('Finaliza algunas notas para ver tus estadísticas', style: TextStyle(color: Colors.grey.shade600)),
                ],
              ),
            );
          }

          final stats = snapshot.data!;
          final avgUsefulness = stats['avgUsefulness'] as double;
          final avgAccuracy = stats['avgAccuracy'] as double;
          final totalRatings = stats['totalRatings'] as int;
          final recentRatings = stats['recentRatings'] as List<Rating>;

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  children: [
                    _buildStatCard('Total Calificaciones', totalRatings.toString(), Icons.rate_review),
                    _buildStatCard('Utilidad Promedio', avgUsefulness.toStringAsFixed(1), Icons.thumb_up),
                    _buildStatCard('Precisión Promedio', avgAccuracy.toStringAsFixed(1), Icons.location_on),
                    _buildStatCard('Puntuación Total', ((avgUsefulness + avgAccuracy) / 2).toStringAsFixed(1), Icons.star),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('Calificaciones Recientes', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: recentRatings.length,
                    itemBuilder: (context, index) {
                      final rating = recentRatings[index];
                      return _buildRatingItem(rating.usefulness, rating.accuracy, rating.noteTitle, rating.ratedAt);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
