// lib/rag/rag_service.dart

import 'package:flutter/services.dart';

class RagService {

  // Marqueur retourné quand aucun cours ne correspond
  static const String horsProgamme = '__HORS_PROGRAMME__';

  // ===== CACHE =====
  static String? _documentCache;
  static const  _cheminDocument =
      'assets/cours/cours_complet.md';

  // ===================================================
  // CHARGER DOCUMENT UNIQUE
  // ===================================================
  Future<String> _chargerDocument() async {
    if (_documentCache != null) {
      print('=== RAG: document en cache');
      return _documentCache!;
    }
    try {
      final contenu = await rootBundle
          .loadString(_cheminDocument);
      _documentCache = contenu;
      print('=== RAG: document chargé '
          '${contenu.length} chars');
      return contenu;
    } catch (e) {
      print('=== RAG: ERREUR chargement : $e');
      return '';
    }
  }

  // ===================================================
  // CONSTRUIRE CONTEXTE RAG
  // → Seul rôle : trouver le bon passage
  // ===================================================
  Future<String> construireContexteRAG(
      String question,
      ) async {
    print('=== RAG: construireContexte '
        'pour "$question"');

    final document = await _chargerDocument();

    if (document.isEmpty) {
      print('=== RAG: ERREUR document vide');
      return horsProgamme;
    }

    final contexte = extraireContexte(
      document, question,
    );

    print('=== RAG: contexte final '
        '${contexte.length} chars');

    return contexte;
  }

  // ===================================================
  // EXTRAIRE CONTEXTE PAR SCORING LEXICAL
  // ===================================================
  String extraireContexte(
      String contenuCours,
      String question, {
        bool strictNoMatch = false,
      }) {
    if (contenuCours.trim().isEmpty) {
      print('=== RAG: cours vide');
      return horsProgamme;
    }

    // Découpage par sections
    final paragraphes = contenuCours
        .split(RegExp(r'\n(?=#{1,3}\s)'))
        .where((p) => p.trim().isNotEmpty)
        .toList();

    print('=== RAG: ${paragraphes.length} '
        'paragraphes trouvés');

    // Mots clés question
    final motsQuestion = question
        .toLowerCase()
        .replaceAll(
        RegExp(r'[?!.,;:\-\(\)\[\]{}]'), ''
    )
        .split(RegExp(r'\s+'))
        .where((m) => m.isNotEmpty && m.length > 2)
        .toList();

    print('=== RAG: mots-clés: $motsQuestion');

    // Stopwords
    const stopWords = {
      'les', 'des', 'une', 'dans', 'avec',
      'pour', 'est', 'sur', 'par', 'que',
      'quoi', 'comment', 'quand', 'elle',
      'ils', 'nous', 'vous', 'aux', 'ces',
      'ses', 'son', 'leur', 'leurs', 'etre',
      'avoir', 'fait', 'faire', 'plus',
      'moins', 'tres', 'tout', 'tous', 'cet',
      'cette', 'celui',
    };

    final motsFiltres = motsQuestion
        .where((m) => !stopWords.contains(m))
        .toList();

    print('=== RAG: mots filtrés: $motsFiltres');

    // Scoring
    final scores = <Map<String, dynamic>>[];

    for (int i = 0; i < paragraphes.length; i++) {
      final paragraphe = paragraphes[i];
      final texte      = paragraphe.toLowerCase();
      int   score      = 0;

      for (final mot in motsFiltres) {
        int occ = 0;
        int idx = 0;
        while ((idx = texte.indexOf(mot, idx))
            != -1) {
          occ++;
          idx += mot.length;
        }
        score += 3 * occ;
      }

      // Bonus question entière
      if (texte.contains(
          question.toLowerCase()
      )) {
        score += 5;
        print('=== RAG: question trouvée '
            'dans para $i');
      }

      // Bonus première ligne
      String ouverture = '';
      for (final l in paragraphe.split('\n')) {
        final t = l.trim();
        if (t.isNotEmpty && !t.startsWith('#')) {
          ouverture = t.toLowerCase();
          break;
        }
      }
      for (final mot in motsFiltres) {
        if (ouverture.contains(mot)) score += 3;
      }

      if (score > 0) {
        scores.add({
          'texte': paragraphe.trim(),
          'score': score,
          'index': i,
        });
        print('=== RAG: para $i score=$score');
      }
    }

    // Aucun match
    if (scores.isEmpty) {
      print('=== RAG: aucun match → horsProgamme');
      return horsProgamme;
    }

    // Top 3 paragraphes
    scores.sort(
            (a, b) => b['score'].compareTo(a['score'])
    );

    final meilleur = scores
        .take(3)
        .map((e) => e['texte'] as String)
        .join('\n\n');

    print('=== RAG: contexte sélectionné '
        '${meilleur.length} chars');

    // Limiter taille
    if (meilleur.length > 700) {
      return meilleur.substring(0, 700) + '...';
    }

    return meilleur;
  }

  // ===================================================
  // VIDER CACHE
  // ===================================================
  void viderCache() {
    _documentCache = null;
    print('=== RAG: cache vidé');
  }
}