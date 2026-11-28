//Installation APK (Android Intent INSTALL)


import 'dart:io';
import 'package:open_file/open_file.dart';

class ApkInstallService {

  static Future<void> installApk(String path) async {
    if (Platform.isAndroid) {
      await OpenFile.open(path);
    }
  }
}