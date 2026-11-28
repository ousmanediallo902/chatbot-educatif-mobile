// lib/screens/progression_screen.dart

import 'dart:math';
import 'package:flutter/material.dart';
import '../models/eleve.dart';
import '../models/resultat_qcm.dart';
import '../models/message_chat.dart';
import '../database/database_helper.dart';
import '../services/SyncService.dart';

class ProgressionScreen extends StatefulWidget {
  final Eleve eleve;
  const ProgressionScreen({super.key, required this.eleve});

  @override
  State<ProgressionScreen> createState() =>
    _ProgressionScreenState();
}

class _ProgressionScreenState extends State<ProgressionScreen>
    with SingleTickerProviderStateMixin {

  final db = DatabaseHelper.instance;
  late TabController _tabController;

  List<ResultatQCM>  _resultats   = [];
  List<MessageChat>  _messages    = [];
  double             _scoreMoyen  = 0.0;
  int                _totalQCM    = 0;
  int                _totalChats  = 0;
  bool               _chargement  = true;
  String             _nomClasse   = '';

  // ===== PALETTE =====
  static const _violet  = Color(0xFF6A1B9A);
  static const _orange  = Color(0xFFE65100);
  static const _vert    = Color(0xFF2E7D32);
  static const _bleu    = Color(0xFF1565C0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _chargerDonnees();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _chargerDonnees() async {
    try {
      final resultats = await db.getResultatsParEleve(
        widget.eleve.id,
      );
      final messages = await db.getMessagesChatParEleve(
        widget.eleve.id,
      );

      double scoreMoyen = 0.0;
      if (resultats.isNotEmpty) {
        final total = resultats.fold<int>(
          0, (sum, r) => sum + r.score
        );
        scoreMoyen = total / resultats.length * 20.0;
      }

      final nomClasse = await SyncService.instance
        .getNomClasse(widget.eleve.classeId);

      setState(() {
        _resultats  = resultats;
        _messages   = messages;
        _scoreMoyen = scoreMoyen;
        _totalQCM   = resultats.length;
        _totalChats = messages.length;
        _chargement = false;
        _nomClasse  = nomClasse;
      });
    } catch (e) {
      print('Erreur chargement progression : $e');
      setState(() => _chargement = false);
    }
  }

  // ===== HELPERS =====
  Color _couleurScore(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.lightGreen;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  String _niveauScore(double score) {
    if (score >= 80) return 'Excellent';
    if (score >= 60) return 'Bien';
    if (score >= 40) return 'Moyen';
    return 'À améliorer';
  }


  // Scores par matière (résultats)
  Map<String, List<ResultatQCM>> get _resultatsParMatiere {
    final map = <String, List<ResultatQCM>>{};
    for (final r in _resultats) {
      map.putIfAbsent(r.matiere, () => []).add(r);
    }
    return map;
  }

  String _formaterDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr.substring(0, 10);
    }
  }

  // ===== BUILD =====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4A148C), _violet],
              begin : Alignment.topLeft,
              end   : Alignment.bottomRight,
            ),
          ),
        ),
        elevation : 0,
        iconTheme : const IconThemeData(color: Colors.white),
        title     : Row(
          children: [
            Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.bar_chart,
                color: Colors.white,
                size : 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Ma Progression',
              style: TextStyle(
                color     : Colors.white,
                fontSize  : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller          : _tabController,
          indicatorColor      : Colors.white,
          indicatorWeight     : 3,
          labelColor          : Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle          : const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize  : 13,
          ),
          tabs: const [
            Tab(text: 'Résumé'),
            Tab(text: 'QCM'),
            Tab(text: 'Questions'),
          ],
        ),
      ),

      body: _chargement
        ? const Center(
            child: CircularProgressIndicator(
              color: _violet,
            ),
          )
        : TabBarView(
            controller: _tabController,
            children  : [
              _ongletResume(),
              _ongletQCM(),
              _ongletQuestions(),
            ],
          ),
    );
  }

  // ===== ONGLET RÉSUMÉ =====
  Widget _ongletResume() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Carte élève
          _carteEleve(),
          const SizedBox(height: 16),

          // Donut score
          _carteDonutScore(),
          const SizedBox(height: 16),

          // Statistiques globales
          const Text(
            'Statistiques globales',
            style: TextStyle(
              fontSize  : 16,
              fontWeight: FontWeight.bold,
              color     : Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount  : 2,
            shrinkWrap      : true,
            physics         : const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing : 12,
            childAspectRatio: 1.4,
            children: [
              _carteStatistique(
                titre  : 'Score moyen',
                valeur : '${_scoreMoyen.toStringAsFixed(0)}%',
                icone  : Icons.bar_chart,
                couleur: _violet,
              ),
              _carteStatistique(
                titre  : 'QCM terminés',
                valeur : '$_totalQCM',
                icone  : Icons.quiz,
                couleur: _orange,
              ),
              _carteStatistique(
                titre  : 'Questions posées',
                valeur : '$_totalChats',
                icone  : Icons.chat_bubble_outline,
                couleur: _vert,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Performance QCM par matière
          if (_resultatsParMatiere.isNotEmpty) ...[
            _cartePerformanceQCM(),
            const SizedBox(height: 16),
          ],

          // Dernières activités
          _dernieresActivites(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ===== CARTE ÉLÈVE =====
  Widget _carteEleve() {
    return Container(
      width  : double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A148C), _violet],
          begin : Alignment.topLeft,
          end   : Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow   : [
          BoxShadow(
            color     : _violet.withOpacity(0.3),
            blurRadius: 20,
            offset    : const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width     : 54,
            height    : 54,
            decoration: BoxDecoration(
              color : Colors.white.withOpacity(0.2),
              shape : BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.eleve.nom[0].toUpperCase(),
                style: const TextStyle(
                  fontSize  : 24,
                  fontWeight: FontWeight.bold,
                  color     : Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.eleve.nom,
                  style: const TextStyle(
                    fontSize  : 18,
                    fontWeight: FontWeight.bold,
                    color     : Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _nomClasse.isEmpty
                    ? 'Chargement...'
                    : 'Classe : $_nomClasse',
                  style: TextStyle(
                    fontSize: 13,
                    color   : Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.emoji_events,
            color: Colors.amber,
            size : 36,
          ),
        ],
      ),
    );
  }

  // ===== DONUT SCORE =====
  Widget _carteDonutScore() {
    final couleur = _couleurScore(_scoreMoyen);
    final niveau  = _niveauScore(_scoreMoyen);
    final pct     = _totalQCM == 0
      ? 0.0
      : (_scoreMoyen / 100).clamp(0.0, 1.0);

    return Container(
      padding   : const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset    : const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Score QCM global',
            style: TextStyle(
              fontSize  : 15,
              fontWeight: FontWeight.bold,
              color     : Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              // Donut
              SizedBox(
                width : 140,
                height: 140,
                child : Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size   : const Size(140, 140),
                      painter: _DonutPainter(
                        percentage: pct,
                        couleur   : couleur,
                        epaisseur : 18,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _totalQCM == 0
                            ? '--'
                            : '${_scoreMoyen
                              .toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize  : 28,
                            fontWeight: FontWeight.bold,
                            color     : couleur,
                          ),
                        ),
                        Text(
                          _totalQCM == 0
                            ? 'Aucun QCM'
                            : niveau,
                          style: TextStyle(
                            fontSize: 12,
                            color   : couleur,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 28),

              // Légende
              if (_totalQCM > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _legendeItem('≥ 80%', Colors.green,      'Excellent'),
                    const SizedBox(height: 8),
                    _legendeItem('≥ 60%', Colors.lightGreen, 'Bien'),
                    const SizedBox(height: 8),
                    _legendeItem('≥ 40%', Colors.orange,     'Moyen'),
                    const SizedBox(height: 8),
                    _legendeItem('< 40%', Colors.red,        'À améliorer'),
                  ],
                )
              else
                Text(
                  'Commence un QCM\npour voir ton score',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color   : Colors.grey.shade400,
                  ),
                ),
            ],
          ),

          // Mini donuts historique
          if (_resultats.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            const Text(
              'Historique sessions',
              style: TextStyle(
                fontSize: 12,
                color   : Colors.grey,
              ),
            ),
            const SizedBox(height: 12),
            _miniDonutsSession(),
          ],
        ],
      ),
    );
  }

  Widget _legendeItem(
    String plage,
    Color  couleur,
    String label,
  ) {
    return Row(
      children: [
        Container(
          width     : 12,
          height    : 12,
          decoration: BoxDecoration(
            color: couleur,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$plage  $label',
          style: const TextStyle(
            fontSize: 11,
            color   : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _miniDonutsSession() {
    final derniers = _resultats.take(5).toList();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: derniers.asMap().entries.map((e) {
        final idx      = e.key;
        final resultat = e.value;
        final pct      = resultat.calculerMoyenne() / 100;
        final couleur  = _couleurScore(
          resultat.calculerMoyenne()
        );
        return Column(
          children: [
            SizedBox(
              width : 50,
              height: 50,
              child : Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size   : const Size(50, 50),
                    painter: _DonutPainter(
                      percentage: pct.clamp(0.0, 1.0),
                      couleur   : couleur,
                      epaisseur : 7,
                    ),
                  ),
                  Text(
                    '${resultat.score}/5',
                    style: TextStyle(
                      fontSize  : 10,
                      fontWeight: FontWeight.bold,
                      color     : couleur,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'S${idx + 1}',
              style: const TextStyle(
                fontSize: 10,
                color   : Colors.grey,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  // ===== PERFORMANCE QCM PAR MATIÈRE =====
  Widget _cartePerformanceQCM() {
    final matieres = _resultatsParMatiere.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Performance par matière',
          style: TextStyle(
            fontSize  : 16,
            fontWeight: FontWeight.bold,
            color     : Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 12),
        ...matieres.map((entry) {
          final resultats = entry.value;
          final totalScore = resultats.fold<int>(
            0, (sum, r) => sum + r.score
          );
          final moyenne = totalScore /
            resultats.length * 20.0;
          final couleur = _couleurScore(moyenne);

          return Container(
            margin   : const EdgeInsets.only(bottom: 10),
            padding  : const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color       : Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow   : [
                BoxShadow(
                  color     : Colors.black.withOpacity(0.04),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width     : 44,
                  height    : 44,
                  decoration: BoxDecoration(
                    color       : couleur.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    entry.key == 'IST'
                      ? Icons.science
                      : entry.key == 'Géographie'
                        ? Icons.public
                        : Icons.history_edu,
                    color: couleur,
                    size : 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                      CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize  : 14,
                          color     : Color(0xFF333333),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${resultats.length} QCM terminé(s)',
                        style: const TextStyle(
                          fontSize: 12,
                          color   : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${moyenne.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize  : 20,
                        fontWeight: FontWeight.bold,
                        color     : couleur,
                      ),
                    ),
                    Container(
                      padding   : const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color       : couleur.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _niveauScore(moyenne),
                        style: TextStyle(
                          fontSize  : 10,
                          color     : couleur,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ===== DERNIÈRES ACTIVITÉS =====
  Widget _dernieresActivites() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dernières activités',
          style: TextStyle(
            fontSize  : 16,
            fontWeight: FontWeight.bold,
            color     : Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 12),
        if (_resultats.isEmpty && _messages.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Aucune activité pour le moment.\n'
                'Commence un cours ou un QCM !',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color   : Colors.grey.shade400,
                  fontSize: 14,
                ),
              ),
            ),
          )
        else ...[
          ..._resultats.take(3).map((r) =>
            _carteActivite(
              icone    : Icons.quiz,
              couleur  : _orange,
              titre    : 'QCM ${r.matiere}',
              sousTitre: 'Score : ${r.score}/5 '
                '(${r.calculerMoyenne()
                  .toStringAsFixed(0)}%)',
              date     : r.date,
            )
          ),
          ..._messages.take(3).map((m) =>
            _carteActivite(
              icone    : Icons.chat_bubble_outline,
              couleur  : _vert,
              titre    : 'Question posée',
              sousTitre: m.question.length > 40
                ? '${m.question.substring(0, 40)}...'
                : m.question,
              date     : m.date,
            )
          ),
        ],
      ],
    );
  }

  Widget _carteActivite({
    required IconData icone,
    required Color    couleur,
    required String   titre,
    required String   sousTitre,
    required String   date,
  }) {
    return Container(
      margin    : const EdgeInsets.only(bottom: 10),
      padding   : const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width     : 40,
            height    : 40,
            decoration: BoxDecoration(
              color       : couleur.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icone, color: couleur, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    fontSize  : 14,
                    fontWeight: FontWeight.w600,
                    color     : Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sousTitre,
                  style: const TextStyle(
                    fontSize: 12,
                    color   : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formaterDate(date),
            style: const TextStyle(
              fontSize: 10,
              color   : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // ===== CARTE STATISTIQUE =====
  Widget _carteStatistique({
    required String   titre,
    required String   valeur,
    required IconData icone,
    required Color    couleur,
  }) {
    return Container(
      padding   : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset    : const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width     : 36,
            height    : 36,
            decoration: BoxDecoration(
              color       : couleur.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icone, color: couleur, size: 20),
          ),
          const Spacer(),
          Text(
            valeur,
            style: TextStyle(
              fontSize  : 24,
              fontWeight: FontWeight.bold,
              color     : couleur,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            titre,
            style: const TextStyle(
              fontSize: 12,
              color   : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // ===== ONGLET QCM =====
  Widget _ongletQCM() {
    if (_resultats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width     : 80,
              height    : 80,
              decoration: BoxDecoration(
                color       : _orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.quiz_outlined,
                size : 40,
                color: _orange,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun QCM terminé',
              style: TextStyle(
                fontSize  : 16,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Commence un QCM pour voir\ntes résultats ici',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color   : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding    : const EdgeInsets.all(16),
      itemCount  : _resultats.length,
      itemBuilder: (ctx, i) =>
        _carteResultat(_resultats[i], i),
    );
  }

  Widget _carteResultat(ResultatQCM resultat, int index) {
    final pct     = resultat.calculerMoyenne();
    final couleur = _couleurScore(pct);

    return Container(
      margin    : const EdgeInsets.only(bottom: 12),
      padding   : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.05),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [

          // Donut score
          SizedBox(
            width : 64,
            height: 64,
            child : Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size   : const Size(64, 64),
                  painter: _DonutPainter(
                    percentage: (pct / 100)
                      .clamp(0.0, 1.0),
                    couleur   : couleur,
                    epaisseur : 8,
                  ),
                ),
                Text(
                  '${resultat.score}/5',
                  style: TextStyle(
                    fontSize  : 13,
                    fontWeight: FontWeight.bold,
                    color     : couleur,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${resultat.matiere} — '
                  'Session ${index + 1}',
                  style: const TextStyle(
                    fontSize  : 14,
                    fontWeight: FontWeight.w600,
                    color     : Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formaterDate(resultat.date),
                  style: const TextStyle(
                    fontSize: 12,
                    color   : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Durée : ${resultat.duree}s',
                  style: const TextStyle(
                    fontSize: 12,
                    color   : Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding   : const EdgeInsets.symmetric(
              horizontal: 10, vertical: 4,
            ),
            decoration: BoxDecoration(
              color       : couleur.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _niveauScore(pct),
              style: TextStyle(
                fontSize  : 11,
                color     : couleur,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== ONGLET QUESTIONS =====
  Widget _ongletQuestions() {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width     : 80,
              height    : 80,
              decoration: BoxDecoration(
                color       : _vert.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.chat_bubble_outline,
                size : 40,
                color: _vert,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucune question posée',
              style: TextStyle(
                fontSize  : 16,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pose des questions à l\'IA\npour voir l\'historique ici',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color   : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding    : const EdgeInsets.all(16),
      itemCount  : _messages.length,
      itemBuilder: (ctx, i) =>
        _carteMessage(_messages[i]),
    );
  }

  Widget _carteMessage(MessageChat msg) {
    final couleurLatence = msg.latence <= 30
      ? _vert
      : msg.latence <= 60
        ? Colors.orange
        : Colors.red;

    return Container(
      margin    : const EdgeInsets.only(bottom: 12),
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow   : [
          BoxShadow(
            color     : Colors.black.withOpacity(0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Question
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width     : 28,
                height    : 28,
                decoration: BoxDecoration(
                  color       : _vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: _vert,
                  size : 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg.question,
                  style: const TextStyle(
                    fontSize  : 13,
                    fontWeight: FontWeight.w600,
                    color     : Color(0xFF333333),
                  ),
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child  : Divider(height: 1),
          ),

          // Réponse IA
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width     : 28,
                height    : 28,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF1B5E20),
                      _vert,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.psychology,
                  color: Colors.white,
                  size : 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg.reponse.length > 120
                    ? '${msg.reponse.substring(0, 120)}...'
                    : msg.reponse,
                  style: const TextStyle(
                    fontSize: 13,
                    color   : Color(0xFF555555),
                    height  : 1.4,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Métriques
          Wrap(
            spacing: 8,
            children: [
              Text(
                _formaterDate(msg.date),
                style: const TextStyle(
                  fontSize: 10,
                  color   : Colors.grey,
                ),
              ),
              _badgeMetrique(
                '⏱ ${msg.latence.toStringAsFixed(1)}s',
                couleurLatence,
                couleurLatence.withOpacity(0.1),
              ),
              if (msg.ram > 0)
                _badgeMetrique(
                  '💾 ${msg.ram.toStringAsFixed(0)} Mo',
                  _orange,
                  _orange.withOpacity(0.1),
                ),
              if (msg.cpu > 0)
                _badgeMetrique(
                  '🔧 ${msg.cpu.toStringAsFixed(0)}%',
                  _violet,
                  _violet.withOpacity(0.1),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badgeMetrique(
    String texte,
    Color  couleur,
    Color  bg,
  ) {
    return Container(
      padding   : const EdgeInsets.symmetric(
        horizontal: 8, vertical: 3,
      ),
      decoration: BoxDecoration(
        color       : bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texte,
        style: TextStyle(
          fontSize  : 10,
          color     : couleur,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ===== CUSTOM PAINTERS =====

class _DonutPainter extends CustomPainter {
  final double percentage;
  final Color  couleur;
  final double epaisseur;

  const _DonutPainter({
    required this.percentage,
    required this.couleur,
    this.epaisseur = 14,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2, size.height / 2
    );
    final radius = size.width / 2 - epaisseur / 2;

    canvas.drawCircle(
      center, radius,
      Paint()
        ..color       = Colors.grey.shade200
        ..style       = PaintingStyle.stroke
        ..strokeWidth = epaisseur,
    );

    if (percentage <= 0) return;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * percentage,
      false,
      Paint()
        ..color       = couleur
        ..style       = PaintingStyle.stroke
        ..strokeWidth = epaisseur
        ..strokeCap   = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
    old.percentage != percentage ||
    old.couleur != couleur;
}

