// lib/services/model_path.dart

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ModelPath {

  static const String _nomParDefaut =
      'SmolLM2-135M-Instruct.Q4_K_M.gguf';

  static const String _cleNomFichier = 'modele_nom_fichier';

  // ===== SAUVEGARDER LE NOM DU FICHIER =====
  static Future<void> sauvegarderNomFichier(
      String nomFichier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleNomFichier, nomFichier);
    print('=== Nom modèle sauvegardé : $nomFichier');
  }

  // ===== LIRE LE NOM DU FICHIER =====
  static Future<String> getNomFichier() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cleNomFichier) ?? _nomParDefaut;
  }

  // ===== CHEMIN COMPLET =====
  static Future<String> getPath() async {
    final dir      = await getApplicationDocumentsDirectory();
    final modelDir = Directory('${dir.path}/models');

    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }

    final nomFichier = await getNomFichier();
    return '${modelDir.path}/$nomFichier';
  }

  // ===== VÉRIFIER EXISTENCE =====
  static Future<bool> exists() async {
    final path = await getPath();
    return File(path).exists();
  }

  // ===== FICHIER =====
  static Future<File> file() async {
    final path = await getPath();
    return File(path);
  }

  // ===== SUPPRIMER ANCIEN MODÈLE SI NOM DIFFÉRENT =====
  static Future<void> supprimerAncienSiDifferent(
      String nouveauNom) async {
    final ancienNom = await getNomFichier();

    if (ancienNom != nouveauNom) {
      final dir         = await getApplicationDocumentsDirectory();
      final ancienFichier =
          File('${dir.path}/models/$ancienNom');

      if (await ancienFichier.exists()) {
        await ancienFichier.delete();
        print('=== Ancien modèle supprimé : $ancienNom');
      }
    }
  }
}














// import 'dart:io';
// import 'package:path_provider/path_provider.dart';

// class ModelPath {
//   static const String fileName =
//       'llama-3.2-1b-instruct-q4_k_m.gguf';

//   /// 📁 Retourne le chemin unique du modèle
//   static Future<String> getPath() async {
//     final dir = await getApplicationDocumentsDirectory();
//     final modelDir = Directory('${dir.path}/models');

//     if (!await modelDir.exists()) {
//       await modelDir.create(recursive: true);
//     }

//     return '${modelDir.path}/$fileName';
//   }

//   /// 🔍 Vérifie si le modèle existe
//   static Future<bool> exists() async {
//     final path = await getPath();
//     return File(path).exists();
//   }

//   /// 📦 Retourne le fichier modèle
//   static Future<File> file() async {
//     final path = await getPath();
//     return File(path);
//   }
// }