// lib/screens/qcm_screen.dart

import 'package:flutter/material.dart';
import '../models/eleve.dart';
import '../models/banque_qcm.dart';
import '../models/resultat_qcm.dart';
import '../database/database_helper.dart';

class QcmScreen extends StatefulWidget {
  final Eleve eleve;
  const QcmScreen({super.key, required this.eleve});

  @override
  State<QcmScreen> createState() => _QcmScreenState();
}

class _QcmScreenState extends State<QcmScreen> {

  final db = DatabaseHelper.instance;

  // État QCM
  List<BanqueQCM>     _banques        = [];
  List<QuestionQCM>   _questions      = [];
  BanqueQCM?          _banqueActive   = null;
  int                 _indexActuel    = 0;
  int?                _reponseChoisie = null;
  bool                _repondu        = false;
  int                 _score          = 0;
  final List<Map<String, dynamic>> _resultats = [];
  DateTime?           _dateDebut      = null;

  // États écrans
  bool _chargement  = true;
  bool _qcmCommence = false;
  bool _qcmTermine  = false;

  @override
  void initState() {
    super.initState();
    _chargerBanques();
  }

  // Charger banques QCM depuis SQLite
  Future<void> _chargerBanques() async {
    try {
      final banques = await db.getQCMDeLaClasse(
        widget.eleve.classeId,
      );
      setState(() {
        _banques    = banques;
        _chargement = false;
      });
    } catch (e) {
      print('Erreur chargement QCM : $e');
      setState(() => _chargement = false);
    }
  }

  // Démarrer un QCM
  void _demarrerQCM(BanqueQCM banque) {
    final questions = banque.selectionner()
        .map((q) => q.melanger())
        .toList();
    setState(() {
      _banqueActive   = banque;
      _questions      = questions;
      _indexActuel    = 0;
      _score          = 0;
      _repondu        = false;
      _reponseChoisie = null;
      _resultats.clear();
      _dateDebut      = DateTime.now();
      _qcmCommence    = true;
      _qcmTermine     = false;
    });
  }

  // Choisir une réponse
  void _choisirReponse(int index) {
    if (_repondu) return;

    final question    = _questions[_indexActuel];
    final estCorrecte = index == question.bonneReponse;

    if (estCorrecte) _score++;

    setState(() {
      _reponseChoisie = index;
      _repondu        = true;
    });

    _resultats.add({
      'enonce'      : question.enonce,
      'reponse'     : question.choix[index],
      'bonneReponse': question.choix[question.bonneReponse],
      'correct'     : estCorrecte,
    });
  }

  // Question suivante
  Future<void> _questionSuivante() async {
    if (_indexActuel < _questions.length - 1) {
      setState(() {
        _indexActuel++;
        _repondu        = false;
        _reponseChoisie = null;
      });
    } else {
      await _terminerQCM();
    }
  }

  // Terminer QCM
  Future<void> _terminerQCM() async {
    final duree = DateTime.now()
      .difference(_dateDebut!)
      .inSeconds;

    final resultat = ResultatQCM(
      matiere: _banqueActive!.matiere,
      score  : _score,
      duree  : duree,
      eleveId: widget.eleve.id,
      qcmId  : _banqueActive!.id,
    );

    await db.insererResultatQCM(resultat);
    setState(() => _qcmTermine = true);
  }

  // Recommencer
  void _recommencer() {
    if (_banqueActive != null) {
      _demarrerQCM(_banqueActive!);
    }
  }

  // Couleur par matière
  Color _couleurMatiere(String matiere) {
    switch (matiere) {
      case 'IST'        : return const Color(0xFF2E7D32);
      case 'Géographie' : return const Color(0xFF1565C0);
      case 'Histoire'   : return const Color(0xFFE65100);
      default           : return const Color(0xFF6A1B9A);
    }
  }

  Color _bgMatiere(String matiere) {
    switch (matiere) {
      case 'IST'        : return const Color(0xFFE8F5E9);
      case 'Géographie' : return const Color(0xFFE3F2FD);
      case 'Histoire'   : return const Color(0xFFFFF3E0);
      default           : return const Color(0xFFF3E5F5);
    }
  }

  IconData _iconeMatiere(String matiere) {
    switch (matiere) {
      case 'IST'        : return Icons.science;
      case 'Géographie' : return Icons.public;
      case 'Histoire'   : return Icons.history_edu;
      default           : return Icons.quiz;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _banqueActive != null
                  ? _couleurMatiere(
                      _banqueActive!.matiere
                    ).withOpacity(0.8)
                  : const Color(0xFFBF360C),
                _banqueActive != null
                  ? _couleurMatiere(_banqueActive!.matiere)
                  : const Color(0xFFE65100),
              ],
              begin: Alignment.topLeft,
              end  : Alignment.bottomRight,
            ),
          ),
        ),
        elevation : 0,
        iconTheme : const IconThemeData(color: Colors.white),
        leading   : _qcmCommence
          ? IconButton(
              icon     : const Icon(Icons.close),
              onPressed: () => setState(() {
                _qcmCommence = false;
                _qcmTermine  = false;
                _banqueActive = null;
              }),
            )
          : null,
        title: Row(
          children: [
            Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.quiz_outlined,
                color: Colors.white,
                size : 18,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _banqueActive != null
                ? 'QCM — ${_banqueActive!.matiere}'
                : 'QCM',
              style: const TextStyle(
                color     : Colors.white,
                fontSize  : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),

      body: _chargement
        ? const Center(
            child: CircularProgressIndicator(
              color: Color(0xFFE65100),
            ),
          )
        : !_qcmCommence
          ? _ecranListeQCM()
          : _qcmTermine
            ? _ecranResultats()
            : _ecranQuestion(),
    );
  }

  // ===== LISTE QCM =====
  Widget _ecranListeQCM() {
    return Column(
      children: [

        // En-tête
        Container(
          width  : double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFE65100).withOpacity(0.06),
            border: Border(
              bottom: BorderSide(
                color: const Color(0xFFE65100).withOpacity(0.1),
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width     : 44,
                height    : 44,
                decoration: BoxDecoration(
                  color       : const Color(0xFFE65100)
                    .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.quiz_outlined,
                  color: Color(0xFFE65100),
                  size : 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour ${widget.eleve.nom} !',
                      style: const TextStyle(
                        fontSize  : 15,
                        fontWeight: FontWeight.bold,
                        color     : Color(0xFFE65100),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_banques.length} QCM disponible(s)',
                      style: const TextStyle(
                        fontSize: 12,
                        color   : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Liste ou vide
        Expanded(
          child: _banques.isEmpty
            ? _ecranVide()
            : ListView.builder(
                padding    : const EdgeInsets.all(16),
                itemCount  : _banques.length,
                itemBuilder: (ctx, index) {
                  return _carteQCM(_banques[index]);
                },
              ),
        ),
      ],
    );
  }

  // ===== ÉTAT VIDE =====
  Widget _ecranVide() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width     : 80,
            height    : 80,
            decoration: BoxDecoration(
              color       : const Color(0xFFE65100)
                .withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.quiz_outlined,
              size : 40,
              color: Color(0xFFE65100),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucun QCM disponible',
            style: TextStyle(
              fontSize  : 16,
              fontWeight: FontWeight.bold,
              color     : Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vos QCM apparaîtront ici\naprès synchronisation',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color   : Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  // ===== CARTE QCM =====
  Widget _carteQCM(BanqueQCM banque) {
    final couleur = _couleurMatiere(banque.matiere);
    final bg      = _bgMatiere(banque.matiere);
    final icone   = _iconeMatiere(banque.matiere);

    return GestureDetector(
      onTap: () => _demarrerQCM(banque),
      child: Container(
        margin    : const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color       : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow   : [
            BoxShadow(
              color     : Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset    : const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [

              Container(
                width     : 56,
                height    : 56,
                decoration: BoxDecoration(
                  color       : bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icone, color: couleur, size: 28),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'QCM — ${banque.matiere}',
                      style: const TextStyle(
                        fontSize  : 15,
                        fontWeight: FontWeight.bold,
                        color     : Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _badge(
                          '${banque.total} questions',
                          couleur, bg,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Container(
                width     : 40,
                height    : 40,
                decoration: BoxDecoration(
                  color       : bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: couleur,
                  size : 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===== ÉCRAN QUESTION =====
  Widget _ecranQuestion() {
    final question = _questions[_indexActuel];
    final progress = (_indexActuel + 1) / _questions.length;
    final couleur  = _couleurMatiere(
      _banqueActive!.matiere
    );

    return Column(
      children: [

        // Barre progression
        Container(
          padding   : const EdgeInsets.all(16),
          color     : Colors.white,
          child: Column(
            children: [
              Row(
                mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_indexActuel + 1} '
                    '/ ${_questions.length}',
                    style: const TextStyle(
                      fontSize  : 14,
                      fontWeight: FontWeight.w600,
                      color     : Color(0xFF333333),
                    ),
                  ),
                  Container(
                    padding   : const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color       : couleur.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Score : $_score',
                      style: TextStyle(
                        fontSize  : 13,
                        fontWeight: FontWeight.bold,
                        color     : couleur,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value          : progress,
                  backgroundColor: Colors.grey.shade200,
                  valueColor     : AlwaysStoppedAnimation(
                    couleur
                  ),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),

        // Question + choix
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // Texte question
                Container(
                  width  : double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color       : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow   : [
                      BoxShadow(
                        color     : Colors.black
                          .withOpacity(0.05),
                        blurRadius: 10,
                        offset    : const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                      CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding   : const EdgeInsets
                          .symmetric(
                            horizontal: 10, vertical: 4,
                          ),
                        decoration: BoxDecoration(
                          color       : couleur
                            .withOpacity(0.1),
                          borderRadius: BorderRadius
                            .circular(20),
                        ),
                        child: Text(
                          _banqueActive!.matiere,
                          style: TextStyle(
                            fontSize  : 11,
                            color     : couleur,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        question.enonce,
                        style: const TextStyle(
                          fontSize  : 16,
                          fontWeight: FontWeight.w600,
                          color     : Color(0xFF333333),
                          height    : 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Choix
                ...question.choix.asMap().entries.map(
                  (entry) => _boutonChoix(
                    entry.key,
                    entry.value,
                    question.bonneReponse,
                    couleur,
                  ),
                ),

                const SizedBox(height: 12),

                // Explication
                if (_repondu)
                  _carteExplication(
                    question.bonneReponse,
                    couleur,
                  ),
              ],
            ),
          ),
        ),

        // Bouton suivant
        if (_repondu)
          Container(
            width  : double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color     : Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset    : const Offset(0, -2),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _questionSuivante,
              style    : ElevatedButton.styleFrom(
                backgroundColor: couleur,
                foregroundColor: Colors.white,
                padding        : const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: Text(
                _indexActuel < _questions.length - 1
                  ? 'Question suivante →'
                  : 'Voir les résultats',
                style: const TextStyle(
                  fontSize  : 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ===== BOUTON CHOIX =====
  Widget _boutonChoix(
    int    index,
    String texte,
    int    bonneReponse,
    Color  couleur,
  ) {
    Color    fond    = Colors.white;
    Color    bord    = Colors.grey.shade300;
    Color    texteCouleur = const Color(0xFF333333);
    IconData? icone  = null;

    if (_repondu) {
      if (index == bonneReponse) {
        fond         = Colors.green.shade50;
        bord         = Colors.green;
        texteCouleur = Colors.green.shade800;
        icone        = Icons.check_circle;
      } else if (index == _reponseChoisie) {
        fond         = Colors.red.shade50;
        bord         = Colors.red;
        texteCouleur = Colors.red.shade800;
        icone        = Icons.cancel;
      }
    } else if (index == _reponseChoisie) {
      fond         = couleur.withOpacity(0.08);
      bord         = couleur;
      texteCouleur = couleur;
    }

    return GestureDetector(
      onTap: () => _choisirReponse(index),
      child: Container(
        width  : double.infinity,
        margin : const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 14,
        ),
        decoration: BoxDecoration(
          color       : fond,
          borderRadius: BorderRadius.circular(14),
          border      : Border.all(
            color: bord, width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color     : Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset    : const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Lettre A B C D
            Container(
              width     : 28,
              height    : 28,
              margin    : const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color       : _repondu
                  ? bord.withOpacity(0.15)
                  : couleur.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    fontSize  : 13,
                    fontWeight: FontWeight.bold,
                    color     : _repondu
                      ? bord
                      : couleur,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                texte,
                style: TextStyle(
                  fontSize  : 14,
                  color     : texteCouleur,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (icone != null)
              Icon(icone, color: texteCouleur, size: 20),
          ],
        ),
      ),
    );
  }

  // ===== CARTE EXPLICATION =====
  Widget _carteExplication(
    int   bonneReponse,
    Color couleur,
  ) {
    final correct = _reponseChoisie == bonneReponse;

    return Container(
      width  : double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : correct
          ? Colors.green.shade50
          : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(
          color: correct ? Colors.green : Colors.red,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            correct
              ? Icons.check_circle
              : Icons.info_outline,
            color: correct ? Colors.green : Colors.red,
            size : 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  correct
                    ? 'Bonne réponse !'
                    : 'Mauvaise réponse',
                  style: TextStyle(
                    fontSize  : 14,
                    fontWeight: FontWeight.bold,
                    color     : correct
                      ? Colors.green.shade800
                      : Colors.red.shade800,
                  ),
                ),
                if (!correct) ...[
                  const SizedBox(height: 4),
                  Text(
                    'La bonne réponse était : '
                    '${_questions[_indexActuel]
                      .choix[bonneReponse]}',
                    style: TextStyle(
                      fontSize: 13,
                      color   : Colors.red.shade700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== ÉCRAN RÉSULTATS =====
  Widget _ecranResultats() {
    final total       = _questions.length;
    final pourcentage = (_score / total) * 100;
    final couleur     = _couleurMatiere(
      _banqueActive!.matiere
    );

    final mention = pourcentage >= 80
      ? 'Excellent ! 🎉'
      : pourcentage >= 60
        ? 'Bien ! 👍'
        : pourcentage >= 40
          ? 'Peut mieux faire 💪'
          : 'Continue à travailler ! 📚';

    final couleurScore = pourcentage >= 80
      ? Colors.green
      : pourcentage >= 60
        ? Colors.lightGreen
        : pourcentage >= 40
          ? Colors.orange
          : Colors.red;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [

          const SizedBox(height: 8),

          // Carte score
          Container(
            width  : double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color       : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow   : [
                BoxShadow(
                  color     : Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset    : const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [

                Container(
                  width     : 80,
                  height    : 80,
                  decoration: BoxDecoration(
                    color       : couleurScore
                      .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    pourcentage >= 60
                      ? Icons.emoji_events
                      : Icons.school,
                    color: couleurScore,
                    size : 40,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  mention,
                  style: TextStyle(
                    fontSize  : 20,
                    fontWeight: FontWeight.bold,
                    color     : couleurScore,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  widget.eleve.nom,
                  style: const TextStyle(
                    fontSize: 14,
                    color   : Colors.grey,
                  ),
                ),

                const SizedBox(height: 16),

                // Score cercle
                Container(
                  width     : 120,
                  height    : 120,
                  decoration: BoxDecoration(
                    shape : BoxShape.circle,
                    border: Border.all(
                      color: couleurScore,
                      width: 6,
                    ),
                    color: couleurScore.withOpacity(0.05),
                  ),
                  child: Column(
                    mainAxisAlignment:
                      MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_score/$total',
                        style: TextStyle(
                          fontSize  : 28,
                          fontWeight: FontWeight.bold,
                          color     : couleurScore,
                        ),
                      ),
                      Text(
                        '${pourcentage.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 14,
                          color   : couleurScore,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Récapitulatif
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Récapitulatif',
              style: TextStyle(
                fontSize  : 16,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),
          ),

          const SizedBox(height: 12),

          ..._resultats.asMap().entries.map((e) =>
            _carteResultat(e.key + 1, e.value)
          ),

          const SizedBox(height: 20),

          // Boutons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _recommencer,
                  icon     : const Icon(Icons.refresh),
                  label    : const Text('Recommencer'),
                  style    : OutlinedButton.styleFrom(
                    foregroundColor: couleur,
                    side           : BorderSide(
                      color: couleur
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon     : const Icon(Icons.home),
                  label    : const Text('Accueil'),
                  style    : ElevatedButton.styleFrom(
                    backgroundColor: couleur,
                    foregroundColor: Colors.white,
                    padding        : const EdgeInsets.symmetric(
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ===== CARTE RÉSULTAT =====
  Widget _carteResultat(
    int                  numero,
    Map<String, dynamic> res,
  ) {
    final correct = res['correct'] as bool;

    return Container(
      margin    : const EdgeInsets.only(bottom: 10),
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : correct
          ? Colors.green.shade50
          : Colors.red.shade50,
        borderRadius: BorderRadius.circular(14),
        border      : Border.all(
          color: correct
            ? Colors.green.shade200
            : Colors.red.shade200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width     : 28,
            height    : 28,
            decoration: BoxDecoration(
              color: correct ? Colors.green : Colors.red,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$numero',
                style: const TextStyle(
                  color     : Colors.white,
                  fontSize  : 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  res['enonce'],
                  style: const TextStyle(
                    fontSize  : 13,
                    fontWeight: FontWeight.w600,
                    color     : Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ta réponse : ${res['reponse']}',
                  style: TextStyle(
                    fontSize: 12,
                    color   : correct
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  ),
                ),
                if (!correct) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Bonne réponse : '
                    '${res['bonneReponse']}',
                    style: TextStyle(
                      fontSize  : 12,
                      color     : Colors.green.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            correct ? Icons.check_circle : Icons.cancel,
            color: correct ? Colors.green : Colors.red,
            size : 20,
          ),
        ],
      ),
    );
  }

  // ===== BADGE =====
  Widget _badge(
    String texte,
    Color  couleur,
    Color  bg,
  ) {
    return Container(
      padding   : const EdgeInsets.symmetric(
        horizontal: 10, vertical: 4,
      ),
      decoration: BoxDecoration(
        color       : bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texte,
        style: TextStyle(
          fontSize  : 11,
          color     : couleur,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}