// lib/screens/chat_screen.dart

import 'package:flutter/material.dart';
import '../models/eleve.dart';
import '../models/message_chat.dart';
import '../services/ia_service.dart';
import '../rag/rag_service.dart';
import '../database/database_helper.dart';
import '../services/model_path.dart';
import 'benchmark_screen.dart';

class ChatScreen extends StatefulWidget {
  final Eleve   eleve;
  final String? titreCours;

  const ChatScreen({
    super.key,
    required this.eleve,
    this.titreCours,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with TickerProviderStateMixin {

  final _iaService          = IAService();
  final _ragService         = RagService();
  final db                  = DatabaseHelper.instance;
  final _questionController = TextEditingController();
  final _scrollController   = ScrollController();

  List<Map<String, dynamic>> _messages     = [];
  bool                       _enChargement = false;
  bool                       _modeleCharge = false;

  late AnimationController _dotsController;

  // ===== PALETTE DESIGN =====
  static const _vert        = Color(0xFF2E7D32);
  static const _vertClair   = Color(0xFFE8F5E9);
  static const _fondPage    = Color(0xFFF5F7FA);
  static const _vertGradient1 = Color(0xFF1B5E20);
  static const _vertGradient2 = Color(0xFF2E7D32);

  // ===== NORMALISATION =====
  String _normaliser(String texte) {
    return texte
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[^a-z\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String? _salutationReponse(String question) {
    final normalise = _normaliser(question);
    const bonjourMots = {
      'bonjour', 'bonjoir', 'bonjur', 'bonjor',
      'bonsoire', 'salut', 'coucou',
    };
    const bonsoirMots = {
      'bonsoir', 'bonsoire', 'bonsoirr',
    };
    if (bonjourMots.any((m) =>
        normalise == m || normalise.startsWith('$m '))) return 'Bonjour';
    if (bonsoirMots.any((m) =>
        normalise == m || normalise.startsWith('$m '))) return 'Bonsoir';
    return null;
  }

  // ===== CYCLE DE VIE =====
  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync   : this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
    _initialiser();
  }

  @override
  void dispose() {
    _dotsController.dispose();
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ===== INITIALISATION =====
  Future<void> _initialiser() async {
    _ajouterMessageIA(
      'Bonjour ${widget.eleve.nom} ! '
      'Je suis ton assistant éducatif. '
      'Pose-moi une question sur tes cours.',
    );

    setState(() => _enChargement = true);
    final ok = await _iaService.chargerModele();
    setState(() {
      _modeleCharge = ok;
      _enChargement = false;
    });

    if (!ok) {
      _ajouterMessageIA(
        'Le modèle IA n\'est pas disponible. '
        'Vérifie que le modèle est bien téléchargé.',
      );
    }

    await _chargerHistorique();
  }

  // ===== HISTORIQUE =====
  Future<void> _chargerHistorique() async {
    final chats = await db.getMessagesChatParEleve(
      widget.eleve.id,
    );
    final derniers = chats.take(10).toList();
    for (final chat in derniers.reversed) {
      setState(() {
        _messages.insert(1, {
          'role' : 'user',
          'texte': chat.question,
          'heure': DateTime.parse(chat.date),
        });
        _messages.insert(2, {
          'role'   : 'ia',
          'texte'  : chat.reponse,
          'heure'  : DateTime.parse(chat.date),
          'latence': chat.latence,
          'ram'    : chat.ram,
          'cpu'    : chat.cpu,
        });
      });
    }
  }

  // ===== ENVOYER QUESTION =====
  Future<void> _envoyerQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) return;

    // Salutation
    final salutation = _salutationReponse(question);
    if (salutation != null) {
      _ajouterMessageUser(question);
      final reply =
        '$salutation ${widget.eleve.nom} ! '
        'Je suis ton assistant éducatif. '
        'Pose-moi une question sur tes cours.';
      _ajouterMessageIA(reply);
      try {
        await _sauvegarderMessage(question, reply, 0);
      } catch (_) {}
      return;
    }

    if (!_modeleCharge) {
      setState(() => _enChargement = true);
      final ok = await _iaService.chargerModele();
      setState(() {
        _modeleCharge = ok;
        _enChargement = false;
      });
      if (!ok) {
        _ajouterMessageIA(
          'Le modèle IA n\'est pas disponible.'
        );
        return;
      }
    }

    if (_enChargement) return;

    _ajouterMessageUser(question);
    _questionController.clear();
    setState(() => _enChargement = true);

    try {
      final debut = DateTime.now();

      // RAG sur document unique
      final contexte = await _ragService.construireContexteRAG(
        question,
      );

      // Question hors programme : répondre sans LLM
      if (contexte == RagService.horsProgamme || contexte.isEmpty) {
        _ajouterMessageIA(
          'Je n\'ai pas trouvé cette leçon dans tes cours.\n'
          'Demande à ton maître ou à ta maîtresse !',
        );
        setState(() => _enChargement = false);
        return;
      }

      // Mesures performances
      final ramAvant     = MessageChat.ramActuelleMo();
      final jiffiesAvant = MessageChat.cpuJiffies();

      final reponse  = await _iaService.genererReponse(
        question, contexte
      );
      final dureeMs  = DateTime.now()
        .difference(debut).inMilliseconds;

      final ramApres     = MessageChat.ramActuelleMo();
      final jiffiesApres = MessageChat.cpuJiffies();
      final ram          = (ramAvant + ramApres) / 2;
      final cpu          = MessageChat.calculerCpu(
        jiffiesAvant, jiffiesApres, dureeMs
      );
      final latence      = dureeMs / 1000.0;

      _ajouterMessageIA(
        reponse,
        latence: latence,
        ram    : ram,
        cpu    : cpu,
      );

      if (_estReponseValide(reponse)) {
        await _sauvegarderMessage(
          question, reponse, latence,
          ram: ram, cpu: cpu,
        );
      }

    } catch (e) {
      _ajouterMessageIA(
        'Désolé, une erreur est survenue. Réessaie.'
      );
      print('Erreur : $e');
    } finally {
      setState(() => _enChargement = false);
    }
  }

  bool _estReponseValide(String reponse) {
    final r = reponse.trim();
    if (r.isEmpty) return false;
    const messagesErreur = [
      'Désolé, une erreur',
      'Modèle indisponible',
      'Question trop longue',
    ];
    for (final m in messagesErreur) {
      if (r.startsWith(m)) return false;
    }
    return true;
  }

  // ===== SAUVEGARDER =====
  Future<void> _sauvegarderMessage(
    String question,
    String reponse,
    double latence, {
    double ram = 0,
    double cpu = 0,
  }) async {
    // Récupérer version du modèle
    final versionModele = await ModelPath.getNomFichier();

    final msg = MessageChat(
      question: question,
      reponse : reponse,
      latence : latence,
      ram     : ram,
      cpu     : cpu,
      eleveId : widget.eleve.id,
      versionModele : versionModele,
    );
    await db.insererMessageChat(msg);
  }

  void _nouveauChat() {
    setState(() {
      _messages.clear();
      _ajouterMessageIA(
        'Nouvelle conversation. '
        'Comment puis-je t\'aider ?'
      );
    });
  }

  Future<void> _viderHistorique() async {
    final confirmer = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title  : const Text('Vider l\'historique'),
        content: const Text(
          'Supprimer tout l\'historique ?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child    : const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor : Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmer == true) {
      final eleveId = widget.eleve.id;
      final db = DatabaseHelper.instance;
      await db.supprimerHistoriqueChat(eleveId);
      setState(() {
        _messages.clear();
        _ajouterMessageIA(
          'Historique supprimé. '
          'Comment puis-je t\'aider ?'
        );
      });
    }
  }

  void _ajouterMessageUser(String texte) {
    setState(() => _messages.add({
      'role' : 'user',
      'texte': texte,
      'heure': DateTime.now(),
    }));
    _defiler();
  }

  void _ajouterMessageIA(
    String texte, {
    double? latence,
    double? ram,
    double? cpu,
  }) {
    setState(() => _messages.add({
      'role'   : 'ia',
      'texte'  : texte,
      'heure'  : DateTime.now(),
      'latence': latence,
      'ram'    : ram,
      'cpu'    : cpu,
    }));
    _defiler();
  }

  void _defiler() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve   : Curves.easeOut,
        );
      }
    });
  }

  // ===== BUILD =====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fondPage,
      appBar: _buildAppBar(),
      body  : Column(
        children: [
          Expanded(child: _listeMessages()),
          if (_enChargement) _typingIndicator(),
          _zoneSaisie(),
        ],
      ),
    );
  }

  // ===== APP BAR =====
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_vertGradient1, _vertGradient2],
            begin : Alignment.topLeft,
            end   : Alignment.bottomRight,
          ),
        ),
      ),
      elevation : 0,
      iconTheme : const IconThemeData(color: Colors.white),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width     : 36,
            height    : 36,
            decoration: BoxDecoration(
              color       : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.psychology,
              color: Colors.white,
              size : 20,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Assistant IA',
                style: TextStyle(
                  color     : Colors.white,
                  fontSize  : 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                widget.titreCours ?? widget.eleve.nom,
                style: TextStyle(
                  color   : Colors.white.withOpacity(0.8),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // Statut modèle
        Container(
          width     : 10,
          height    : 10,
          margin    : const EdgeInsets.only(right: 4, top: 20),
          decoration: BoxDecoration(
            color: _modeleCharge
              ? const Color(0xFF69F0AE)
              : Colors.redAccent,
            shape: BoxShape.circle,
          ),
        ),
        // Benchmark
        Container(
          margin: const EdgeInsets.only(right: 4),
          child: IconButton(
            icon: Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.bar_chart,
                color: Colors.white,
                size : 18,
              ),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BenchmarkScreen(
                  eleve: widget.eleve,
                ),
              ),
            ),
          ),
        ),
        // Nouveau chat
        Container(
          margin: const EdgeInsets.only(right: 4),
          child: IconButton(
            icon: Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.edit_outlined,
                color: Colors.white,
                size : 18,
              ),
            ),
            onPressed: _nouveauChat,
          ),
        ),
        // Vider historique
        Container(
          margin: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: Container(
              width     : 32,
              height    : 32,
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.delete_outline,
                color: Colors.white,
                size : 18,
              ),
            ),
            onPressed: _viderHistorique,
          ),
        ),
      ],
    );
  }

  // ===== LISTE MESSAGES =====
  Widget _listeMessages() {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width     : 80,
              height    : 80,
              decoration: BoxDecoration(
                color       : _vertClair,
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
              'Pose ta première question !',
              style: TextStyle(
                fontSize  : 16,
                fontWeight: FontWeight.bold,
                color     : Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Je suis là pour t\'aider à apprendre',
              style: TextStyle(
                fontSize: 13,
                color   : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller : _scrollController,
      padding    : const EdgeInsets.symmetric(
        horizontal: 14,
        vertical  : 16,
      ),
      itemCount  : _messages.length,
      itemBuilder: (ctx, index) {
        final msg = _messages[index];
        return msg['role'] == 'user'
            ? _bulleUser(msg)
            : _bulleIA(msg);
      },
    );
  }

  // ===== BULLE UTILISATEUR =====
  Widget _bulleUser(Map<String, dynamic> msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, left: 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical  : 12,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_vertGradient1, _vert],
                begin : Alignment.topLeft,
                end   : Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft    : Radius.circular(18),
                topRight   : Radius.circular(4),
                bottomLeft : Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: Text(
              msg['texte'],
              style: const TextStyle(
                color   : Colors.white,
                fontSize: 14,
                height  : 1.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formaterHeure(msg['heure']),
            style: TextStyle(
              fontSize: 10,
              color   : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  // ===== BULLE IA =====
  Widget _bulleIA(Map<String, dynamic> msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, right: 60),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width     : 36,
            height    : 36,
            margin    : const EdgeInsets.only(right: 8, top: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_vertGradient1, _vert],
                begin : Alignment.topLeft,
                end   : Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.psychology,
              color: Colors.white,
              size : 20,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 4),
                  child: Text(
                    'Assistant IA',
                    style: TextStyle(
                      fontSize  : 11,
                      fontWeight: FontWeight.bold,
                      color     : _vert,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical  : 12,
                  ),
                  decoration: BoxDecoration(
                    color       : Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft    : Radius.circular(4),
                      topRight   : Radius.circular(18),
                      bottomLeft : Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color     : Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset    : const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    msg['texte'],
                    style: const TextStyle(
                      color   : Color(0xFF333333),
                      fontSize: 14,
                      height  : 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                // Métriques performances
                Wrap(
                  spacing: 8,
                  children: [
                    Text(
                      _formaterHeure(msg['heure']),
                      style: TextStyle(
                        fontSize: 10,
                        color   : Colors.grey.shade400,
                      ),
                    ),
                    if (msg['latence'] != null)
                      _badge(
                        '⏱ ${(msg['latence'] as double).toStringAsFixed(1)}s',
                        const Color(0xFF2E7D32),
                        const Color(0xFFE8F5E9),
                      ),
                    if ((msg['ram'] as double? ?? 0) > 0)
                      _badge(
                        '💾 ${(msg['ram'] as double).toStringAsFixed(0)} Mo',
                        const Color(0xFFE65100),
                        const Color(0xFFFFF3E0),
                      ),
                    if ((msg['cpu'] as double? ?? 0) > 0)
                      _badge(
                        '🔧 ${(msg['cpu'] as double).toStringAsFixed(0)}%',
                        const Color(0xFF6A1B9A),
                        const Color(0xFFF3E5F5),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== BADGE MÉTRIQUE =====
  Widget _badge(String texte, Color couleur, Color bg) {
    return Container(
      padding   : const EdgeInsets.symmetric(
        horizontal: 8, vertical: 3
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

  // ===== TYPING INDICATOR =====
  Widget _typingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(
        left  : 14,
        right : 70,
        bottom: 8,
      ),
      child: Row(
        children: [
          Container(
            width     : 36,
            height    : 36,
            margin    : const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_vertGradient1, _vert],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.psychology,
              color: Colors.white,
              size : 20,
            ),
          ),
          Container(
            padding   : const EdgeInsets.symmetric(
              horizontal: 16,
              vertical  : 14,
            ),
            decoration: BoxDecoration(
              color       : Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft    : Radius.circular(4),
                topRight   : Radius.circular(18),
                bottomLeft : Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              boxShadow: [
                BoxShadow(
                  color     : Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset    : const Offset(0, 2),
                ),
              ],
            ),
            child: AnimatedBuilder(
              animation: _dotsController,
              builder: (_, __) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children    : List.generate(3, (i) {
                    final delay   = i / 3;
                    final val     = ((_dotsController.value - delay)
                        .clamp(0.0, 1.0) * 2 * 3.14159).abs();
                    final opacity = 0.3 + 0.7 *
                      ((1 + val.clamp(0.0, 1.0)) / 2);
                    return Container(
                      width : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 3
                      ),
                      decoration: BoxDecoration(
                        color : _vert.withOpacity(opacity),
                        shape : BoxShape.circle,
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===== ZONE SAISIE =====
  Widget _zoneSaisie() {
    return Container(
      padding   : const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color       : _fondPage,
                    borderRadius: BorderRadius.circular(24),
                    border      : Border.all(
                      color: _enChargement
                        ? Colors.grey.shade200
                        : const Color(0xFFC8E6C9),
                      width: 1,
                    ),
                  ),
                  child: TextField(
                    controller     : _questionController,
                    enabled        : !_enChargement,
                    maxLines       : 4,
                    minLines       : 1,
                    textInputAction: TextInputAction.send,
                    onSubmitted    : (_) => _envoyerQuestion(),
                    style          : const TextStyle(
                      fontSize: 14,
                      color   : Color(0xFF333333),
                    ),
                    decoration: InputDecoration(
                      hintText: _modeleCharge
                        ? 'Pose ta question...'
                        : 'Chargement du modèle...',
                      hintStyle: TextStyle(
                        color   : Colors.grey.shade400,
                        fontSize: 14,
                      ),
                      border        : InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical  : 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _enChargement ? null : _envoyerQuestion,
                child: AnimatedContainer(
                  duration  : const Duration(milliseconds: 200),
                  width     : 48,
                  height    : 48,
                  decoration: BoxDecoration(
                    gradient: _enChargement
                      ? null
                      : const LinearGradient(
                          colors: [_vertGradient1, _vert],
                          begin : Alignment.topLeft,
                          end   : Alignment.bottomRight,
                        ),
                    color       : _enChargement
                      ? Colors.grey.shade200 : null,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow   : _enChargement ? [] : [
                      BoxShadow(
                        color     : _vert.withOpacity(0.4),
                        blurRadius: 8,
                        offset    : const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size : 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'L\'IA peut faire des erreurs — vérifie avec ton enseignant.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color   : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  String _formaterHeure(DateTime heure) {
    return '${heure.hour.toString().padLeft(2, '0')}:'
        '${heure.minute.toString().padLeft(2, '0')}';
  }
}