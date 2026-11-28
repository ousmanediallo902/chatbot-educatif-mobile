// lib/screens/a_propos_screen.dart

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../services/model_path.dart';

class AproposScreen extends StatefulWidget {
  const AproposScreen({super.key});

  @override
  State<AproposScreen> createState() => _AproposScreenState();
}

class _AproposScreenState extends State<AproposScreen> {

  String _version       = '...';
  String _nomModele     = '...';
  bool   _modelePresent = false;

  @override
  void initState() {
    super.initState();
    _chargerVersion();
  }

  Future<void> _chargerVersion() async {
    try {
      final info    = await PackageInfo.fromPlatform();
      final nom     = await ModelPath.getNomFichier();
      final present = await ModelPath.exists();
      if (!mounted) return;
      setState(() {
        _version       = info.version;
        _nomModele     = nom;
        _modelePresent = present;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
              begin : Alignment.topLeft,
              end   : Alignment.bottomRight,
            ),
          ),
        ),
        elevation : 0,
        iconTheme : const IconThemeData(color: Colors.white),
        title     : Row(
          children: [
            Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.info_outline,
                color: Colors.white,
                size : 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'À propos',
              style: TextStyle(
                color     : Colors.white,
                fontSize  : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [

            const SizedBox(height: 16),

            Container(
              width     : 90,
              height    : 90,
              decoration: BoxDecoration(
                color       : const Color(0xFF2E7D32).withOpacity(0.1),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.school,
                size : 48,
                color: Color(0xFF2E7D32),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'Édu-IA Primaire',
              style: TextStyle(
                fontSize  : 22,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              'Version $_version',
              style: const TextStyle(
                fontSize: 14,
                color   : Colors.grey,
              ),
            ),

            const SizedBox(height: 32),

            _ligneInfo(Icons.psychology,    'Moteur IA',       'llama.cpp — inférence locale'),
            _ligneModele(),
            _ligneInfo(Icons.offline_bolt, 'Mode hors ligne', 'Fonctionne sans internet'),
            _ligneInfo(Icons.school,       'Niveau',          'École primaire — Sénégal'),
            _ligneInfo(Icons.book,         'Matières',        'IST · Géographie · Histoire'),
            _ligneInfo(Icons.security,     'Données',         'Stockées localement, privées'),

            const SizedBox(height: 32),

            const Text(
              'Édu-IA Primaire — Sénégal 🇸🇳',
              style: TextStyle(
                fontSize: 12,
                color   : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligneModele() {
    final nomCourt = _nomModele.replaceAll('.gguf', '');
    final statut   = _modelePresent ? 'Chargé ✓' : 'Non installé';
    final couleur  = _modelePresent
      ? const Color(0xFF2E7D32)
      : const Color(0xFFE65100);

    return Container(
      margin    : const EdgeInsets.only(bottom: 10),
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width     : 36,
            height    : 36,
            decoration: BoxDecoration(
              color       : const Color(0xFF2E7D32).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.smart_toy_outlined,
              color: Color(0xFF2E7D32),
              size : 18,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Modèle IA',
                  style: TextStyle(
                    fontSize: 12,
                    color   : Colors.grey,
                  ),
                ),
                Text(
                  nomCourt,
                  style: const TextStyle(
                    fontSize  : 13,
                    fontWeight: FontWeight.w600,
                    color     : Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding   : const EdgeInsets.symmetric(
              horizontal: 8, vertical: 3,
            ),
            decoration: BoxDecoration(
              color       : couleur.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statut,
              style: TextStyle(
                fontSize  : 11,
                color     : couleur,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligneInfo(IconData icone, String titre, String valeur) {
    return Container(
      margin    : const EdgeInsets.only(bottom: 10),
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width     : 36,
            height    : 36,
            decoration: BoxDecoration(
              color       : const Color(0xFF2E7D32).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icone, color: const Color(0xFF2E7D32), size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    fontSize  : 12,
                    color     : Colors.grey,
                  ),
                ),
                Text(
                  valeur,
                  style: const TextStyle(
                    fontSize  : 14,
                    fontWeight: FontWeight.w600,
                    color     : Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
