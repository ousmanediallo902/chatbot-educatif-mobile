// lib/screens/download_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/model_path.dart';
import '../services/update_service.dart';
import 'login_screen.dart';

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});

  @override
  State<DownloadScreen> createState() =>
      _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {

  double  _progression = 0.0;
  String  _statut      = 'Prêt à installer';
  bool    _enCours     = false;
  bool    _termine     = false;
  String? _erreur;

  static const _vert         = Color(0xFF2E7D32);
  static const _vertGradient = Color(0xFF1B5E20);

  Future<void> _telecharger() async {
    setState(() {
      _enCours = true;
      _erreur  = null;
      _statut  = 'Connexion au serveur...';
    });

    String? tempPath;

    try {
      // Récupérer infos modèle
      final infoMAJ = await UpdateService.verifierMAJ();
      if (infoMAJ == null) {
        throw Exception(
            'Impossible de récupérer version.json'
        );
      }

      final String urlModele  = infoMAJ['url'];
      final String nomFichier = infoMAJ['nom_fichier'];

      // Chemin local
      final modelDir    = File(await ModelPath.getPath())
          .parent;
      final nouveauPath = '${modelDir.path}/$nomFichier';
      tempPath          = '$nouveauPath.tmp';

      setState(() => _statut = 'Connexion...');

      final client   = http.Client();
      final request  = http.Request(
          'GET', Uri.parse(urlModele)
      );
      final response = await client.send(request);

      if (response.statusCode != 200) {
        client.close();
        throw Exception(
            'HTTP ${response.statusCode}'
        );
      }

      final total = response.contentLength ?? 0;
      int   recu  = 0;
      final sink  = File(tempPath).openWrite();

      setState(() => _statut = 'Téléchargement...');

      await for (final chunk in response.stream) {
        sink.add(chunk);
        recu += chunk.length;
        if (total > 0) {
          setState(() {
            _progression = recu / total;
            _statut =
            '${(recu / 1024 / 1024)
                .toStringAsFixed(0)} Mo '
                '/ ${(total / 1024 / 1024)
                .toStringAsFixed(0)} Mo';
          });
        }
      }

      await sink.close();
      client.close();

      setState(() => _statut = 'Installation...');
      await File(tempPath).rename(nouveauPath);
      await UpdateService.finaliserMAJ(infoMAJ);

      setState(() {
        _termine     = true;
        _enCours     = false;
        _progression = 1.0;
        _statut      = 'Modèle installé avec succès !';
      });

    } catch (e) {
      if (tempPath != null) {
        final f = File(tempPath);
        if (await f.exists()) await f.delete();
      }
      setState(() {
        _erreur  = 'Erreur : vérifiez votre connexion';
        _enCours = false;
        _statut  = 'Échec du téléchargement';
      });
      print('=== Erreur download : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _vertGradient,
              _vert,
              Color(0xFF388E3C),
            ],
            begin: Alignment.topLeft,
            end  : Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [

                const Spacer(),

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
                  'Première utilisation',
                  style: TextStyle(
                    fontSize: 14,
                    color   : Colors.white70,
                  ),
                ),

                const Spacer(),

                // Card téléchargement
                Container(
                  width  : double.infinity,
                  padding: const EdgeInsets.all(24),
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
                      Row(
                        children: [
                          Container(
                            width     : 40,
                            height    : 40,
                            decoration: BoxDecoration(
                              color       : _vert
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius
                                  .circular(12),
                            ),
                            child: const Icon(
                              Icons.download,
                              color: _vert,
                              size : 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Modèle IA',
                                  style: TextStyle(
                                    fontSize  : 16,
                                    fontWeight: FontWeight.bold,
                                    color     : Color(0xFF333333),
                                  ),
                                ),
                                Text(
                                  'Téléchargement requis '
                                      '(~105 Mo)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color   : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Info
                      Container(
                        padding   : const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color       : _vert
                              .withOpacity(0.05),
                          borderRadius: BorderRadius
                              .circular(12),
                          border: Border.all(
                            color: _vert.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: _vert,
                              size : 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Ce téléchargement est '
                                    'nécessaire une seule fois. '
                                    'L\'IA fonctionnera ensuite '
                                    'hors ligne.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color   : _vert,
                                  height  : 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Erreur
                      if (_erreur != null) ...[
                        Container(
                          width  : double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color       : Colors.red.shade50,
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
                                  _erreur!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color   : Colors
                                        .red.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Progression
                      if (_enCours || _termine) ...[
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _termine
                                  ? '✅ Terminé !'
                                  : _statut,
                              style: TextStyle(
                                fontSize  : 13,
                                fontWeight: FontWeight.w500,
                                color     : _termine
                                    ? _vert
                                    : const Color(0xFF555555),
                              ),
                            ),
                            Text(
                              '${(_progression * 100)
                                  .toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontSize  : 13,
                                fontWeight: FontWeight.bold,
                                color     : _termine
                                    ? _vert
                                    : const Color(0xFF555555),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius
                              .circular(8),
                          child: LinearProgressIndicator(
                            value          : _progression,
                            backgroundColor: Colors
                                .grey.shade200,
                            valueColor     :
                            AlwaysStoppedAnimation(
                              _termine
                                  ? Colors.green
                                  : _vert,
                            ),
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Bouton télécharger
                      if (!_enCours && !_termine)
                        SizedBox(
                          width : double.infinity,
                          child : ElevatedButton.icon(
                            onPressed: _telecharger,
                            icon     : const Icon(
                              Icons.download,
                              size: 20,
                            ),
                            label    : const Text(
                              'Télécharger le modèle IA',
                              style: TextStyle(
                                fontSize  : 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _vert,
                              foregroundColor: Colors.white,
                              padding        :
                              const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius
                                    .circular(14),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),

                      // Bouton commencer
                      if (_termine)
                        SizedBox(
                          width : double.infinity,
                          child : ElevatedButton.icon(
                            onPressed: () =>
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                    const LoginScreen(),
                                  ),
                                ),
                            icon : const Icon(
                              Icons.arrow_forward_rounded,
                              size: 20,
                            ),
                            label: const Text(
                              'Commencer',
                              style: TextStyle(
                                fontSize  : 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding        :
                              const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius
                                    .circular(14),
                              ),
                              elevation: 0,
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