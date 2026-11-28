// lib/main.dart

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:permission_handler/permission_handler.dart';
import 'firebase_options.dart';
import 'services/model_path.dart';
import 'screens/login_screen.dart';
import 'screens/download_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MonApp());
}

class MonApp extends StatelessWidget {
  const MonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title                     : 'Assistant Éducatif',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
        ),
        useMaterial3: true,
        fontFamily  : 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() =>
      _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  String _statut = 'Initialisation...';

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {

    // Permissions
    setState(() =>
    _statut = 'Vérification des permissions...'
    );
    await _demanderPermissions();

    // Vérifier modèle
    setState(() =>
    _statut = 'Vérification du modèle IA...'
    );
    final modeleOk = await _verifierModele();

    if (!mounted) return;

    // Navigation
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => modeleOk
            ? const LoginScreen()
            : const DownloadScreen(),
      ),
    );
  }

  Future<void> _demanderPermissions() async {
    try {
      await Permission.storage.request();
      await Permission.manageExternalStorage.request();
      print('=== Permissions demandées');
    } catch (e) {
      print('=== Erreur permissions : $e');
    }
  }

  Future<bool> _verifierModele() async {
    try {
      final existe = await ModelPath.exists();
      final path   = await ModelPath.getPath();
      print('=== Modèle : $path');
      print('=== Existe : $existe');
      return existe;
    } catch (e) {
      print('=== Erreur vérification : $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF1B5E20),
              Color(0xFF2E7D32),
              Color(0xFF388E3C),
            ],
            begin: Alignment.topLeft,
            end  : Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              // Logo
              Container(
                width     : 100,
                height    : 100,
                decoration: BoxDecoration(
                  color       : Colors.white
                      .withOpacity(0.2),
                  borderRadius: BorderRadius
                      .circular(24),
                ),
                child: const Icon(
                  Icons.school,
                  size : 54,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Édu-IA Primaire',
                style: TextStyle(
                  fontSize  : 26,
                  fontWeight: FontWeight.bold,
                  color     : Colors.white,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Assistant Éducatif — Sénégal 🇸🇳',
                style: TextStyle(
                  fontSize: 14,
                  color   : Colors.white70,
                ),
              ),

              const SizedBox(height: 48),

              const SizedBox(
                width : 36,
                height: 36,
                child : CircularProgressIndicator(
                  color      : Colors.white,
                  strokeWidth: 2.5,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                _statut,
                style: const TextStyle(
                  fontSize: 13,
                  color   : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}