// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../database/database_helper.dart';
import '../models/eleve.dart';
import '../services/SyncService.dart';
import '../services/apk_update_service.dart';
import '../services/update_service.dart';
import '../services/model_path.dart';
import 'chat_screen.dart';
import 'cours_screen.dart';
import 'qcm_screen.dart';
import 'progression_screen.dart';
import 'update_screen_apk.dart';
import 'update_screen.dart';
import 'login_screen.dart';
import 'a_propos_screen.dart';

class HomeScreen extends StatefulWidget {
  final Eleve eleve;

  const HomeScreen({super.key, required this.eleve});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  Map<String, dynamic>? _infoMAJ;
  Map<String, dynamic>? _infoMAJApk;
  int    _nbCours     = 0;
  int    _nbQuestions = 0;
  double _moyenne     = 0.0;
  String _nomClasse   = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _chargerStats();
    await _verifierMAJ();

    // Sync en arrière-plan
    SyncService.instance
      .syncSiConnecte(widget.eleve.classeId)
      .then((_) => _chargerStats());
  }

  // Charger stats depuis SQLite
  Future<void> _chargerStats() async {
    try {
      final db    = DatabaseHelper.instance;
      final cours = await db.getCoursDeLaClasse(
        widget.eleve.classeId,
      );
      final msgs  = await db.getNbMessagesParEleve(
        widget.eleve.id,
      );
      final moy   = await db.getScoreMoyenGlobal(
        widget.eleve.id,
      );

      final nomClasse = await SyncService.instance
        .getNomClasse(widget.eleve.classeId);

      if (!mounted) return;
      setState(() {
        _nbCours     = cours.length;
        _nbQuestions = msgs;
        _moyenne     = moy;
        _nomClasse   = nomClasse;
      });
    } catch (e) {
      print('Erreur stats : $e');
    }
  }

  Future<void> _verifierMAJ() async {
    try {
      final infoModele = await UpdateService.verifierMAJ();
      if (!mounted) return;
      setState(() => _infoMAJ = infoModele);
    } catch (e) {
      print("Erreur MAJ modèle : $e");
    }
    try {
      final infoApk = await ApkUpdateService.verifierMAJ();
      if (!mounted) return;
      setState(() => _infoMAJApk = infoApk);
    } catch (e) {
      print("Erreur MAJ APK : $e");
    }
  }

  void _deconnecter() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Déconnexion'),
        content: const Text(
          'Voulez-vous vous déconnecter ?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const LoginScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor : Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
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
        elevation: 0,
        title: Row(
          children: [
            Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.school,
                color: Colors.white,
                size : 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Édu-IA Primaire',
              style: TextStyle(
                color     : Colors.white,
                fontSize  : 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          // Bouton À propos
          Container(
            margin: const EdgeInsets.only(right: 4),
            child: IconButton(
              icon   : Container(
                width     : 32,
                height    : 32,
                decoration: BoxDecoration(
                  color       : Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.info_outline,
                  color: Colors.white,
                  size : 18,
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AproposScreen()
                ),
              ),
            ),
          ),
          // Bouton déconnexion
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                width     : 32,
                height    : 32,
                decoration: BoxDecoration(
                  color       : Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.logout,
                  color: Colors.white,
                  size : 18,
                ),
              ),
              onPressed: _deconnecter,
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ===== BANNIÈRE MAJ APK =====
            if (_infoMAJApk != null)
              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UpdateScreenApk(
                        infoMAJ: _infoMAJApk!,
                      ),
                    ),
                  );
                  if (!mounted) return;
                  setState(() => _infoMAJApk = null);
                },
                child: Container(
                  width      : double.infinity,
                  margin     : const EdgeInsets.only(bottom: 16),
                  padding    : const EdgeInsets.all(14),
                  decoration : BoxDecoration(
                    color       : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border      : Border.all(
                      color: Colors.red.shade200
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width     : 36,
                        height    : 36,
                        decoration: BoxDecoration(
                          color       : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.system_update,
                          color: Colors.red,
                          size : 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Nouvelle version — v${_infoMAJApk!['version']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize  : 13,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size : 14,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),

            // ===== BANNIÈRE MAJ MODÈLE =====
            if (_infoMAJ != null)
              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UpdateScreen(
                        infoMAJ: _infoMAJ!,
                      ),
                    ),
                  );
                  await UpdateService.sauvegarderVersion(
                    _infoMAJ!['version'],
                  );
                  if (!mounted) return;
                  setState(() => _infoMAJ = null);
                },
                child: Container(
                  width      : double.infinity,
                  margin     : const EdgeInsets.only(bottom: 16),
                  padding    : const EdgeInsets.all(14),
                  decoration : BoxDecoration(
                    color       : Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border      : Border.all(
                      color: Colors.amber.shade200
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width     : 36,
                        height    : 36,
                        decoration: BoxDecoration(
                          color       : Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: Colors.amber,
                          size : 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Nouveau modèle — v${_infoMAJ!['version']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize  : 13,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size : 14,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),

            // ===== CARTE ÉLÈVE =====
            Container(
              width      : double.infinity,
              padding    : const EdgeInsets.all(18),
              decoration : BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF388E3C)],
                  begin : Alignment.topLeft,
                  end   : Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow   : [
                  BoxShadow(
                    color     : const Color(0xFF2E7D32).withOpacity(0.3),
                    blurRadius: 20,
                    offset    : const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'École Primaire',
                    style: TextStyle(
                      color   : Colors.white.withOpacity(0.75),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // Avatar
                      Container(
                        width     : 54,
                        height    : 54,
                        decoration: BoxDecoration(
                          color : Colors.white.withOpacity(0.2),
                          shape : BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            widget.eleve.nom[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize  : 24,
                              fontWeight: FontWeight.bold,
                              color     : Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bonjour, ${widget.eleve.nom} !',
                              style: const TextStyle(
                                fontSize  : 18,
                                fontWeight: FontWeight.bold,
                                color     : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _nomClasse.isEmpty
                                ? 'Chargement...'
                                : 'Classe : $_nomClasse',
                              style: TextStyle(
                                fontSize: 13,
                                color   : Colors.white.withOpacity(0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.school,
                        color: Colors.white,
                        size : 32,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ===== STATS RAPIDES =====
            Container(
              padding    : const EdgeInsets.all(16),
              decoration : BoxDecoration(
                color       : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow   : [
                  BoxShadow(
                    color     : Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset    : const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mes statistiques',
                    style: TextStyle(
                      fontSize  : 14,
                      fontWeight: FontWeight.bold,
                      color     : Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _carteStats(
                        valeur : '$_nbCours',
                        label  : 'Cours',
                        couleur: const Color(0xFF2E7D32),
                        bg     : const Color(0xFFE8F5E9),
                      ),
                      const SizedBox(width: 10),
                      _carteStats(
                        valeur : '${_moyenne.toStringAsFixed(0)}%',
                        label  : 'Moyenne',
                        couleur: const Color(0xFFE65100),
                        bg     : const Color(0xFFFFF3E0),
                      ),
                      const SizedBox(width: 10),
                      _carteStats(
                        valeur : '$_nbQuestions',
                        label  : 'Questions',
                        couleur: const Color(0xFF6A1B9A),
                        bg     : const Color(0xFFF3E5F5),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ===== TITRE =====
            const Text(
              'Que veux-tu faire ?',
              style: TextStyle(
                fontSize  : 16,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),

            const SizedBox(height: 12),

            // ===== GRILLE ACTIONS =====
            GridView.count(
              crossAxisCount  : 2,
              shrinkWrap      : true,
              physics         : const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing : 12,
              childAspectRatio: 1.05,
              children: [

                _carteAction(
                  titre    : 'Mes Cours',
                  sousTitre: 'Lire et apprendre',
                  icone    : Icons.menu_book,
                  couleur  : const Color(0xFF2E7D32),
                  bg       : const Color(0xFFE8F5E9),
                  onTap    : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CoursScreen(
                        eleve: widget.eleve,
                      ),
                    ),
                  ).then((_) => _chargerStats()),
                ),

                _carteAction(
                  titre    : 'Poser une question',
                  sousTitre: 'Assistant IA',
                  icone    : Icons.chat_bubble_outline,
                  couleur  : const Color(0xFF1565C0),
                  bg       : const Color(0xFFE3F2FD),
                  onTap    : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        eleve: widget.eleve,
                      ),
                    ),
                  ).then((_) => _chargerStats()),
                ),

                _carteAction(
                  titre    : 'QCM',
                  sousTitre: 'Tester mes connaissances',
                  icone    : Icons.quiz_outlined,
                  couleur  : const Color(0xFFE65100),
                  bg       : const Color(0xFFFFF3E0),
                  onTap    : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QcmScreen(
                        eleve: widget.eleve,
                      ),
                    ),
                  ).then((_) => _chargerStats()),
                ),

                _carteAction(
                  titre    : 'Ma Progression',
                  sousTitre: 'Voir mes résultats',
                  icone    : Icons.bar_chart,
                  couleur  : const Color(0xFF6A1B9A),
                  bg       : const Color(0xFFF3E5F5),
                  onTap    : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProgressionScreen(
                        eleve: widget.eleve,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ===== CARTE INFO =====
            Container(
              width      : double.infinity,
              padding    : const EdgeInsets.all(14),
              decoration : BoxDecoration(
                color       : const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(14),
                border      : Border.all(
                  color: const Color(0xFFFFCC02),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width     : 36,
                    height    : 36,
                    decoration: BoxDecoration(
                      color       : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.info_outline,
                      color: Color(0xFFF57F17),
                      size : 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'IST · Géographie · Histoire\n'
                      'L\'IA fonctionne entièrement hors ligne.',
                      style: TextStyle(
                        fontSize: 12,
                        color   : Color(0xFFF57F17),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ===== BOUTON À PROPOS =====
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AproposScreen()
                ),
              ),
              child: Container(
                width      : double.infinity,
                padding    : const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14
                ),
                decoration : BoxDecoration(
                  color       : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow   : [
                    BoxShadow(
                      color     : Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset    : const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width     : 40,
                      height    : 40,
                      decoration: BoxDecoration(
                        color       : const Color(0xFF2E7D32)
                          .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        color: Color(0xFF2E7D32),
                        size : 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'À propos du système',
                            style: TextStyle(
                              fontSize  : 14,
                              fontWeight: FontWeight.w600,
                              color     : Color(0xFF333333),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Modèle IA, version, moteur...',
                            style: TextStyle(
                              fontSize: 12,
                              color   : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size : 14,
                      color: Colors.grey,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ===== CARTE STATS =====
  Widget _carteStats({
    required String valeur,
    required String label,
    required Color  couleur,
    required Color  bg,
  }) {
    return Expanded(
      child: Container(
        padding    : const EdgeInsets.symmetric(
          vertical: 12, horizontal: 8
        ),
        decoration : BoxDecoration(
          color       : bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              valeur,
              style: TextStyle(
                fontSize  : 20,
                fontWeight: FontWeight.bold,
                color     : couleur,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color   : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== CARTE ACTION =====
  Widget _carteAction({
    required String       titre,
    required String       sousTitre,
    required IconData     icone,
    required Color        couleur,
    required Color        bg,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color       : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow   : [
            BoxShadow(
              color     : Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset    : const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width     : 46,
                height    : 46,
                decoration: BoxDecoration(
                  color       : bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icone,
                  color: couleur,
                  size : 24,
                ),
              ),
              const Spacer(),
              Text(
                titre,
                style: const TextStyle(
                  fontSize  : 14,
                  fontWeight: FontWeight.bold,
                  color     : Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                sousTitre,
                style: const TextStyle(
                  fontSize: 11,
                  color   : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}