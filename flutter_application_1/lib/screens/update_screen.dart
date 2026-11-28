// // lib/screens/update_screen.dart

// lib/screens/update_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/model_path.dart';
import '../services/update_service.dart';

class UpdateScreen extends StatefulWidget {
  final Map<String, dynamic> infoMAJ;
  const UpdateScreen({super.key, required this.infoMAJ});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {

  double  _progression = 0.0;
  String  _statut      = 'Prêt à mettre à jour';
  bool    _enCours     = false;
  bool    _termine     = false;
  String? _erreur;

  Future<void> _mettreAJour() async {
    setState(() {
      _enCours = true;
      _erreur  = null;
      _statut  = 'Connexion...';
    });

    String? tempPath;

    try {
      final url        = widget.infoMAJ['url'] as String;
      final version    = widget.infoMAJ['version'] as String;
      final nomFichier = widget.infoMAJ['nom_fichier'] as String?
          ?? await ModelPath.getNomFichier();
      final tailleAttendue =
          (widget.infoMAJ['taille'] as num?)?.toInt() ?? 0;

      final modelDir    = File(await ModelPath.getPath()).parent;
      final nouveauPath = '${modelDir.path}/$nomFichier';
      tempPath          = '$nouveauPath.tmp';

      // ===== VÉRIFIER REPRISE =====
      final tempFile = File(tempPath);
      int   dejaRecu = 0;

      if (await tempFile.exists()) {
        dejaRecu = await tempFile.length();
        print('=== Reprise depuis : $dejaRecu octets');
      }

      // Déjà complet — activer directement
      if (tailleAttendue > 0 && dejaRecu >= tailleAttendue) {
        print('=== Fichier déjà complet');
        await File(tempPath).rename(nouveauPath);
        await UpdateService.finaliserMAJ(widget.infoMAJ);
        setState(() {
          _termine     = true;
          _enCours     = false;
          _progression = 1.0;
          _statut      = 'Mise à jour v$version installée !';
        });
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed('/home');
        return;
      }

      // ===== REQUÊTE AVEC RANGE =====
      final client  = http.Client();
      final request = http.Request('GET', Uri.parse(url));

      if (dejaRecu > 0) {
        request.headers['Range'] = 'bytes=$dejaRecu-';
        print('=== Range: bytes=$dejaRecu-');
        setState(() => _statut =
            'Reprise depuis '
            '${(dejaRecu / 1024 / 1024).toStringAsFixed(0)} Mo...');
      }

      final response = await client.send(request);

      final statusOk = response.statusCode == 200 ||
                       response.statusCode == 206;

      if (!statusOk) {
        client.close();
        throw Exception(
            'Téléchargement échoué (HTTP ${response.statusCode})');
      }

      // Serveur ne supporte pas Range → recommencer à zéro
      if (response.statusCode == 200 && dejaRecu > 0) {
        print('=== Serveur ne supporte pas Range — reprise à zéro');
        dejaRecu = 0;
      }

      final total = (response.contentLength ?? 0) + dejaRecu;
      int   recu  = dejaRecu;

      // Append si reprise sinon écriture normale
      final sink = dejaRecu > 0
          ? tempFile.openWrite(mode: FileMode.append)
          : tempFile.openWrite();

      setState(() => _statut = 'Téléchargement...');

      await for (final chunk in response.stream) {
        sink.add(chunk);
        recu += chunk.length;
        if (total > 0) {
          setState(() {
            _progression = recu / total;
            _statut =
                '${(_progression * 100).toStringAsFixed(0)}%'
                ' — ${(recu / 1024 / 1024).toStringAsFixed(0)}'
                ' / ${(total / 1024 / 1024).toStringAsFixed(0)} Mo';
          });
        }
      }

      await sink.close();
      client.close();

      // ===== ACTIVATION =====
      setState(() => _statut = 'Installation...');
      await File(tempPath).rename(nouveauPath);
      await UpdateService.finaliserMAJ(widget.infoMAJ);

      setState(() {
        _termine     = true;
        _enCours     = false;
        _progression = 1.0;
        _statut      = 'Mise à jour v$version installée !';
      });

      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');

    } catch (e) {
      // Ne pas supprimer .tmp — garder pour reprise
      print('=== Erreur MAJ : $e');
      setState(() {
        _erreur  =
            'Connexion interrompue — cliquez Réessayer pour reprendre';
        _enCours = false;
        _statut  = 'Téléchargement interrompu';
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF1B5E20),
                Color(0xFF2E7D32),
              ],
              begin: Alignment.topLeft,
              end  : Alignment.bottomRight,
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
                Icons.system_update,
                color: Colors.white,
                size : 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Mise à jour modèle',
              style: TextStyle(
                color     : Colors.white,
                fontSize  : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Container(
              width      : 80,
              height     : 80,
              decoration : BoxDecoration(
                color : const Color(0xFF2E7D32).withOpacity(0.1),
                shape : BoxShape.circle,
              ),
              child: const Icon(
                Icons.system_update,
                size  : 42,
                color : Color(0xFF2E7D32),
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'Version ${widget.infoMAJ['version']} disponible',
              style: const TextStyle(
                fontSize   : 20,
                fontWeight : FontWeight.bold,
                color      : Color(0xFF2E7D32),
              ),
            ),

            const SizedBox(height: 12),

            if (widget.infoMAJ['changelog'] != null)
              Container(
                padding    : const EdgeInsets.all(12),
                decoration : BoxDecoration(
                  color        : Colors.green.shade50,
                  borderRadius : BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color : Color(0xFF2E7D32),
                      size  : 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.infoMAJ['changelog'],
                        style: const TextStyle(
                          fontSize : 13,
                          color    : Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 32),

            if (_enCours || _termine) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value           : _progression,
                  backgroundColor : Colors.grey.shade200,
                  valueColor      : AlwaysStoppedAnimation(
                    _termine
                        ? Colors.green
                        : const Color(0xFF2E7D32),
                  ),
                  minHeight: 12,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _statut,
                style: TextStyle(
                  fontSize : 13,
                  color    : _termine ? Colors.green : Colors.grey,
                ),
              ),
              const SizedBox(height: 24),
            ],

            if (_erreur != null) ...[
              Container(
                padding    : const EdgeInsets.all(12),
                decoration : BoxDecoration(
                  color        : Colors.red.shade50,
                  borderRadius : BorderRadius.circular(12),
                  border       : Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size : 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _erreur!,
                        style: const TextStyle(
                          color    : Colors.red,
                          fontSize : 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (!_enCours && !_termine) ...[
              SizedBox(
                width  : double.infinity,
                height : 50,
                child  : ElevatedButton.icon(
                  onPressed : _mettreAJour,
                  icon      : const Icon(Icons.download),
                  label     : Text(
                    // Changer le texte si reprise possible
                    _erreur != null
                        ? 'Reprendre le téléchargement'
                        : 'Mettre à jour maintenant',
                    style: const TextStyle(fontSize: 15),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor : const Color(0xFF2E7D32),
                    foregroundColor : Colors.white,
                    shape           : RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width  : double.infinity,
                height : 50,
                child  : OutlinedButton(
                  onPressed : () => Navigator.pop(context),
                  style     : OutlinedButton.styleFrom(
                    foregroundColor : Colors.grey,
                    shape           : RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Plus tard'),
                ),
              ),
            ],

            if (_termine)
              SizedBox(
                width  : double.infinity,
                height : 50,
                child  : ElevatedButton.icon(
                  onPressed : () =>
                      Navigator.of(context).pushReplacementNamed('/home'),
                  icon      : const Icon(Icons.check),
                  label     : const Text('Terminé'),
                  style     : ElevatedButton.styleFrom(
                    backgroundColor : Colors.green,
                    foregroundColor : Colors.white,
                    shape           : RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}













// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import '../services/model_path.dart';
// import '../services/update_service.dart';

// class UpdateScreen extends StatefulWidget {
//   final Map<String, dynamic> infoMAJ;
//   const UpdateScreen({super.key, required this.infoMAJ});

//   @override
//   State<UpdateScreen> createState() => _UpdateScreenState();
// }

// class _UpdateScreenState extends State<UpdateScreen> {

//   double  _progression = 0.0;
//   String  _statut      = 'Prêt à mettre à jour';
//   bool    _enCours     = false;
//   bool    _termine     = false;
//   String? _erreur;

//   Future<void> _mettreAJour() async {
//     setState(() {
//       _enCours = true;
//       _erreur  = null;
//       _statut  = 'Connexion...';
//     });

//     String? tempPath;

//     try {
//       final url        = widget.infoMAJ['url'] as String;
//       final version    = widget.infoMAJ['version'] as String;
//       final nomFichier = widget.infoMAJ['nom_fichier'] as String? ??
//           await ModelPath.getNomFichier();

//       // ✅ Télécharger dans un fichier temporaire nommé d'après le
//       // NOUVEAU fichier annoncé par le serveur (et pas l'ancien),
//       // sinon le nouveau nom n'est jamais pris en compte.
//       final modelDir    = File(await ModelPath.getPath()).parent;
//       final nouveauPath = '${modelDir.path}/$nomFichier';
//       tempPath = '$nouveauPath.tmp';

//       final client   = http.Client();
//       final request  = http.Request('GET', Uri.parse(url));
//       final response = await client.send(request);

//       if (response.statusCode != 200) {
//         client.close();
//         throw Exception('Téléchargement échoué (HTTP ${response.statusCode})');
//       }

//       final total = response.contentLength ?? 0;
//       int   recu  = 0;
//       final sink  = File(tempPath).openWrite();

//       setState(() => _statut = 'Téléchargement...');

//       await for (final chunk in response.stream) {
//         sink.add(chunk);
//         recu += chunk.length;
//         if (total > 0) {
//           setState(() {
//             _progression = recu / total;
//             _statut =
//                 '${(_progression * 100).toStringAsFixed(0)}%'
//                 ' — ${(recu / 1024 / 1024).toStringAsFixed(0)}'
//                 ' / ${(total / 1024 / 1024).toStringAsFixed(0)} Mo';
//           });
//         }
//       }

//       await sink.close();
//       client.close();

//       // ✅ Téléchargement réussi → activer le nouveau modèle
//       setState(() => _statut = 'Installation...');

//       // Renomme .tmp → nom définitif (remplace atomiquement l'ancien
//       // fichier s'il portait déjà ce nom)
//       await File(tempPath).rename(nouveauPath);

//       // Supprime l'ancien modèle s'il portait un nom différent, puis
//       // enregistre le nouveau nom de fichier + la nouvelle version
//       await UpdateService.finaliserMAJ(widget.infoMAJ);

//       setState(() {
//         _termine     = true;
//         _enCours     = false;
//         _progression = 1.0;
//         _statut      = 'Mise à jour v$version installée !';
//       });

//       // Rediriger vers l'écran d'accueil après un court délai
//       await Future.delayed(const Duration(seconds: 1));
//       if (!mounted) return;
//       Navigator.of(context).pushReplacementNamed('/home');

//     } catch (e) {
//       // ✅ Échec → supprimer le fichier temporaire
//       if (tempPath != null) {
//         final tempFile = File(tempPath);
//         if (await tempFile.exists()) {
//           await tempFile.delete();
//         }
//       }

//       setState(() {
//         _erreur  = 'Erreur : vérifiez votre connexion';
//         _enCours = false;
//         _statut  = 'Échec de la mise à jour';
//       });
//       print('=== Erreur MAJ : $e');
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF5F7FA),
//       appBar: AppBar(
//         backgroundColor : const Color(0xFF2E7D32),
//         title           : const Text(
//           'Mise à jour du modèle',
//           style: TextStyle(color: Colors.white),
//         ),
//         iconTheme: const IconThemeData(
//             color: Colors.white),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(32),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [

//             Container(
//               width      : 80,
//               height     : 80,
//               decoration : BoxDecoration(
//                 color : const Color(0xFF2E7D32)
//                     .withOpacity(0.1),
//                 shape : BoxShape.circle,
//               ),
//               child: const Icon(
//                 Icons.system_update,
//                 size  : 42,
//                 color : Color(0xFF2E7D32),
//               ),
//             ),

//             const SizedBox(height: 24),

//             Text(
//               'Version ${widget.infoMAJ['version']} disponible',
//               style: const TextStyle(
//                 fontSize   : 20,
//                 fontWeight : FontWeight.bold,
//                 color      : Color(0xFF2E7D32),
//               ),
//             ),

//             const SizedBox(height: 12),

//             // Changelog
//             if (widget.infoMAJ['changelog'] != null)
//               Container(
//                 padding    : const EdgeInsets.all(12),
//                 decoration : BoxDecoration(
//                   color        : Colors.blue.shade50,
//                   borderRadius :
//                       BorderRadius.circular(12),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.info_outline,
//                       color : Color(0xFF2E7D32),
//                       size  : 18,
//                     ),
//                     const SizedBox(width: 8),
//                     Expanded(
//                       child: Text(
//                         widget.infoMAJ['changelog'],
//                         style: const TextStyle(
//                           fontSize : 13,
//                           color    : Color(0xFF2E7D32),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//             const SizedBox(height: 32),

//             // Barre progression
//             if (_enCours || _termine) ...[
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(8),
//                 child: LinearProgressIndicator(
//                   value      : _progression,
//                   backgroundColor :
//                       Colors.grey.shade200,
//                   valueColor : AlwaysStoppedAnimation(
//                     _termine
//                         ? Colors.green
//                         : const Color(0xFF2E7D32),
//                   ),
//                   minHeight: 12,
//                 ),
//               ),
//               const SizedBox(height: 10),
//               Text(
//                 _statut,
//                 style: TextStyle(
//                   fontSize : 13,
//                   color    : _termine
//                       ? Colors.green
//                       : Colors.grey,
//                 ),
//               ),
//               const SizedBox(height: 24),
//             ],

//             // Erreur
//             if (_erreur != null) ...[
//               Container(
//                 padding    : const EdgeInsets.all(12),
//                 decoration : BoxDecoration(
//                   color        : Colors.red.shade50,
//                   borderRadius :
//                       BorderRadius.circular(12),
//                   border: Border.all(
//                     color: Colors.red.shade200,
//                   ),
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.error_outline,
//                       color: Colors.red,
//                       size : 18,
//                     ),
//                     const SizedBox(width: 8),
//                     Expanded(
//                       child: Text(
//                         _erreur!,
//                         style: const TextStyle(
//                           color    : Colors.red,
//                           fontSize : 13,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 16),
//             ],

//             // Boutons
//             if (!_enCours && !_termine) ...[
//               SizedBox(
//                 width  : double.infinity,
//                 height : 50,
//                 child  : ElevatedButton.icon(
//                   onPressed : _mettreAJour,
//                   icon      : const Icon(
//                       Icons.download),
//                   label     : const Text(
//                     'Mettre à jour maintenant',
//                     style: TextStyle(fontSize: 15),
//                   ),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor :
//                         const Color(0xFF2E7D32),
//                     foregroundColor : Colors.white,
//                     shape           : RoundedRectangleBorder(
//                       borderRadius:
//                           BorderRadius.circular(12),
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 12),
//               SizedBox(
//                 width  : double.infinity,
//                 height : 50,
//                 child  : OutlinedButton(
//                   onPressed : () =>
//                       Navigator.pop(context),
//                   style     : OutlinedButton.styleFrom(
//                     foregroundColor : Colors.grey,
//                     shape           : RoundedRectangleBorder(
//                       borderRadius:
//                           BorderRadius.circular(12),
//                     ),
//                   ),
//                   child: const Text('Plus tard'),
//                 ),
//               ),
//             ],

//             if (_termine)
//               SizedBox(
//                 width  : double.infinity,
//                 height : 50,
//                 child  : ElevatedButton.icon(
//                   onPressed : () =>
//                       Navigator.of(context).pushReplacementNamed('/home'),
//                   icon      : const Icon(Icons.check),
//                   label     : const Text('Terminé'),
//                   style     : ElevatedButton.styleFrom(
//                     backgroundColor : Colors.green,
//                     foregroundColor : Colors.white,
//                     shape           : RoundedRectangleBorder(
//                       borderRadius:
//                           BorderRadius.circular(12),
//                     ),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }


// //
