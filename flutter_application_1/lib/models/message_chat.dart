import 'dart:io';
import 'package:uuid/uuid.dart';

class MessageChat {
  final String id;
  final String question;
  final String reponse;
  final double latence;
  final double cpu;
  final double ram;
  final String eleveId;
  final String date;
  final int    synced;
  final String versionModele;

  MessageChat({
    String? id,
    required this.question,
    required this.reponse,
    required this.latence,
    required this.cpu,
    required this.ram,
    required this.eleveId,
    String? date,
    this.synced = 0,
    this.versionModele = '',
  }) :
    id   = id   ?? const Uuid().v4(),
    date = date ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toMap() => {
    'id'      : id,
    'question': question,
    'reponse' : reponse,
    'latence' : latence,
    'cpu'     : cpu,
    'ram'     : ram,
    'eleveId' : eleveId,
    'date'    : date,
    'synced'  : synced,
    'versionModele': versionModele,
  };

  factory MessageChat.fromMap(Map<String, dynamic> map) =>
    MessageChat(
      id      : map['id'],
      question: map['question'],
      reponse : map['reponse'],
      latence : (map['latence'] as num?)?.toDouble() ?? 0.0,
      cpu     : (map['cpu']     as num?)?.toDouble() ?? 0.0,
      ram     : (map['ram']     as num?)?.toDouble() ?? 0.0,
      eleveId : map['eleveId'],
      date    : map['date'],
      synced  : map['synced'] ?? 0,
      versionModele : map['versionModele'] ?? '',
    );

  // Pour envoi vers Firestore
  Map<String, dynamic> toFirestore() => {
    'id'      : id,
    'question': question,
    'reponse' : reponse,
    'latence' : latence,
    'cpu'     : cpu,
    'ram'     : ram,
    'eleveId' : eleveId,
    'date'    : date,
    'versionModele': versionModele,
  };

  // ── RAM courante en Mo (RSS) ──────────────────────────────────────────────
  static int ramActuelleMo() {
    try {
      return (ProcessInfo.currentRss / 1024 / 1024).round();
    } catch (_) {
      return 0;
    }
  }

  // ── CPU jiffies depuis /proc/self/stat (Linux/Android) ───────────────────
  static int cpuJiffies() {
    try {
      final stat   = File('/proc/self/stat').readAsStringSync();
      final closeP = stat.lastIndexOf(')');
      if (closeP < 0) return 0;
      final parts  = stat.substring(closeP + 2).trim().split(' ');
      if (parts.length < 13) return 0;
      return (int.tryParse(parts[11]) ?? 0) +
             (int.tryParse(parts[12]) ?? 0);
    } catch (_) {
      return 0;
    }
  }

  // ── CPU% entre deux relevés (jiffies à 100 Hz → 1 jiffy = 10 ms) ─────────
  static double calculerCpu(
    int jiffiesAvant, int jiffiesApres, int dureeMs
  ) {
    if (dureeMs <= 0) return 0.0;
    final cpuMs = (jiffiesApres - jiffiesAvant) * 10;
    return (cpuMs * 100.0 / dureeMs).clamp(0.0, 100.0);
  }
}