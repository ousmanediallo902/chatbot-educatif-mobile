// lib/services/sync_service.dart


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/eleve.dart';
import '../models/cours.dart';
import '../models/banque_qcm.dart';
import '../models/message_chat.dart';
import '../models/resultat_qcm.dart';

class SyncService {

  // Singleton
  static final SyncService instance = SyncService._init();
  SyncService._init();

  final _firestore = FirebaseFirestore.instance;
  final _db        = DatabaseHelper.instance;

  // ===================================================
  // RÉCUPÉRER NOM DE LA CLASSE DEPUIS FIRESTORE
  // ===================================================
  Future<String> getNomClasse(String classeId) async {
    try {
      final doc = await _firestore
        .collection('classes')
        .doc(classeId)
        .get();
      if (!doc.exists) return classeId;
      return doc.data()?['nom'] ?? classeId;
    } catch (e) {
      return classeId;
    }
  }

  // ===================================================
  // VÉRIFIER ÉLÈVE DANS FIRESTORE
  // ===================================================
  Future<Eleve?> verifierEleveFirestore(
    String nom,
    String motDePasse,
  ) async {
    try {
      print('=== SYNC: vérification élève Firestore');

      final snap = await _firestore
        .collection('eleves')
        .where('nom',        isEqualTo: nom)
        .where('motDePasse', isEqualTo: motDePasse)
        .where('actif',      isEqualTo: true)
        .get();

      if (snap.docs.isEmpty) {
        print('=== SYNC: élève non trouvé');
        return null;
      }

      final doc   = snap.docs.first;
      final eleve = Eleve.fromFirestore(
        doc.data(), doc.id
      );

      print('=== SYNC: élève trouvé : ${eleve.nom}');
      return eleve;

    } catch (e) {
      print('=== SYNC: ERREUR vérif élève : $e');
      return null;
    }
  }
  // Ajouter cette méthode
// AVANT la dernière accolade }

// ===================================================
// VÉRIFIER ÉLÈVE PAR MOT DE PASSE UNIQUEMENT
// ===================================================
  Future<Eleve?> verifierEleveParMDP(
      String motDePasse,
      ) async {
    try {
      print('=== SYNC: vérification par MDP : $motDePasse');

      final snap = await _firestore
          .collection('eleves')
          .where('motDePasse', isEqualTo: motDePasse)
          .where('actif',      isEqualTo: true)
          .get();

      if (snap.docs.isEmpty) {
        print('=== SYNC: aucun élève trouvé');
        return null;
      }

      final doc   = snap.docs.first;
      final eleve = Eleve.fromFirestore(
        doc.data(), doc.id,
      );

      print('=== SYNC: élève trouvé : ${eleve.nom}');
      return eleve;

    } catch (e) {
      print('=== SYNC: ERREUR verifierEleveParMDP : $e');
      return null;
    }
  }

  // ===================================================
  // SYNCHRONISATION COMPLÈTE
  // → Télécharge cours et QCM depuis Firestore
  // ===================================================
  Future<void> syncDonnees(String classeId) async {
    print('=== SYNC: début synchronisation '
      'classe $classeId');

    await syncCours(classeId);
    await syncQCM(classeId);

    print('=== SYNC: synchronisation terminée');
  }

  // ===================================================
  // SYNCHRONISER COURS
  // → Compare dateModif pour éviter re-téléchargement
  // ===================================================
  Future<void> syncCours(String classeId) async {
    try {
      print('=== SYNC: synchronisation cours...');

      final snap = await _firestore
        .collection('cours')
        .where('classeId', isEqualTo: classeId)
        .get();

      int nbMisAJour  = 0;
      int nbNouveaux  = 0;

      for (final doc in snap.docs) {
        final data = doc.data();

        // Date Firestore
        final dateFirestore = (data['dateModif']
          as Timestamp).toDate();

        // Vérifier en SQLite
        final coursLocal = await _db.getCoursById(
          doc.id
        );

        if (coursLocal == null) {
          // Nouveau cours → télécharger
          final cours = Cours.fromFirestore(
            data, doc.id
          );
          await _db.insererCours(cours);
          nbNouveaux++;
          print('=== SYNC: nouveau cours : '
            '${cours.titre}');

        } else {
          // Comparer les dates
          final dateLocale = DateTime.parse(
            coursLocal.dateModif
          );

          if (dateFirestore.isAfter(dateLocale)) {
            // Cours mis à jour → re-télécharger
            final cours = Cours.fromFirestore(
              data, doc.id
            );
            await _db.insererCours(cours);
            nbMisAJour++;
            print('=== SYNC: cours mis à jour : '
              '${cours.titre}');
          } else {
            print('=== SYNC: cours déjà à jour : '
              '${coursLocal.titre}');
          }
        }
      }

      print('=== SYNC: cours — '
        '$nbNouveaux nouveaux, '
        '$nbMisAJour mis à jour');

    } catch (e) {
      print('=== SYNC: ERREUR cours : $e');
    }
  }

  // ===================================================
  // SYNCHRONISER QCM
  // → Basé sur les cours synchronisés
  // ===================================================
  Future<void> syncQCM(String classeId) async {
    try {
      print('=== SYNC: synchronisation QCM...');

      // Récupérer les cours de la classe
      final cours = await _db.getCoursDeLaClasse(
        classeId
      );

      int nbMisAJour = 0;
      int nbNouveaux = 0;

      for (final c in cours) {
        // Chercher le QCM lié à ce cours
        final snap = await _firestore
          .collection('qcm')
          .where('coursId', isEqualTo: c.id)
          .get();

        for (final doc in snap.docs) {
          final data = doc.data();

          // Date Firestore
          final dateFirestore = (data['dateModif']
            as Timestamp).toDate();

          // Vérifier en SQLite
          final qcmLocal = await _db
            .getQCMParCours(c.id);

          if (qcmLocal == null) {
            // Nouveau QCM → télécharger
            final banque = BanqueQCM.fromFirestore(
              data, doc.id
            );
            await _db.insererQCM(banque);
            nbNouveaux++;
            print('=== SYNC: nouveau QCM : '
              '${banque.matiere}');

          } else {
            // Comparer les dates
            // QCM n'a pas dateModif en SQLite
            // → toujours re-télécharger si différent
            final banque = BanqueQCM.fromFirestore(
              data, doc.id
            );
            await _db.insererQCM(banque);
            nbMisAJour++;
          }
        }
      }

      print('=== SYNC: QCM — '
        '$nbNouveaux nouveaux, '
        '$nbMisAJour mis à jour');

    } catch (e) {
      print('=== SYNC: ERREUR QCM : $e');
    }
  }

  // ===================================================
  // ENVOYER MESSAGECHAT VERS FIRESTORE
  // → Seulement les messages non synchronisés
  // ===================================================
  Future<void> envoyerMessages() async {
    try {
      print('=== SYNC: envoi messages...');

      final messages = await _db
        .getMessagesChatNonSynced();

      if (messages.isEmpty) {
        print('=== SYNC: aucun message à envoyer');
        return;
      }

      int nbEnvoyes = 0;

      for (final msg in messages) {
        try {
          // Envoyer vers Firestore
          await _firestore
            .collection('messagechat')
            .doc(msg.id)
            .set(msg.toFirestore());

          // Marquer comme synchronisé en local
          await _db.marquerMessageChatSynced(msg.id);
          nbEnvoyes++;

          print('=== SYNC: message envoyé : '
            '${msg.id}');

        } catch (e) {
          print('=== SYNC: ERREUR envoi message '
            '${msg.id} : $e');
        }
      }

      print('=== SYNC: $nbEnvoyes messages envoyés');

    } catch (e) {
      print('=== SYNC: ERREUR envoi messages : $e');
    }
  }

  // ===================================================
  // ENVOYER RÉSULTATS QCM VERS FIRESTORE
  // ===================================================
  Future<void> envoyerResultats() async {
    try {
      print('=== SYNC: envoi résultats QCM...');

      final resultats = await _db
        .getResultatsNonSynced();

      if (resultats.isEmpty) {
        print('=== SYNC: aucun résultat à envoyer');
        return;
      }

      int nbEnvoyes = 0;

      for (final res in resultats) {
        try {
          // Envoyer vers Firestore
          await _firestore
            .collection('resultatqcm')
            .doc(res.id)
            .set(res.toFirestore());

          // Marquer comme synchronisé
          await _db.marquerResultatSynced(res.id);
          nbEnvoyes++;

          print('=== SYNC: résultat envoyé : '
            '${res.id}');

        } catch (e) {
          print('=== SYNC: ERREUR envoi résultat '
            '${res.id} : $e');
        }
      }

      print('=== SYNC: $nbEnvoyes résultats envoyés');

    } catch (e) {
      print('=== SYNC: ERREUR envoi résultats : $e');
    }
  }

  // ===================================================
  // SYNCHRONISATION COMPLÈTE UPLOAD
  // → Appelée quand connexion disponible
  // ===================================================
  Future<void> envoyerTout() async {
    print('=== SYNC: envoi de tout...');
    await envoyerMessages();
    await envoyerResultats();
    print('=== SYNC: envoi terminé');
  }



  // ===================================================
  // VÉRIFIER CONNEXION ET SYNCHRONISER
  // → À appeler au démarrage de HomeScreen
  // ===================================================
  Future<void> syncSiConnecte(String classeId) async {
    try {
      // Test connexion Firestore
      await _firestore
          .collection('eleves')
          .limit(1)
          .get(GetOptions(source: Source.server));

      print('=== SYNC: connexion disponible');

      // Migration v2 : re-envoyer tous les résultats avec le champ pourcentage
      final prefs = await SharedPreferences.getInstance();
      final migrationFaite = prefs.getBool('migration_pourcentage_v2') ?? false;
      if (!migrationFaite) {
        print('=== SYNC: migration v2 — reset synced résultats');
        await _db.resetSyncResultats();
        await prefs.setBool('migration_pourcentage_v2', true);
      }

      // Télécharger nouveaux cours/QCM
      await syncDonnees(classeId);

      // Envoyer messages et résultats locaux
      await envoyerTout();

    } catch (e) {
      print('=== SYNC: hors ligne '
        '— données locales utilisées');
    }
  }


}