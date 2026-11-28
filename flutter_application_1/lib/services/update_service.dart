// lib/services/update_service.dart
// lib/services/update_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'model_path.dart';

class UpdateService {

  static const _urlVersion =
      'https://huggingface.co/ouzoouz/'
      'edu-mobile-llm/resolve/main/version.json';

  static const _cleVersion = 'modele_version';

  // ===== VÉRIFIER MISE À JOUR =====
  static Future<Map<String, dynamic>?> verifierMAJ() async {
  try {
    final response = await http
        .get(Uri.parse(_urlVersion))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body);

    final versionServeur = data['version'] as String;
    final nomServeur     = data['nom_fichier'] as String;

    final versionLocale = await getVersionLocale();
    final nomLocal      = await ModelPath.getNomFichier();

    print('=== Version serveur : $versionServeur');
    print('=== Version locale  : $versionLocale');
    print('=== Nom serveur     : $nomServeur');
    print('=== Nom local       : $nomLocal');

    // Version plus récente
    if (_estPlusRecente(versionServeur, versionLocale)) {
      return data;
    }

    // Même version mais modèle différent
    if (nomServeur != nomLocal) {
      print('=== Nouveau modèle détecté');
      return data;
    }

    return null;

  } catch (e) {
    print('=== Erreur : $e');
    return null;
  }
}

  // ===== FINALISER LA MISE À JOUR =====
  // Appelé après téléchargement réussi
  static Future<void> finaliserMAJ(
      Map<String, dynamic> infoMAJ) async {

    final nouveauNom = infoMAJ['nom_fichier'] as String;
    final version    = infoMAJ['version']     as String;

    // Supprimer l'ancien modèle si nom différent
    await ModelPath.supprimerAncienSiDifferent(nouveauNom);

    // Sauvegarder le nouveau nom de fichier
    await ModelPath.sauvegarderNomFichier(nouveauNom);

    // Sauvegarder la nouvelle version
    await sauvegarderVersion(version);

    print('=== MAJ finalisée : $nouveauNom v$version');
  }

  // ===== COMPARER VERSIONS =====
  static bool _estPlusRecente(
    String serveur,
    String locale,
  ) {
    try {
      final s = serveur.split('.').map(int.parse).toList();
      final l = locale.split('.').map(int.parse).toList();
      for (int i = 0; i < s.length; i++) {
        if (i >= l.length) return true;
        if (s[i] > l[i]) return true;
        if (s[i] < l[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ===== SAUVEGARDER VERSION =====
  static Future<void> sauvegarderVersion(
      String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleVersion, version);
    print('=== Version sauvegardée : $version');
  }

  // ===== LIRE VERSION LOCALE =====
  static Future<String> getVersionLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cleVersion) ?? '1.0';
  }
}













// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';

// class UpdateService {

//   // URL du fichier version.json sur HuggingFace
//   static const _urlVersion =
//       'https://huggingface.co/ouzoouz/'
//       'edu-mobile-llm/resolve/main/version.json';

//   // Clé pour stocker la version locale
//   static const _cleVersion = 'modele_version';

//   // ===== VÉRIFIER SI MISE À JOUR DISPONIBLE =====
//   static Future<Map<String, dynamic>?> verifierMAJ() async {
//     try {
//       final response = await http
//           .get(Uri.parse(_urlVersion))
//           .timeout(const Duration(seconds: 10));

//       if (response.statusCode != 200) return null;

//       final data          = jsonDecode(response.body);
//       final versionServeur = data['version'] as String;
//       final versionLocale  = await getVersionLocale();

//       print('=== Version serveur : $versionServeur');
//       print('=== Version locale  : $versionLocale');

//       // Comparer les versions
//       if (_estPlusRecente(versionServeur, versionLocale)) {
//         return data; // retourner les infos MAJ
//       }

//       return null; // pas de MAJ

//     } catch (e) {
//       print('=== Pas de connexion ou erreur : $e');
//       return null;
//     }
//   }

//   // ===== COMPARER LES VERSIONS =====
//   static bool _estPlusRecente(
//     String serveur,
//     String locale,
//   ) {
//     try {
//       final s = serveur.split('.').map(int.parse).toList();
//       final l = locale.split('.').map(int.parse).toList();

//       for (int i = 0; i < s.length; i++) {
//         if (s[i] > l[i]) return true;
//         if (s[i] < l[i]) return false;
//       }
//       return false;
//     } catch (_) {
//       return false;
//     }
//   }

//   // ===== SAUVEGARDER VERSION LOCALE =====
//   static Future<void> sauvegarderVersion(
//       String version) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString(_cleVersion, version);
//     print('=== Version sauvegardée : $version');
//   }

//   // ===== LIRE VERSION LOCALE =====
//   static Future<String> getVersionLocale() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_cleVersion) ?? '1.0';
//   }
// }