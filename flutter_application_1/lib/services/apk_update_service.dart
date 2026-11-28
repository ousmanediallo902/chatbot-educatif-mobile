import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class ApkUpdateService {

  static const _urlVersionAPK =
      'https://huggingface.co/ouzoouz/'
      'edu-mobile-llm/resolve/main/'
      'version_apk.json';

  static Future<Map<String, dynamic>?> verifierMAJ() async {

    try {

      final response = await http.get(
        Uri.parse(_urlVersionAPK),
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      final packageInfo =
      await PackageInfo.fromPlatform();

      final versionLocale =
          packageInfo.version;

      final versionServeur =
      data['version'] as String;

      if (_estPlusRecente(versionServeur, versionLocale)) {
        return data;
      }

      return null;

    } catch (e) {
      print("Erreur vérification APK : $e");
      return null;
    }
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
}