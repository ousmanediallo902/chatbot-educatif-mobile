//Service de téléchargement APK avec progression

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

class ApkDownloadService {

  static Future<String?> downloadApk({
    required String url,
    required Function(double progress) onProgress,
  }) async {

    try {
      final dir = await getExternalStorageDirectory();
      final filePath = '${dir!.path}/update.apk';

      final dio = Dio();

      await dio.download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            double p = received / total;
            onProgress(p);
          }
        },
      );

      return filePath;

    } catch (e) {
      print("Erreur téléchargement APK: $e");
      return null;
    }
  }
}