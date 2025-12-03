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
  
  int? _selectedYear;
  List<int> _availableYears = [];
  bool _isLoadingYears = true;

  @override
  void initState() {
    super.initState();
    _loadAvailableYears();
  }

  Future<void> _loadAvailableYears() async {
    try {
      final years = await RatingService.getAvailableYears(uid);
      if (mounted) {
        setState(() {
          _availableYears = years;
          _selectedYear = null;
          _isLoadingYears = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingYears = false;
        });
      }
    }
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color iconColor) {
    return Card(
      color: Colors.grey.shade900,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYearSelector() {
    if (_isLoadingYears) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFffc40c).withOpacity(0.3)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFffc40c),
              ),
            ),
            SizedBox(width: 8),
            Text('Cargando años...', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFffc40c).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.filter_list, color: Color(0xFFffc40c), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Filtrar por año:',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          if (_availableYears.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFffc40c),
                borderRadius: BorderRadius.circular(6),
              ),
              child: DropdownButton<int?>(
                value: _selectedYear,
                underline: const SizedBox(),
                dropdownColor: Colors.grey.shade800,
                isDense: true,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black, size: 18),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Todos'),
                  ),
                  ..._availableYears.map((year) {
                    return DropdownMenuItem<int?>(
                      value: year,
                      child: Text('$year'),
                    );
                  }),
                ],
                onChanged: (newYear) {
                  setState(() => _selectedYear = newYear);
                },
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade700,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Sin datos',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRatingItem(Rating rating) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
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
                Text(
                  rating.noteTitle,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${rating.ratedAt.day}/${rating.ratedAt.month}/${rating.ratedAt.year}',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  const Icon(Icons.thumb_up, color: Colors.green, size: 14),
                  const SizedBox(width: 4),
                  Text('${rating.usefulness}/5',
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.orange, size: 14),
                  const SizedBox(width: 4),
                  Text('${rating.accuracy}/5',
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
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
        elevation: 0,
      ),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: RatingService.getUserStats(uid, year: _selectedYear),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFffc40c)),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!['totalRatings'] == 0) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildYearSelector(),
                  const SizedBox(height: 40),
                  Icon(Icons.assessment, color: Colors.grey.shade600, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    _selectedYear != null
                        ? 'No hay calificaciones en $_selectedYear'
                        : 'No hay calificaciones aún',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Finaliza algunas notas para ver tus estadísticas',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final stats = snapshot.data!;
          final avgUsefulness = stats['avgUsefulness'] as double;
          final avgAccuracy = stats['avgAccuracy'] as double;
          final avgCombined = stats['avgCombined'] as double;
          final totalRatings = stats['totalRatings'] as int;
          final recentRatings = stats['recentRatings'] as List<Rating>;

          // CLAVE: Todo dentro de un SingleChildScrollView para evitar overflow
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Selector de año
                _buildYearSelector(),

                // Tarjetas de estadísticas
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true, // IMPORTANTE
                  physics: const NeverScrollableScrollPhysics(), // IMPORTANTE
                  childAspectRatio: 1.3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  children: [
                    _buildStatCard(
                      'Total Calificaciones',
                      totalRatings.toString(),
                      Icons.rate_review,
                      const Color(0xFF4285f4),
                    ),
                    _buildStatCard(
                      'Utilidad Promedio',
                      avgUsefulness.toStringAsFixed(1),
                      Icons.thumb_up,
                      Colors.green,
                    ),
                    _buildStatCard(
                      'Precisión Promedio',
                      avgAccuracy.toStringAsFixed(1),
                      Icons.location_on,
                      Colors.orange,
                    ),
                    _buildStatCard(
                      'Puntuación Total',
                      avgCombined.toStringAsFixed(1),
                      Icons.star,
                      const Color(0xFFffc40c),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Header calificaciones recientes
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Calificaciones Recientes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (recentRatings.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFffc40c).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${recentRatings.length}',
                          style: const TextStyle(
                            color: Color(0xFFffc40c),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Lista de calificaciones
                if (recentRatings.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade900,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        _selectedYear != null
                            ? 'No hay calificaciones en $_selectedYear'
                            : 'No hay calificaciones recientes',
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                      ),
                    ),
                  )
                else
                  // Usar ListView dentro del Column con shrinkWrap
                  ListView.builder(
                    shrinkWrap: true, // IMPORTANTE
                    physics: const NeverScrollableScrollPhysics(), // IMPORTANTE
                    itemCount: recentRatings.length,
                    itemBuilder: (context, index) {
                      return _buildRatingItem(recentRatings[index]);
                    },
                  ),

                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}