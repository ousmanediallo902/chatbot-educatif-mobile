// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/eleve.dart';
import '../services/SyncService.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final db             = DatabaseHelper.instance;
  final _mdpController = TextEditingController();  // ← seul champ

  bool   _chargement = false;
  bool   _showPass   = false;
  String _erreur     = '';
  String _statut     = '';

  Future<void> _connecter() async {
    final mdp = _mdpController.text.trim();

    if (mdp.isEmpty) {
      setState(() =>
      _erreur = 'Veuillez saisir votre mot de passe.'
      );
      return;
    }

    setState(() {
      _chargement = true;
      _erreur     = '';
    });

    try {
      // 1 — Chercher dans SQLite par mot de passe
      Eleve? eleve = await db.getEleveParMotDePasse(mdp);

      // 2 — Si pas trouvé → chercher dans Firestore
      if (eleve == null) {
        setState(() =>
        _statut = 'Connexion au serveur...'
        );
        eleve = await SyncService.instance
            .verifierEleveParMDP(mdp);

        if (eleve != null) {
          await db.insererEleve(eleve);
          setState(() =>
          _statut = 'Synchronisation des cours...'
          );
          await SyncService.instance.syncDonnees(
            eleve.classeId,
          );
        }
      }

      if (eleve == null) {
        setState(() {
          _erreur     = 'Mot de passe incorrect.';
          _chargement = false;
          _statut     = '';
        });
        return;
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeScreen(eleve: eleve!),
        ),
      );

    } catch (e) {
      setState(() {
        _erreur     = 'Erreur de connexion. '
            'Vérifiez votre connexion internet.';
        _chargement = false;
        _statut     = '';
      });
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
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [

                const SizedBox(height: 40),

                // Logo
                Container(
                  width     : 90,
                  height    : 90,
                  decoration: BoxDecoration(
                    color       : Colors.white
                        .withOpacity(0.2),
                    borderRadius: BorderRadius
                        .circular(22),
                  ),
                  child: const Icon(
                    Icons.school,
                    size : 48,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 20),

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
                  'Entre ton mot de passe pour accéder',
                  style: TextStyle(
                    fontSize: 14,
                    color   : Colors.white70,
                  ),
                ),

                const SizedBox(height: 40),

                // Card formulaire
                Container(
                  padding   : const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color       : Colors.white,
                    borderRadius: BorderRadius
                        .circular(24),
                    boxShadow   : [
                      BoxShadow(
                        color     : Colors.black
                            .withOpacity(0.15),
                        blurRadius: 30,
                        offset    : const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      // Titre
                      const Text(
                        'Connexion',
                        style: TextStyle(
                          fontSize  : 20,
                          fontWeight: FontWeight.bold,
                          color     : Color(0xFF333333),
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Demande ton mot de passe '
                            'à ton enseignant',
                        style: TextStyle(
                          fontSize: 12,
                          color   : Colors.grey.shade500,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Erreur
                      if (_erreur.isNotEmpty)
                        Container(
                          margin   : const EdgeInsets
                              .only(bottom: 16),
                          padding  : const EdgeInsets
                              .all(12),
                          decoration: BoxDecoration(
                            color : Colors.red.shade50,
                            borderRadius: BorderRadius
                                .circular(12),
                            border: Border.all(
                              color: Colors.red.shade200,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.red.shade400,
                                size : 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _erreur,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color   : Colors
                                        .red.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Champ mot de passe
                      const Text(
                        'Mot de passe',
                        style: TextStyle(
                          fontSize  : 13,
                          fontWeight: FontWeight.w600,
                          color     : Color(0xFF555555),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller : _mdpController,
                        enabled    : !_chargement,
                        obscureText: !_showPass,
                        onSubmitted: (_) => _connecter(),
                        decoration : InputDecoration(
                          hintText  : 'ex: mam1234',
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: Color(0xFF2E7D32),
                            size : 20,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showPass
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey,
                              size : 20,
                            ),
                            onPressed: () => setState(
                                    () => _showPass = !_showPass
                            ),
                          ),
                          filled      : true,
                          fillColor   : const Color(
                              0xFFF5F7FA),
                          border      : OutlineInputBorder(
                            borderRadius: BorderRadius
                                .circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius
                                .circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFF2E7D32),
                              width: 1.5,
                            ),
                          ),
                          contentPadding:
                          const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical  : 14,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Bouton connexion
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _chargement
                              ? null
                              : _connecter,
                          style    : ElevatedButton
                              .styleFrom(
                            backgroundColor:
                            const Color(0xFF2E7D32),
                            foregroundColor: Colors.white,
                            padding:
                            const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius
                                  .circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: _chargement
                              ? Column(
                            mainAxisSize:
                            MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width : 22,
                                height: 22,
                                child :
                                CircularProgressIndicator(
                                  color     : Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              ),
                              if (_statut.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _statut,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color   : Colors.white70,
                                  ),
                                ),
                              ],
                            ],
                          )
                              : const Text(
                            'Se connecter',
                            style: TextStyle(
                              fontSize  : 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Info
                Container(
                  padding   : const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color       : Colors.white
                        .withOpacity(0.15),
                    borderRadius: BorderRadius
                        .circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.white70,
                        size : 20,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Ton enseignant te donne '
                              'ton mot de passe.\n'
                              'L\'IA fonctionne hors ligne.',
                          style: TextStyle(
                            fontSize: 12,
                            color   : Colors.white70,
                            height  : 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Édu-IA Primaire — Sénégal 🇸🇳',
                  style: TextStyle(
                    fontSize: 12,
                    color   : Colors.white54,
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
