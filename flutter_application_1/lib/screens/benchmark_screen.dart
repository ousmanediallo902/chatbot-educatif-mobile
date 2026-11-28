// lib/screens/benchmark_screen.dart

import 'package:flutter/material.dart';
import '../models/eleve.dart';
import '../models/message_chat.dart';
import '../database/database_helper.dart';

class BenchmarkScreen extends StatefulWidget {
  final String? fichierCours;
  final Eleve   eleve;

  const BenchmarkScreen({
    super.key,
    required this.eleve,
    this.fichierCours,
  });

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen> {

  bool              _chargement = true;
  List<MessageChat> _historique = [];

  static const _vert      = Color(0xFF2E7D32);
  static const _vertClair = Color(0xFFEAF3DE);
  static const _orange    = Color(0xFFE65100);
  static const _violet    = Color(0xFF534AB7);

  @override
  void initState() {
    super.initState();
    _chargerHistorique();
  }

  Future<void> _chargerHistorique() async {
    setState(() => _chargement = true);
    final db   = DatabaseHelper.instance;
    final msgs = await db.getMessagesChatParEleve(widget.eleve.id);
    setState(() {
      _historique = msgs.reversed.toList();
      _chargement = false;
    });
  }

  double get _latMoyenne => _historique.isEmpty ? 0
    : _historique
        .map((c) => c.latence)
        .reduce((a, b) => a + b) / _historique.length;

  double get _latMax => _historique.isEmpty ? 0
    : _historique
        .map((c) => c.latence)
        .reduce((a, b) => a > b ? a : b);

  double get _latMin => _historique.isEmpty ? 0
    : _historique
        .map((c) => c.latence)
        .reduce((a, b) => a < b ? a : b);

  double get _ramMoyenne => _historique.isEmpty ? 0
    : _historique
        .map((c) => c.ram)
        .reduce((a, b) => a + b) / _historique.length;

  double get _cpuMoyen => _historique.isEmpty ? 0
    : _historique
        .map((c) => c.cpu)
        .reduce((a, b) => a + b) / _historique.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F4),
      appBar: AppBar(
        backgroundColor: _vert,
        iconTheme      : const IconThemeData(color: Colors.white),
        title          : const Text(
          'Benchmark IA',
          style: TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon     : const Icon(Icons.refresh, color: Colors.white),
            tooltip  : 'Actualiser',
            onPressed: _chargerHistorique,
          ),
        ],
      ),
      body: _chargement
        ? const Center(child: CircularProgressIndicator(color: _vert))
        : _historique.isEmpty
          ? _vueVide()
          : _vueResultats(),
    );
  }

  Widget _vueVide() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text(
              'Aucune question encore posée',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pose des questions dans le chat. '
              'Les métriques (latence, RAM, CPU) apparaîtront ici automatiquement.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vueResultats() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _carteInfo(),
          const SizedBox(height: 14),
          _carteResume(),
          const SizedBox(height: 14),
          _carteDetail(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _carteInfo() {
    return Container(
      padding   : const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color       : _vertClair,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: const Color(0xFFC0DD97)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bar_chart, color: _vert, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Élève : ${widget.eleve.nom}',
                  style: const TextStyle(
                    fontSize: 13, color: Color(0xFF27500A), fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.fichierCours != null
                    ? 'Cours : ${widget.fichierCours}'
                    : 'Toutes les matières',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF27500A)),
                ),
                Text(
                  '${_historique.length} question(s) évaluée(s)',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF27500A)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteResume() {
    return Container(
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé global',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _metrique('${_latMoyenne.toStringAsFixed(1)}s', 'Latence\nmoyenne', _vert),
              const SizedBox(width: 8),
              _metrique('${_ramMoyenne.toStringAsFixed(0)} Mo', 'RAM\nmoyenne', _orange),
              const SizedBox(width: 8),
              _metrique('${_cpuMoyen.toStringAsFixed(0)}%', 'CPU\nmoyen', _violet),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _metrique('${_latMin.toStringAsFixed(1)}s', 'Lat. min', Colors.teal),
              const SizedBox(width: 8),
              _metrique('${_latMax.toStringAsFixed(1)}s', 'Lat. max', Colors.redAccent),
              const SizedBox(width: 8),
              _metrique('${_historique.length}', 'Questions', Colors.blueGrey),
            ],
          ),
        ],
      ),
    );
  }

  Widget _carteDetail() {
    return Container(
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Détail par question',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ..._historique.asMap().entries.map(
            (e) => _ligneQuestion(e.key + 1, e.value)
          ),
        ],
      ),
    );
  }

  Widget _ligneQuestion(int num, MessageChat c) {
    final latSec    = c.latence;
    final estRapide = latSec <= _latMoyenne;
    final barRatio  = _latMax > 0 ? latSec / _latMax : 0.0;

    return ExpansionTile(
      tilePadding    : EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(left: 8, bottom: 12),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SizedBox(
              width: 28,
              child: Text(
                'Q$num',
                style: TextStyle(
                  fontSize  : 11,
                  color     : estRapide ? _vert : _orange,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.question,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  maxLines : 2,
                  overflow : TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value          : barRatio,
                          backgroundColor: Colors.grey.shade100,
                          valueColor     : AlwaysStoppedAnimation(
                            estRapide ? _vert : _orange,
                          ),
                          minHeight: 5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${latSec.toStringAsFixed(1)}s',
                      style: TextStyle(
                        fontSize  : 10,
                        color     : estRapide ? _vert : _orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.memory, size: 10, color: Colors.grey.shade400),
                    const SizedBox(width: 2),
                    Text(
                      '${c.ram.toStringAsFixed(0)} Mo',
                      style: const TextStyle(fontSize: 10, color: _orange),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.developer_board, size: 10, color: Colors.grey.shade400),
                    const SizedBox(width: 2),
                    Text(
                      '${c.cpu.toStringAsFixed(0)}%',
                      style: const TextStyle(fontSize: 10, color: _violet),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _formaterDate(c.date),
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ],
      ),
      children: [
        Text(
          c.reponse,
          style: const TextStyle(fontSize: 12, color: Color(0xFF333333), height: 1.5),
        ),
      ],
    );
  }

  String _formaterDate(String dateStr) {
    try {
      final d = DateTime.parse(dateStr);
      return '${d.day.toString().padLeft(2, '0')}/'
             '${d.month.toString().padLeft(2, '0')}/'
             '${d.year}  '
             '${d.hour.toString().padLeft(2, '0')}:'
             '${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr.length > 10 ? dateStr.substring(0, 10) : dateStr;
    }
  }

  Widget _metrique(String valeur, String label, Color couleur) {
    return Expanded(
      child: Container(
        padding   : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color       : couleur.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              valeur,
              style: TextStyle(
                fontSize  : 18,
                fontWeight: FontWeight.bold,
                color     : couleur,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style    : TextStyle(fontSize: 10, color: couleur.withOpacity(0.8)),
            ),
          ],
        ),
      ),
    );
  }
}
