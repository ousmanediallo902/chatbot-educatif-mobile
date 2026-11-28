class Cours {
  final String id;
  final String titre;
  final String matiere;
  final String contenu;
  final String classeId;
  final String dateModif;  // ← AJOUTER

  Cours({
    required this.id,
    required this.titre,
    required this.matiere,
    required this.contenu,
    required this.classeId,
    required this.dateModif,  // ← AJOUTER
  });

  Map<String, dynamic> toMap() => {
    'id'      : id,
    'titre'   : titre,
    'matiere' : matiere,
    'contenu' : contenu,
    'classeId': classeId,
    'dateModif': dateModif,  // ← AJOUTER
  };

  factory Cours.fromMap(Map<String, dynamic> map) => Cours(
    id       : map['id'],
    titre    : map['titre'],
    matiere  : map['matiere'],
    contenu  : map['contenu'],
    classeId : map['classeId'],
    dateModif: map['dateModif'] ?? '',  // ← AJOUTER
  );

  factory Cours.fromFirestore(
      Map<String, dynamic> data, String id
      ) => Cours(
    id       : id,
    titre    : data['titre']    ?? '',
    matiere  : data['matiere']  ?? '',
    contenu  : data['contenu']  ?? '',
    classeId : data['classeId'] ?? '',
    dateModif: data['dateModif'] != null
        ? (data['dateModif'] as dynamic)
        .toDate()
        .toIso8601String()
        : DateTime.now().toIso8601String(),  // ← AJOUTER
  );
}