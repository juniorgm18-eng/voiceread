import 'package:flutter/material.dart';

class DashboardPage extends StatelessWidget {
  final int totalBooks;
  final int booksFinished;
  final int totalPagesRead;
  final int totalMinutes;
  final bool isDarkMode;
  final VoidCallback onClose;

  const DashboardPage({
    super.key,
    required this.totalBooks,
    required this.booksFinished,
    required this.totalPagesRead,
    required this.totalMinutes,
    required this.isDarkMode,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard', overflow: TextOverflow.visible),
        backgroundColor: isDarkMode ? Colors.grey[900] : Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: onClose,
            tooltip: 'Fechar',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Estatísticas de Leitura',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            _buildStatCard(
              icon: Icons.library_books,
              title: 'Livros Adicionados',
              value: totalBooks.toString(),
              color: Colors.blue,
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              icon: Icons.check_circle,
              title: 'Livros Finalizados',
              value: booksFinished.toString(),
              color: Colors.green,
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              icon: Icons.menu_book,
              title: 'Páginas Lidas',
              value: totalPagesRead.toString(),
              color: Colors.orange,
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              icon: Icons.timer,
              title: 'Tempo de Leitura',
              value: _formatMinutes(totalMinutes),
              color: Colors.purple,
            ),
            const SizedBox(height: 24),
            const Text(
              'Progresso',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (totalBooks > 0) ...[
              LinearProgressIndicator(
                value: totalBooks > 0 ? booksFinished / totalBooks : 0,
                backgroundColor: Colors.grey[300],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
              ),
              const SizedBox(height: 8),
              Text(
                '${((booksFinished / totalBooks) * 100).toStringAsFixed(1)}% dos livros finalizados',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ] else ...[
              const Text(
                'Adicione livros para ver seu progresso!',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                Text(
                  value,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) {
      return '$minutes min';
    } else {
      int hours = minutes ~/ 60;
      int mins = minutes % 60;
      return '${hours}h ${mins}min';
    }
  }
}
