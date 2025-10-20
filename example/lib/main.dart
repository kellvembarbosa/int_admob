import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:int_admob/int_admob.dart';

import 'screens/home_screen.dart';
import 'screens/banner_screen.dart';
import 'screens/interstitial_screen.dart';
import 'screens/frequency_limiter_screen.dart';
import 'test_ad_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Detecta a plataforma atual
  final isAndroid = defaultTargetPlatform == TargetPlatform.android;

  // Inicializa o AdManager com IDs de teste corretos
  await AdManager.instance.initialize(
    config: AdConfig(
      androidIds: TestAdConfig.getAllAdUnitIds(isAndroid: true),
      iosIds: TestAdConfig.getAllAdUnitIds(isAndroid: false),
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
