import 'package:flutter/material.dart';
import 'package:int_admob/int_admob.dart';

import 'screens/home_screen.dart';
import 'screens/banner_screen.dart';
import 'screens/interstitial_screen.dart';
import 'screens/frequency_limiter_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o AdManager
  await AdManager.instance.initialize(
    config: AdConfig(
      androidIds: {
        'banner': 'ca-app-pub-3940256099942544/6300978111',
        'interstitial': 'ca-app-pub-3940256099942544/1033173712',
        'rewarded': 'ca-app-pub-3940256099942544/5354046379',
        'open_ad': 'ca-app-pub-3940256099942544/9257395921',
      },
      iosIds: {
        'banner': 'ca-app-pub-3940256099942544/2934735716',
        'interstitial': 'ca-app-pub-3940256099942544/4411468910',
        'rewarded': 'ca-app-pub-3940256099942544/1712485313',
        'open_ad': 'ca-app-pub-3940256099942544/5575463023',
      },
      environment: AdEnvironment.test,
      enableAutoPreload: true,
      // Configura o intervalo mínimo entre anúncios para 15 segundos
      interstitialShowInterval: const Duration(seconds: 15),
    ),
    enableLogging: true,
    logLevel: LogLevel.debug,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IntAdmob Example',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const HomeScreen(),
      routes: {
        '/banner': (context) => const BannerScreen(),
        '/interstitial': (context) => const InterstitialScreen(),
        '/frequency_limiter': (context) => const FrequencyLimiterScreen(),
      },
    );
  }
}
