import 'package:flutter_application_1/models/banque_qcm.dart';
import 'package:flutter_application_1/models/cours.dart';
import 'package:flutter_application_1/models/eleve.dart';
import 'package:flutter_application_1/models/message_chat.dart';
import 'package:flutter_application_1/models/resultat_qcm.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('edu_ia.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path   = join(dbPath, filePath);

    return await openDatabase(
      path,
      version  : 2,
      onCreate : _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {

    // ===== ELEVE =====
    await db.execute('''
      CREATE TABLE eleve (
        id          TEXT PRIMARY KEY,
        nom         TEXT NOT NULL,
        motDePasse  TEXT NOT NULL,
        classeId    TEXT NOT NULL,
        actif       INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // ===== COURS =====
    await db.execute('''
      CREATE TABLE cours (
        id        TEXT PRIMARY KEY,
        titre     TEXT NOT NULL,
        matiere   TEXT NOT NULL,
        contenu   TEXT NOT NULL,
        classeId  TEXT NOT NULL,
        dateModif TEXT NOT NULL
      )
    ''');

    // ===== QCM =====
    await db.execute('''
      CREATE TABLE qcm (
        id        TEXT PRIMARY KEY,
        matiere   TEXT NOT NULL,
        coursId   TEXT NOT NULL,
        questions TEXT NOT NULL,
        total     INTEGER NOT NULL DEFAULT 5
      )
    ''');

    // ===== MESSAGECHAT =====
    await db.execute('''
      CREATE TABLE messagechat (
        id            TEXT PRIMARY KEY,
        question      TEXT NOT NULL,
        reponse       TEXT NOT NULL,
        latence       REAL NOT NULL DEFAULT 0,
        cpu           REAL NOT NULL DEFAULT 0,
        ram           REAL NOT NULL DEFAULT 0,
        eleveId       TEXT NOT NULL,
        date          TEXT NOT NULL,
        synced        INTEGER NOT NULL DEFAULT 0,
        versionModele TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (eleveId) REFERENCES eleve(id)
      )
    ''');

    // ===== RESULTATQCM =====
    await db.execute('''
      CREATE TABLE resultatqcm (
        id      TEXT PRIMARY KEY,
        matiere TEXT NOT NULL,
        score   INTEGER NOT NULL,
        duree   INTEGER NOT NULL,
        eleveId TEXT NOT NULL,
        qcmId   TEXT NOT NULL,
        date    TEXT NOT NULL,
        synced  INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (eleveId) REFERENCES eleve(id)
      )
    ''');
  }

  Future _upgradeDB(Database db, int oldV, int newV) async {
    if (oldV < 2) {
      // Supprimer colonne matiere : recréer la table
      await db.execute('DROP TABLE IF EXISTS messagechat');
      await db.execute('''
        CREATE TABLE messagechat (
          id            TEXT PRIMARY KEY,
          question      TEXT NOT NULL,
          reponse       TEXT NOT NULL,
          latence       REAL NOT NULL DEFAULT 0,
          cpu           REAL NOT NULL DEFAULT 0,
          ram           REAL NOT NULL DEFAULT 0,
          eleveId       TEXT NOT NULL,
          date          TEXT NOT NULL,
          synced        INTEGER NOT NULL DEFAULT 0,
          versionModele TEXT NOT NULL DEFAULT '',
          FOREIGN KEY (eleveId) REFERENCES eleve(id)
        )
      ''');
    }
  }

  // ================================================
  // ELEVE
  // ================================================

  Future<int> insererEleve(Eleve eleve) async {
    final db = await database;
    return await db.insert(
      'eleve',
      eleve.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Eleve?> getEleveParCredentiels(
    String nom, String motDePasse
  ) async {
    final db   = await database;
    final maps = await db.query(
      'eleve',
      where    : 'nom = ? AND motDePasse = ? AND actif = 1',
      whereArgs: [nom, motDePasse],
    );
    if (maps.isEmpty) return null;
    return Eleve.fromMap(maps.first);
  }

  // Ajouter cette méthode
  Future<Eleve?> getEleveParMotDePasse(
      String motDePasse,
      ) async {
    final db   = await database;
    final maps = await db.query(
      'eleve',
      where    : 'motDePasse = ? AND actif = 1',
      whereArgs: [motDePasse],
    );
    if (maps.isEmpty) return null;
    return Eleve.fromMap(maps.first);
  }

  Future<Eleve?> getEleveById(String id) async {
    final db   = await database;
    final maps = await db.query(
      'eleve',
      where    : 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Eleve.fromMap(maps.first);
  }

  Future<int> supprimerEleve(String id) async {
    final db = await database;
    return await db.delete(
      'eleve',
      where    : 'id = ?',
      whereArgs: [id],
    );
  }

  // ================================================
  // COURS
  // ================================================

  Future<int> insererCours(Cours cours) async {
    final db = await database;
    return await db.insert(
      'cours',
      cours.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Cours>> getCoursDeLaClasse(
    String classeId
  ) async {
    final db   = await database;
    final maps = await db.query(
      'cours',
      where    : 'classeId = ?',
      whereArgs: [classeId],
    );
    return maps.map((m) => Cours.fromMap(m)).toList();
  }

  Future<Cours?> getCoursById(String id) async {
    final db   = await database;
    final maps = await db.query(
      'cours',
      where    : 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Cours.fromMap(maps.first);
  }

  Future<Cours?> getCoursParMatiere(
    String classeId, String matiere
  ) async {
    final db   = await database;
    final maps = await db.query(
      'cours',
      where    : 'classeId = ? AND matiere = ?',
      whereArgs: [classeId, matiere],
    );
    if (maps.isEmpty) return null;
    return Cours.fromMap(maps.first);
  }

  Future<int> supprimerCours(String id) async {
    final db = await database;
    return await db.delete(
      'cours',
      where    : 'id = ?',
      whereArgs: [id],
    );
  }

  // ================================================
  // QCM
  // ================================================

  Future<int> insererQCM(BanqueQCM qcm) async {
    final db = await database;
    return await db.insert(
      'qcm',
      qcm.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<BanqueQCM?> getQCMParCours(String coursId) async {
    final db   = await database;
    final maps = await db.query(
      'qcm',
      where    : 'coursId = ?',
      whereArgs: [coursId],
    );
    if (maps.isEmpty) return null;
    return BanqueQCM.fromMap(maps.first);
  }

  Future<List<BanqueQCM>> getQCMDeLaClasse(
    String classeId
  ) async {
    final db   = await database;
    final maps = await db.rawQuery('''
      SELECT q.* FROM qcm q
      INNER JOIN cours c ON q.coursId = c.id
      WHERE c.classeId = ?
    ''', [classeId]);
    return maps.map((m) => BanqueQCM.fromMap(m)).toList();
  }

  Future<int> supprimerQCM(String id) async {
    final db = await database;
    return await db.delete(
      'qcm',
      where    : 'id = ?',
      whereArgs: [id],
    );
  }

  // ================================================
  // MESSAGECHAT
  // ================================================

  Future<int> insererMessageChat(MessageChat msg) async {
    final db = await database;
    return await db.insert('messagechat', msg.toMap());
  }

  Future<List<MessageChat>> getMessagesChatParEleve(
    String eleveId
  ) async {
    final db   = await database;
    final maps = await db.query(
      'messagechat',
      where    : 'eleveId = ?',
      whereArgs: [eleveId],
      orderBy  : 'date DESC',
    );
    return maps.map((m) => MessageChat.fromMap(m)).toList();
  }

  Future<List<MessageChat>> getMessagesChatNonSynced() async {
    final db   = await database;
    final maps = await db.query(
      'messagechat',
      where: 'synced = 0',
    );
    return maps.map((m) => MessageChat.fromMap(m)).toList();
  }

  Future<int> supprimerHistoriqueChat(String eleveId) async {
    final db = await database;
    return await db.delete(
      'messagechat',
      where    : 'eleveId = ?',
      whereArgs: [eleveId],
    );
  }

  Future<int> marquerMessageChatSynced(String id) async {
    final db = await database;
    return await db.update(
      'messagechat',
      {'synced': 1},
      where    : 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getNbMessagesParEleve(String eleveId) async {
    final db     = await database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as total
      FROM messagechat
      WHERE eleveId = ?
    ''', [eleveId]);
    return result.first['total'] as int? ?? 0;
  }

  // ================================================
  // RESULTATQCM
  // ================================================

  Future<int> insererResultatQCM(ResultatQCM res) async {
    final db = await database;
    return await db.insert('resultatqcm', res.toMap());
  }

  Future<List<ResultatQCM>> getResultatsParEleve(
    String eleveId
  ) async {
    final db   = await database;
    final maps = await db.query(
      'resultatqcm',
      where    : 'eleveId = ?',
      whereArgs: [eleveId],
      orderBy  : 'date DESC',
    );
    return maps.map((m) => ResultatQCM.fromMap(m)).toList();
  }

  Future<List<ResultatQCM>> getResultatsNonSynced() async {
    final db   = await database;
    final maps = await db.query(
      'resultatqcm',
      where: 'synced = 0',
    );
    return maps.map((m) => ResultatQCM.fromMap(m)).toList();
  }

  Future<int> marquerResultatSynced(String id) async {
    final db = await database;
    return await db.update(
      'resultatqcm',
      {'synced': 1},
      where    : 'id = ?',
      whereArgs: [id],
    );
  }

  Future<double> getScoreMoyenParMatiere(
    String eleveId, String matiere
  ) async {
    final db     = await database;
    final result = await db.rawQuery('''
      SELECT AVG(score) as moyenne
      FROM resultatqcm
      WHERE eleveId = ? AND matiere = ?
    ''', [eleveId, matiere]);
    final avg = result.first['moyenne'] as double? ?? 0.0;
    return avg * 20; // score/5 × 20 = %
  }

  Future<int> getNbSessionsParMatiere(
    String eleveId, String matiere
  ) async {
    final db     = await database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as total
      FROM resultatqcm
      WHERE eleveId = ? AND matiere = ?
    ''', [eleveId, matiere]);
    return result.first['total'] as int? ?? 0;
  }

  Future<double> getScoreMoyenGlobal(String eleveId) async {
    final db     = await database;
    final result = await db.rawQuery('''
      SELECT AVG(score) as moyenne
      FROM resultatqcm
      WHERE eleveId = ?
    ''', [eleveId]);
    final avg = result.first['moyenne'] as double? ?? 0.0;
    return avg * 20;
  }

  // Remet synced=0 sur tous les résultats pour forcer un re-envoi
  Future<void> resetSyncResultats() async {
    final db = await database;
    await db.update(
      'resultatqcm',
      {'synced': 0},
    );
    print('=== DB: tous les résultats réinitialisés synced=0');
  }

  // ================================================
  // FERMER
  // ================================================

  Future close() async {
    final db = await database;
    db.close();
  }
}