import 'package:flutter/material.dart';
import 'package:int_admob/int_admob.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IntAdmob Example'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'IntAdmob - Flutter Package',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Este aplicativo demonstra as funcionalidades do pacote IntAdmob para integração com Google AdMob.',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Banner de exemplo
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Banner Example',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    AdBanner(
                      adSize: AdSize.banner,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Botões de navegação
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildNavigationCard(
                    context,
                    title: 'Banners',
                    icon: Icons.ad_units,
                    color: Colors.green,
                    onTap: () => Navigator.pushNamed(context, '/banner'),
                  ),
                  _buildNavigationCard(
                    context,
                    title: 'Interstitial',
                    icon: Icons.fullscreen,
                    color: Colors.orange,
                    onTap: () => Navigator.pushNamed(context, '/interstitial'),
                  ),
                  _buildNavigationCard(
                    context,
                    title: 'Frequency Limiter',
                    icon: Icons.timer,
                    color: Colors.purple,
                    onTap: () =>
                        Navigator.pushNamed(context, '/frequency_limiter'),
                  ),
                  _buildNavigationCard(
                    context,
                    title: 'Statistics',
                    icon: Icons.analytics,
                    color: Colors.red,
                    onTap: () => _showStatistics(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 48,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatistics(BuildContext context) {
    final stats = AdManager.instance.getStats();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AdManager Statistics'),
        content: SingleChildScrollView(
          child: SelectableText(
            stats.toString(),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
