// lib/services/ia_service.dart

import 'package:flutter/services.dart';
import 'model_path.dart';

class IAService {

  static const _channel = MethodChannel(
    'com.example.flutter_application_1/llama',
  );

  bool _modeleCharge = false;

  // ===== CHARGER LE MODELE =====
  Future<bool> chargerModele() async {
    if (_modeleCharge) return true;

    try {
      final modelPath = await ModelPath.getPath();
      print('=== IA: chargement depuis $modelPath');

      final ok = await _channel.invokeMethod<bool>(
        'loadModel',
        {'modelPath': modelPath},
      );

      _modeleCharge = ok ?? false;
      print('=== IA: modele charge : $_modeleCharge');
      return _modeleCharge;

    } catch (e) {
      print('=== IA: erreur chargement : $e');
      _modeleCharge = false;
      return false;
    }
  }

  // ===== GENERER UNE REPONSE =====
  Future<String> genererReponse(
      String question,
      String contexteRAG,
      ) async {
    if (!_modeleCharge) {
      final ok = await chargerModele();
      if (!ok) return 'Modele indisponible.';
    }

    final q = question.trim();
    if (q.isEmpty) return 'Pose une question.';

    final ctx = _nettoyerContexte(contexteRAG);
    final ctxFiltre = _estPertinent(q, ctx) ? ctx : '';
    final prompt = _construirePrompt(q, ctxFiltre);

    print('=== IA: question: "$q"');
    print('=== IA: contexte brut: ${ctx.length} chars pertinent=${ctxFiltre.isNotEmpty}');
    if (ctxFiltre.isNotEmpty) print('=== IA: contexte envoyé:\n$ctxFiltre');
    print('=== IA: prompt: ${prompt.length} chars');

    try {
      final reponse = await _channel.invokeMethod<String>(
        'generateResponse',
        {'prompt': prompt, 'maxTokens': 80},
      ).timeout(
        const Duration(seconds: 600),
        onTimeout: () => 'La reponse prend trop de temps.',
      );

      final resultat = _nettoyerReponse(reponse ?? '');
      print('=== IA: reponse finale: "$resultat"');
      return resultat.isEmpty ? 'Je ne trouve pas dans le cours.' : resultat;

    } catch (e) {
      print('=== IA: erreur generation : $e');
      return 'Une erreur est survenue. Reessaie.';
    }
  }

  // Limite le contexte a 250 chars en preservant les listes completes.
  // Supprime les headers markdown (## Leçon X) pour coller au format du dataset de fine-tuning.
  String _nettoyerContexte(String ctx) {
    ctx = ctx.replaceAll(RegExp(r'^#{1,3}[^\n]*\n?', multiLine: true), '');
    ctx = ctx.replaceAll('\n\n', '\n').trim();
    const maxLen = 250;
    if (ctx.length <= maxLen) return ctx;

    final lignes = ctx.split('\n');
    final resultat = <String>[];
    int total = 0;
    bool dansListe = false;

    for (final l in lignes) {
      if (total + l.length + 1 > maxLen) {
        if (dansListe && (l.trim().startsWith('-') || l.trim().startsWith('•'))) {
          resultat.add(l);
        }
        break;
      }
      resultat.add(l);
      total += l.length + 1;
      dansListe = l.trim().startsWith('-') || l.trim().startsWith('•');
    }

    return resultat.join('\n').trim();
  }

  // Retourne true si au moins un mot significatif de la question apparait dans le contexte.
  // Ponctuation retirée avant le split (évite "plaine?" != "plaine").
  bool _estPertinent(String question, String ctx) {
    if (ctx.isEmpty) return false;
    const stopWords = {
      'les', 'des', 'une', 'dans', 'avec', 'pour', 'est', 'sur', 'par',
      'que', 'quoi', 'comment', 'quand', 'elle', 'ils', 'nous', 'vous',
      'aux', 'ces', 'ses', 'son', 'leur', 'leurs', 'faire', 'plus',
      'moins', 'tres', 'tout', 'tous', 'cest', 'cette', 'celui', 'cela',
    };
    final mots = question.toLowerCase()
        .replaceAll(RegExp(r"[?!.,;:\-\(\)''`]"), '')
        .split(RegExp(r'\s+'))
        .where((m) => m.length > 3 && !stopWords.contains(m))
        .toSet();
    if (mots.isEmpty) return true;
    final ctxLow = ctx.toLowerCase();
    return mots.any((m) => ctxLow.contains(m));
  }

  // ===== CONSTRUIRE LE PROMPT CHATML =====
  // Format IDENTIQUE au fine-tuning (finetune_smollm2_ce1.ipynb cellule 10).
  // Le modèle a appris à suivre ce SYSTEME exact — tout écart dégrade la qualité.
  static const String _systeme =
      'Tu es un assistant éducatif pour élèves de CE1 au Sénégal. '
      'Réponds en français, en une phrase courte et simple, '
      'en utilisant uniquement le cours fourni. '
      'Si la réponse n\'est pas dans le cours, dis que tu ne la trouves pas.';

  // Prompt utilisé quand le RAG ne trouve aucun cours correspondant.
  static const String _systemeHorsProgramme =
      'Tu es un assistant éducatif pour élèves de CE1 au Sénégal. '
      'Tu n\'as pas trouvé cette question dans les leçons disponibles. '
      'Réponds en français simple en une seule phrase courte : '
      'dis à l\'élève que tu n\'as pas la réponse dans tes leçons '
      'et qu\'il doit demander à son maître ou à sa maîtresse.';

  String _construirePrompt(String question, String contexte) {
    final ctx = contexte.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();

    if (ctx.isEmpty) {
      return '<|im_start|>system\n$_systemeHorsProgramme<|im_end|>\n'
          '<|im_start|>user\n$question<|im_end|>\n'
          '<|im_start|>assistant\n';
    }

    return '<|im_start|>system\n$_systeme<|im_end|>\n'
        '<|im_start|>user\nCours : $ctx\n$question<|im_end|>\n'
        '<|im_start|>assistant\n';
  }

  // ===== NETTOYER LA REPONSE =====
  String _nettoyerReponse(String reponse) {
    String r = reponse;

    r = r.replaceAll(RegExp(r'<\|im_\w+\|>.*', dotAll: true), '');

    final lignes = r.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lignes.isEmpty) return '';

    final premiere = lignes.first.trim();
    final estListe = premiere.startsWith('-') ||
                     premiere.startsWith('•') ||
                     RegExp(r'^\d+[\.\)]').hasMatch(premiere);

    if (estListe) {
      final items = <String>[];
      for (final l in lignes) {
        final t = l.trim();
        if (t.startsWith('-') || t.startsWith('•') || RegExp(r'^\d+[\.\)]').hasMatch(t)) {
          items.add(t);
        } else {
          break;
        }
      }
      r = items.join('\n');
    } else {
      // Premiere phrase uniquement — le modele génère parfois plusieurs phrases
      // sur une seule ligne sans \n ; on coupe au premier ". " ou "? " ou "! ".
      final match = RegExp(r'[.!?]\s').firstMatch(premiere);
      if (match != null) {
        r = premiere.substring(0, match.start + 1);
      } else {
        r = premiere;
      }
    }

    if (r.startsWith('"') && r.endsWith('"')) r = r.substring(1, r.length - 1);

    r = r.replaceAll(RegExp(r'^#+\s*', multiLine: true), '');
    r = r.replaceAll(RegExp(r'\*+'), '');
    r = r.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    r = r.trim();

    return r;
  }

  // ===== LIBERER LE MODELE =====
  Future<void> libererModele() async {
    try {
      await _channel.invokeMethod('freeModel');
      _modeleCharge = false;
      print('=== IA: modele libere');
    } catch (e) {
      print('=== IA: erreur liberation : $e');
    }
  }

  bool get modeleCharge => _modeleCharge;
}
