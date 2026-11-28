class Eleve {
  final String id;
  final String nom;
  final String motDePasse;
  final String classeId;
  final bool   actif;

  Eleve({
    required this.id,
    required this.nom,
    required this.motDePasse,
    required this.classeId,
    this.actif = true,
  });

  Map<String, dynamic> toMap() => {
    'id'        : id,
    'nom'       : nom,
    'motDePasse': motDePasse,
    'classeId'  : classeId,
    'actif'     : actif ? 1 : 0,
  };

  factory Eleve.fromMap(Map<String, dynamic> map) => Eleve(
    id        : map['id'],
    nom       : map['nom'],
    motDePasse: map['motDePasse'],
    classeId  : map['classeId'],
    actif     : map['actif'] == 1,
  );

  factory Eleve.fromFirestore(
    Map<String, dynamic> data, String id
  ) => Eleve(
    id        : id,
    nom       : data['nom']        ?? '',
    motDePasse: data['motDePasse'] ?? '',
    classeId  : data['classeId']   ?? '',
    actif     : data['actif']      ?? true,
  );
}