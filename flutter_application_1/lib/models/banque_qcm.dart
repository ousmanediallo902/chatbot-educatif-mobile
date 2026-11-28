import 'dart:convert';
import 'dart:math';

class QuestionQCM {
  final String       enonce;
  final List<String> choix;
  final int          bonneReponse;

  QuestionQCM({
    required this.enonce,
    required this.choix,
    required this.bonneReponse,
  });

  Map<String, dynamic> toMap() => {
    'enonce'      : enonce,
    'choix'       : choix,
    'bonneReponse': bonneReponse,
  };

  factory QuestionQCM.fromMap(Map<String, dynamic> map) =>
    QuestionQCM(
      enonce      : map['enonce']       ?? '',
      choix       : List<String>.from(map['choix'] ?? []),
      bonneReponse: map['bonneReponse'] ?? 0,
    );

  // Retourne une nouvelle question avec les choix mélangés
  // et bonneReponse mis à jour selon la nouvelle position
  QuestionQCM melanger() {
    final bonneTexte    = choix[bonneReponse];
    final choixMelanges = List<String>.from(choix)
      ..shuffle(Random());
    final nouvelIndex   = choixMelanges.indexOf(bonneTexte);
    return QuestionQCM(
      enonce      : enonce,
      choix       : choixMelanges,
      bonneReponse: nouvelIndex,
    );
  }
}

class BanqueQCM {
  final String            id;
  final String            matiere;
  final String            coursId;
  final List<QuestionQCM> questions;
  final int               total;

  BanqueQCM({
    required this.id,
    required this.matiere,
    required this.coursId,
    required this.questions,
    this.total = 5,
  });

  Map<String, dynamic> toMap() => {
    'id'       : id,
    'matiere'  : matiere,
    'coursId'  : coursId,
    'questions': jsonEncode(
      questions.map((q) => q.toMap()).toList()
    ),
    'total'    : total,
  };

  factory BanqueQCM.fromMap(Map<String, dynamic> map) {
    final questionsJson =
      jsonDecode(map['questions'] as String) as List;
    return BanqueQCM(
      id       : map['id'],
      matiere  : map['matiere'],
      coursId  : map['coursId'],
      questions: questionsJson
        .map((q) => QuestionQCM.fromMap(
          Map<String, dynamic>.from(q)
        ))
        .toList(),
      total    : map['total'] ?? 5,
    );
  }

  factory BanqueQCM.fromFirestore(
    Map<String, dynamic> data, String id
  ) {
    final questionsRaw = data['questions'] as List? ?? [];
    return BanqueQCM(
      id       : id,
      matiere  : data['matiere'] ?? '',
      coursId  : data['coursId'] ?? '',
      questions: questionsRaw
        .map((q) => QuestionQCM.fromMap(
          Map<String, dynamic>.from(q)
        ))
        .toList(),
      total    : data['total'] ?? 5,
    );
  }

  // Sélectionner questions aléatoirement
  List<QuestionQCM> selectionner() {
    final melangees = List<QuestionQCM>.from(questions)
      ..shuffle();
    return melangees.take(total).toList();
  }
}