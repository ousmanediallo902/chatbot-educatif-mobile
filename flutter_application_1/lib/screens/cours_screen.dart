// lib/screens/cours_screen.dart

import 'package:flutter/material.dart';
import '../models/eleve.dart';
import '../models/cours.dart';
import '../database/database_helper.dart';
import 'chat_screen.dart';

class CoursScreen extends StatefulWidget {
  final Eleve eleve;
  const CoursScreen({super.key, required this.eleve});

  @override
  State<CoursScreen> createState() => _CoursScreenState();
}

class _CoursScreenState extends State<CoursScreen> {

  final db = DatabaseHelper.instance;
  List<Cours> _coursDispo = [];
  Cours?      _coursActif = null;
  bool        _chargement = true;

  @override
  void initState() {
    super.initState();
    _chargerListeCours();
  }

  Future<void> _chargerListeCours() async {
    try {
      final cours = await db.getCoursDeLaClasse(
        widget.eleve.classeId,
      );
      setState(() {
        _coursDispo = cours;
        _chargement = false;
      });
    } catch (e) {
      print('Erreur chargement cours : $e');
      setState(() => _chargement = false);
    }
  }

  void _ouvrirCours(Cours cours) {
    setState(() => _coursActif = cours);
  }

  void _retourListe() {
    setState(() => _coursActif = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        iconTheme      : const IconThemeData(color: Colors.white),
        title          : Text(
          _coursActif?.titre ?? 'Mes Cours',
          style: const TextStyle(
            color      : Colors.white,
            fontSize   : 16,
            fontWeight : FontWeight.w600,
          ),
        ),
        leading: _coursActif != null
          ? IconButton(
              icon     : const Icon(Icons.arrow_back),
              onPressed: _retourListe,
            )
          : null,
      ),

      body: _chargement
        ? const Center(child: CircularProgressIndicator())
        : _coursActif == null
          ? _ecranListeCours()
          : _ecranContenuCours(),
    );
  }

  // ===== LISTE DES COURS =====
  Widget _ecranListeCours() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Container(
          width  : double.infinity,
          padding: const EdgeInsets.all(16),
          color  : const Color(0xFF2E7D32).withOpacity(0.05),
          child  : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bonjour ${widget.eleve.nom} !',
                style: const TextStyle(
                  fontSize  : 16,
                  fontWeight: FontWeight.bold,
                  color     : Color(0xFF2E7D32),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Classe : ${widget.eleve.classeId} — '
                'Choisis un cours à étudier',
                style: const TextStyle(
                  fontSize: 13,
                  color   : Colors.grey,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: _coursDispo.isEmpty
            ? _ecranVide()
            : ListView.builder(
                padding    : const EdgeInsets.all(16),
                itemCount  : _coursDispo.length,
                itemBuilder: (ctx, index) =>
                  _carteCours(_coursDispo[index], index),
              ),
        ),
      ],
    );
  }

  // ===== ÉTAT VIDE =====
  Widget _ecranVide() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text(
              'Aucun cours disponible',
              style: TextStyle(
                fontSize  : 16,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Les cours apparaîtront ici\naprès synchronisation',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color   : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== CARTE COURS =====
  Widget _carteCours(Cours cours, int index) {
    final couleurs = [
      const Color(0xFF558B2F),
      const Color(0xFF2E7D32),
      const Color(0xFFE65100),
    ];
    final icones = [
      Icons.science,
      Icons.public,
      Icons.history_edu,
    ];

    final couleur = couleurs[index % couleurs.length];
    final icone   = icones[index % icones.length];

    return GestureDetector(
      onTap: () => _ouvrirCours(cours),
      child: Container(
        margin    : const EdgeInsets.only(bottom: 12),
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
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [

              Container(
                width     : 56,
                height    : 56,
                decoration: BoxDecoration(
                  color       : couleur.withOpacity(0.12),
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
                      cours.titre,
                      style: const TextStyle(
                        fontSize  : 15,
                        fontWeight: FontWeight.bold,
                        color     : Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _badge(
                          cours.matiere,
                          couleur,
                          couleur.withOpacity(0.1),
                        ),
                        const SizedBox(width: 8),
                        _badge(
                          _formaterDate(cours.dateModif),
                          Colors.grey.shade600,
                          Colors.grey.shade100,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Icon(Icons.arrow_forward_ios, color: couleur, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ===== BADGE =====
  Widget _badge(
    String texte,
    Color  couleurTexte,
    Color  couleurFond,
  ) {
    return Container(
      padding   : const EdgeInsets.symmetric(
        horizontal: 8, vertical: 3
      ),
      decoration: BoxDecoration(
        color       : couleurFond,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texte,
        style: TextStyle(
          fontSize  : 11,
          color     : couleurTexte,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ===== FORMAT DATE =====
  String _formaterDate(String dateModif) {
    try {
      final date = DateTime.parse(dateModif);
      return '${date.day.toString().padLeft(2, '0')}/'
             '${date.month.toString().padLeft(2, '0')}/'
             '${date.year}';
    } catch (e) {
      return dateModif.length >= 10
        ? dateModif.substring(0, 10)
        : dateModif;
    }
  }

  // ===== CONTENU DU COURS =====
  Widget _ecranContenuCours() {
    final cours = _coursActif!;

    return Column(
      children: [

        Container(
          width  : double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 10,
          ),
          color: const Color(0xFF2E7D32).withOpacity(0.05),
          child: Row(
            children: [
              const Icon(
                Icons.menu_book,
                color: Color(0xFF2E7D32),
                size : 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${cours.matiere} — '
                  'Mis à jour le ${_formaterDate(cours.dateModif)}',
                  style: const TextStyle(
                    fontSize  : 13,
                    color     : Color(0xFF2E7D32),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child  : _afficherContenuMD(cours.contenu),
          ),
        ),

        Container(
          width  : double.infinity,
          padding: const EdgeInsets.all(16),
          child  : ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  eleve     : widget.eleve,
                  titreCours: cours.titre,
                ),
              ),
            ),
            icon : const Icon(Icons.chat_bubble_outline),
            label: const Text('Poser une question sur ce cours'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              padding        : const EdgeInsets.symmetric(vertical: 14),
              shape          : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===== AFFICHAGE CONTENU MARKDOWN SIMPLIFIÉ =====
  Widget _afficherContenuMD(String contenu) {
    final lignes  = contenu.split('\n');
    final widgets = <Widget>[];

    for (final ligne in lignes) {

      if (ligne.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child  : Text(
            ligne.substring(2),
            style: const TextStyle(
              fontSize  : 22,
              fontWeight: FontWeight.bold,
              color     : Color(0xFF2E7D32),
            ),
          ),
        ));

      } else if (ligne.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child  : Text(
            ligne.substring(3),
            style: const TextStyle(
              fontSize  : 18,
              fontWeight: FontWeight.bold,
              color     : Color(0xFF333333),
            ),
          ),
        ));

      } else if (ligne.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child  : Text(
            ligne.substring(4),
            style: const TextStyle(
              fontSize  : 15,
              fontWeight: FontWeight.w600,
              color     : Color(0xFF555555),
            ),
          ),
        ));

      } else if (ligne.startsWith('- ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(
            left: 12, top: 3, bottom: 3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 6, right: 8),
                child  : CircleAvatar(
                  radius         : 3,
                  backgroundColor: Color(0xFF2E7D32),
                ),
              ),
              Expanded(
                child: Text(
                  ligne.substring(2),
                  style: const TextStyle(
                    fontSize: 14,
                    color   : Color(0xFF444444),
                    height  : 1.5,
                  ),
                ),
              ),
            ],
          ),
        ));

      } else if (ligne.trim().isEmpty) {
        widgets.add(const SizedBox(height: 6));

      } else {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child  : Text(
            ligne,
            style: const TextStyle(
              fontSize: 14,
              color   : Color(0xFF444444),
              height  : 1.6,
            ),
          ),
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children          : widgets,
    );
  }
}
