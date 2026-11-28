import 'package:uuid/uuid.dart';

class ResultatQCM {
  final String id;
  final String matiere;
  final int    score;
  final int    duree;
  final String eleveId;
  final String qcmId;
  final String date;
  final int    synced;

  ResultatQCM({
    String? id,
    required this.matiere,
    required this.score,
    required this.duree,
    required this.eleveId,
    required this.qcmId,
    String? date,
    this.synced = 0,
  }) :
    id   = id   ?? const Uuid().v4(),
    date = date ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toMap() => {
    'id'     : id,
    'matiere': matiere,
    'score'  : score,
    'duree'  : duree,
    'eleveId': eleveId,
    'qcmId'  : qcmId,
    'date'   : date,
    'synced' : synced,
  };

  factory ResultatQCM.fromMap(Map<String, dynamic> map) =>
    ResultatQCM(
      id     : map['id'],
      matiere: map['matiere'],
      score  : map['score'],
      duree  : map['duree'],
      eleveId: map['eleveId'],
      qcmId  : map['qcmId'],
      date   : map['date'],
      synced : map['synced'] ?? 0,
    );

  // Pour envoi vers Firestore
  Map<String, dynamic> toFirestore() => {
    'id'     : id,
    'matiere': matiere,
    'score'  : score,
    'duree'  : duree,
    'eleveId': eleveId,
    'qcmId'  : qcmId,
    'date'   : date,
  };

  double calculerMoyenne() => score / 5 * 100;

  void sauvegarder() {}
}