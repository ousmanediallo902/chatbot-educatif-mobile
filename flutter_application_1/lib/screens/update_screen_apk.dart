// lib/screens/update_screen_apk.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../services/apk_install_service.dart';

class UpdateScreenApk extends StatefulWidget {
  final Map<String, dynamic> infoMAJ;

  const UpdateScreenApk({
    super.key,
    required this.infoMAJ,
  });

  @override
  State<UpdateScreenApk> createState() => _UpdateScreenApkState();
}

class _UpdateScreenApkState extends State<UpdateScreenApk> {

  double  _progression = 0.0;
  bool    _enCours     = false;
  bool    _termine     = false;
  String? _erreur;
  String? _filePath;

  Future<void> _telecharger() async {
    setState(() {
      _enCours = true;
      _erreur  = null;
    });

    String? tempPath;

    try {
      final url = widget.infoMAJ['url_download'] as String?;

      if (url == null || url.isEmpty) {
        throw Exception('Lien de téléchargement invalide');
      }

      final dir      = await getExternalStorageDirectory();
      final apkPath  = '${dir!.path}/update.apk';
      tempPath       = '${dir.path}/update.apk.tmp';

      // ===== VÉRIFIER REPRISE =====
      final tempFile = File(tempPath);
      int   dejaRecu = 0;

      if (await tempFile.exists()) {
        dejaRecu = await tempFile.length();
        print('=== APK reprise depuis : $dejaRecu octets');
      }

      // ===== REQUÊTE AVEC RANGE =====
      final client  = http.Client();
      final request = http.Request('GET', Uri.parse(url));

      if (dejaRecu > 0) {
        request.headers['Range'] = 'bytes=$dejaRecu-';
      }

      final response = await client.send(request);

      final statusOk = response.statusCode == 200 ||
                       response.statusCode == 206;

      if (!statusOk) {
        client.close();
        throw Exception('HTTP ${response.statusCode}');
      }

      if (response.statusCode == 200 && dejaRecu > 0) {
        dejaRecu = 0;
      }

      final total = (response.contentLength ?? 0) + dejaRecu;
      int   recu  = dejaRecu;

      final sink = dejaRecu > 0
          ? tempFile.openWrite(mode: FileMode.append)
          : tempFile.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        recu += chunk.length;
        if (total > 0) {
          setState(() {
            _progression = recu / total;
          });
        }
      }

      await sink.close();
      client.close();

      // Renommer tmp → apk final
      await File(tempPath).rename(apkPath);
      _filePath = apkPath;

      setState(() {
        _termine     = true;
        _enCours     = false;
        _progression = 1.0;
      });

      // Lancer l'installation
      await ApkInstallService.installApk(apkPath);

    } catch (e) {
      // Garder .tmp pour reprise
      print('=== Erreur APK : $e');
      setState(() {
        _erreur  =
            'Connexion interrompue — cliquez Réessayer pour reprendre';
        _enCours = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final version  = widget.infoMAJ['version']  ?? 'inconnue';
    final changelog = widget.infoMAJ['changelog'] ?? '';

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFBF360C),
                Color(0xFFE65100),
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
              'Mise à jour application',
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
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(
              'Version $version',
              style: const TextStyle(
                fontSize   : 22,
                fontWeight : FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            if (changelog.isNotEmpty)
              Text(
                changelog,
                style: const TextStyle(
                  fontSize : 14,
                  color    : Colors.grey,
                ),
              ),

            const SizedBox(height: 24),

            if (_erreur != null) ...[
              Container(
                width      : double.infinity,
                padding    : const EdgeInsets.all(12),
                decoration : BoxDecoration(
                  color        : Colors.red.shade50,
                  borderRadius : BorderRadius.circular(10),
                  border       : Border.all(color: Colors.red),
                ),
                child: Text(
                  _erreur!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (_enCours) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value       : _progression,
                  minHeight   : 12,
                  valueColor  : const AlwaysStoppedAnimation(
                    Color(0xFF2E7D32),
                  ),
                  backgroundColor: Colors.grey.shade200,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${(_progression * 100).toStringAsFixed(0)} %',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Téléchargement en cours...',
                style: TextStyle(color: Colors.grey),
              ),
            ],

            if (_termine) ...[
              const Icon(
                Icons.check_circle,
                color : Colors.green,
                size  : 48,
              ),
              const SizedBox(height: 8),
              const Text(
                'Téléchargement terminé — installation en cours',
                style: TextStyle(color: Colors.green),
              ),
            ],

            if (!_enCours && !_termine)
              SizedBox(
                width  : double.infinity,
                child  : ElevatedButton.icon(
                  icon     : const Icon(Icons.download),
                  label    : Text(
                    _erreur != null
                        ? 'Reprendre le téléchargement'
                        : 'Télécharger et installer',
                  ),
                  onPressed : _telecharger,
                  style     : ElevatedButton.styleFrom(
                    backgroundColor : const Color(0xFF2E7D32),
                    foregroundColor : Colors.white,
                    padding         : const EdgeInsets.symmetric(
                        vertical: 14),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
















// import 'package:flutter/material.dart';
// import '../services/apk_download_service.dart';
// import '../services/apk_install_service.dart';

// class UpdateScreenApk extends StatefulWidget {
//   final Map<String, dynamic> infoMAJ;

//   const UpdateScreenApk({
//     super.key,
//     required this.infoMAJ,
//   });

//   @override
//   State<UpdateScreenApk> createState() => _UpdateScreenApkState();
// }

// class _UpdateScreenApkState extends State<UpdateScreenApk> {

//   double progress = 0.0;
//   bool downloading = false;
//   String? filePath;
//   String? error;

//   Future<void> startDownload() async {
//     setState(() {
//       downloading = true;
//       progress = 0;
//       error = null;
//     });

//     try {
//       final url = widget.infoMAJ['url_download'];

//       if (url == null || url.toString().isEmpty) {
//         setState(() {
//           downloading = false;
//           error = "Lien de téléchargement invalide";
//         });
//         return;
//       }

//       filePath = await ApkDownloadService.downloadApk(
//         url: url,
//         onProgress: (p) {
//           setState(() => progress = p);
//         },
//       );

//       setState(() => downloading = false);

//       if (filePath != null) {
//         await ApkInstallService.installApk(filePath!);
//       } else {
//         setState(() {
//           error = "Échec du téléchargement";
//         });
//       }

//     } catch (e) {
//       setState(() {
//         downloading = false;
//         error = "Erreur : $e";
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final version = widget.infoMAJ['version'] ?? 'inconnue';
//     final changelog = widget.infoMAJ['changelog'] ?? 'Aucune information';

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Mise à jour disponible"),
//         backgroundColor: const Color(0xFF2E7D32),
//       ),

//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [

//             // ===== VERSION =====
//             Text(
//               "Version $version",
//               style: const TextStyle(
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),

//             const SizedBox(height: 10),

//             // ===== CHANGELOG =====
//             Text(
//               changelog,
//               style: const TextStyle(
//                 fontSize: 14,
//                 color: Colors.grey,
//               ),
//             ),

//             const SizedBox(height: 20),

//             // ===== ERREUR =====
//             if (error != null)
//               Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.all(12),
//                 margin: const EdgeInsets.only(bottom: 16),
//                 decoration: BoxDecoration(
//                   color: Colors.red.shade50,
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(color: Colors.red),
//                 ),
//                 child: Text(
//                   error!,
//                   style: const TextStyle(color: Colors.red),
//                 ),
//               ),

//             const SizedBox(height: 10),

//             // ===== PROGRESSION =====
//             if (downloading)
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [

//                   LinearProgressIndicator(value: progress),

//                   const SizedBox(height: 10),

//                   Text(
//                     "${(progress * 100).toStringAsFixed(0)} %",
//                     style: const TextStyle(
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),

//                   const SizedBox(height: 10),

//                   const Text(
//                     "Téléchargement en cours...",
//                     style: TextStyle(color: Colors.grey),
//                   ),
//                 ],
//               )
//             else
//               SizedBox(
//                 width: double.infinity,
//                 child: ElevatedButton.icon(
//                   icon: const Icon(Icons.download),
//                   label: const Text("Télécharger et installer"),
//                   onPressed: downloading ? null : startDownload,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF2E7D32),
//                     foregroundColor: Colors.white,
//                     padding: const EdgeInsets.symmetric(vertical: 14),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }