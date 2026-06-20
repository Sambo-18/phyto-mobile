import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:async';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Palette (inchangée)
  static const Color _forestDeep = Color(0xFF0F2D1A);
  static const Color _forestMid = Color(0xFF1C4D2C);
  static const Color _forestAccent = Color(0xFF2E7D50);
  static const Color _leafLight = Color(0xFF4CAF72);
  static const Color _goldAccent = Color(0xFFD4A843);
  static const Color _ivoryBg = Color(0xFFF7F9F5);
  static const Color _ivoryCard = Color(0xFFFFFFFF);
  static const Color _subtleGreen = Color(0xFFEBF4EE);
  static const Color _borderGreen = Color(0xFFD0E8D8);
  static const Color _textDark = Color(0xFF0F2D1A);
  static const Color _textMuted = Color(0xFF6B8F78);

  // Variables backend
  String? userId;
  List<Conversation> _conversations = [];
  String? _activeConvId;
  List<Message> _messages = [];
  bool _isTyping = false;
  bool _loadingConversations = false;
  String? _error;

  // Appel vocal
  stt.SpeechToText _speech = stt.SpeechToText();
  FlutterTts _flutterTts = FlutterTts();
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _ttsEnabled = true;
  String? _partialText;
  Timer? _silenceTimer;
  bool _voiceCallActive = false;
  String _voiceCallPhase = "idle"; // idle, listening, thinking, speaking

  String get baseUrl {
    // Pour Android émulateur : 10.0.2.2 ; pour web localhost
    const bool isAndroid = bool.fromEnvironment('dart.library.io') && !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    _initUser();
    _initTts();
  }

  Future<void> _initUser() async {
    final prefs = await SharedPreferences.getInstance();
    final storedUserId = prefs.getString('userId');
    if (storedUserId != null) {
      setState(() => userId = storedUserId);
      await fetchConversations();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez vous connecter pour utiliser le chat.')),
        );
      }
    }
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("fr-FR");
    await _flutterTts.setSpeechRate(1.0);
    await _flutterTts.setPitch(1.0);
    _flutterTts.setCompletionHandler(() {
      setState(() => _isSpeaking = false);
    });
    _flutterTts.setErrorHandler((msg) {
      setState(() => _isSpeaking = false);
    });
  }

  // ========== API ==========
  Future<void> fetchConversations() async {
    if (userId == null) return;
    setState(() => _loadingConversations = true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/conversations?userId=$userId'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> convs = data['data'] ?? [];
        setState(() {
          _conversations = convs.map((c) => Conversation.fromJson(c)).toList();
        });
      }
    } catch (e) {
      print('Erreur fetchConversations: $e');
    } finally {
      setState(() => _loadingConversations = false);
    }
  }

  Future<void> createNewConversation() async {
    if (userId == null) return;
    setState(() => _error = null);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/conversations'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': userId}),
      );
      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final Conversation newConv = Conversation.fromJson(data['data']);
        setState(() {
          _conversations.insert(0, newConv);
          _activeConvId = newConv.id;
          _messages = [];
        });
        await fetchConversations();
      } else {
        setState(() => _error = "Erreur création conversation");
      }
    } catch (e) {
      setState(() => _error = "Erreur réseau");
    }
  }

  Future<void> selectConversation(String convId) async {
    if (userId == null) return;
    setState(() {
      _activeConvId = convId;
      _messages = [];
      _error = null;
      _isTyping = false;
    });
    try {
      final response = await http.get(Uri.parse('$baseUrl/conversations/$convId?userId=$userId'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> msgs = data['data']['messages'] ?? [];
        setState(() {
          _messages = msgs.map((m) => Message.fromJson(m)).toList();
        });
      } else {
        setState(() => _error = "Impossible de charger la conversation");
      }
    } catch (e) {
      setState(() => _error = "Erreur réseau");
    }
  }

  Future<void> sendMessage(String content) async {
    if (_activeConvId == null || userId == null || content.trim().isEmpty) return;
    setState(() {
      _isTyping = true;
      _error = null;
    });
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/conversations/$_activeConvId/messages'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': userId, 'content': content}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> newMsgs = data['data']['messages'] ?? [];
        final String? newTitle = data['data']['title'];
        setState(() {
          _messages = newMsgs.map((m) => Message.fromJson(m)).toList();
          if (newTitle != null) {
            final index = _conversations.indexWhere((c) => c.id == _activeConvId);
            if (index != -1) _conversations[index].title = newTitle;
          }
          fetchConversations();
        });
      } else {
        setState(() => _error = "Erreur envoi message");
      }
    } catch (e) {
      setState(() => _error = "Erreur réseau");
    } finally {
      setState(() => _isTyping = false);
    }
  }

  // ========== Appel vocal ==========
  Future<void> startVoiceCall() async {
    setState(() {
      _voiceCallActive = true;
      _voiceCallPhase = "listening";
    });
    await _startListening();
  }

  Future<void> _startListening() async {
    bool available = await _speech.initialize(
      onStatus: (status) => print('STT status: $status'),
      onError: (error) => print('STT error: $error'),
    );
    if (!available) {
      setState(() {
        _voiceCallActive = false;
        _voiceCallPhase = "idle";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reconnaissance vocale non disponible')),
      );
      return;
    }
    _speech.listen(
      onResult: (result) {
        setState(() => _partialText = result.recognizedWords);
        _silenceTimer?.cancel();
        _silenceTimer = Timer(const Duration(seconds: 2), () {
          if (_speech.isListening) _stopListeningAndProcess();
        });
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      localeId: "fr_FR",
    );
    setState(() => _isListening = true);
  }

  Future<void> _stopListeningAndProcess() async {
    if (_speech.isListening) await _speech.stop();
    setState(() => _isListening = false);
    _silenceTimer?.cancel();
    String userText = _partialText ?? "";
    setState(() => _partialText = null);
    if (userText.isNotEmpty) {
      await _processVoiceInput(userText);
    } else {
      setState(() {
        _voiceCallPhase = "idle";
        _voiceCallActive = false;
      });
    }
  }

  Future<void> _processVoiceInput(String userText) async {
    setState(() {
      _voiceCallPhase = "thinking";
      _error = null;
    });
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/coach-agricole'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'question': userText}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String answer = data['answer'] ?? "Je n'ai pas de réponse.";
        if (_activeConvId != null && userId != null) {
          await http.post(
            Uri.parse('$baseUrl/conversations/$_activeConvId/messages'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'userId': userId, 'content': userText}),
          );
          await selectConversation(_activeConvId!);
        }
        await _speakAnswer(answer);
      } else {
        await _speakAnswer("Désolé, le serveur n'a pas répondu.");
      }
    } catch (e) {
      await _speakAnswer("Erreur de connexion. Veuillez réessayer.");
    }
  }

  Future<void> _speakAnswer(String text) async {
    if (_ttsEnabled) {
      setState(() {
        _voiceCallPhase = "speaking";
        _isSpeaking = true;
      });
      await _flutterTts.speak(text);
      // Attendre la fin de la parole (le callback gère le setState)
      await Future.delayed(const Duration(seconds: 2)); // léger délai pour éviter la reprise trop rapide
      setState(() => _isSpeaking = false);
    }
    setState(() => _voiceCallPhase = "listening");
    await _startListening();
  }

  void stopVoiceCall() {
    if (_speech.isListening) _speech.stop();
    _flutterTts.stop();
    setState(() {
      _voiceCallActive = false;
      _voiceCallPhase = "idle";
      _isListening = false;
      _isSpeaking = false;
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _textController.dispose();
    _speech.stop();
    _flutterTts.stop();
    _silenceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ivoryBg,
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: _voiceCallActive ? _buildVoiceCallOverlay() : FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            _buildHeroHeader(),
            Expanded(child: _buildChatBody()),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  // ========== UI ==========
  Widget _buildVoiceCallOverlay() {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                color: _forestAccent,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: _leafLight.withOpacity(0.6), blurRadius: 30, spreadRadius: 5)],
              ),
              child: _voiceCallPhase == 'listening'
                  ? const Icon(Icons.mic, size: 60, color: Colors.white)
                  : _voiceCallPhase == 'thinking'
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Icon(Icons.volume_up, size: 60, color: Colors.white),
            ),
            const SizedBox(height: 40),
            Text(
              _voiceCallPhase == 'listening' ? "Je vous écoute..." :
              _voiceCallPhase == 'thinking' ? "Réflexion en cours..." :
              _voiceCallPhase == 'speaking' ? "PhytoCoach parle" : "Appel vocal",
              style: const TextStyle(color: Colors.white, fontSize: 20),
            ),
            const SizedBox(height: 20),
            if (_partialText != null)
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                child: Text(_partialText!, style: const TextStyle(color: Colors.white, fontSize: 16)),
              ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: stopVoiceCall,
              icon: const Icon(Icons.call_end),
              label: const Text("Raccrocher"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _forestDeep,
      foregroundColor: Colors.white,
      elevation: 0,
      titleSpacing: 0,
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu_rounded, size: 22),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Row(
        children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: _goldAccent, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          const Text('PHYTOCOACH', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 3.5, color: Colors.white)),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: _forestMid, borderRadius: BorderRadius.circular(6)),
          child: const Row(
            children: [
              Icon(Icons.circle, size: 7, color: _leafLight),
              SizedBox(width: 5),
              Text('En ligne', style: TextStyle(fontSize: 11, color: _leafLight, letterSpacing: 0.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      width: 290,
      child: Container(
        color: _forestDeep,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 28),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF1C4D2C), width: 1))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(color: _forestMid, borderRadius: BorderRadius.circular(12), border: Border.all(color: _goldAccent.withOpacity(0.4), width: 1)),
                    child: const Icon(Icons.eco_rounded, color: _goldAccent, size: 24),
                  ),
                  const SizedBox(height: 16),
                  const Text('Phytocoach', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Assistant agricole intelligent', style: TextStyle(color: Color(0xFF7EB892), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildDrawerAction(icon: Icons.add_rounded, label: 'Nouvelle conversation', isHighlighted: true, onTap: () async {
              await createNewConversation();
              Navigator.pop(context);
            }),
            _buildDrawerAction(icon: Icons.call_rounded, label: 'Appel vocal', onTap: () {
              Navigator.pop(context);
              startVoiceCall();
            }),
            const Spacer(),
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: _forestMid, borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.verified_outlined, color: _goldAccent, size: 18),
                  SizedBox(width: 10),
                  Expanded(child: Text('Agriculture tropicale certifiée', style: TextStyle(color: Color(0xFF7EB892), fontSize: 11))),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerAction({required IconData icon, required String label, bool isHighlighted = false, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isHighlighted ? _forestMid : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isHighlighted ? Border.all(color: _leafLight.withOpacity(0.25), width: 1) : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isHighlighted ? _leafLight : const Color(0xFF7EB892)),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.w400, color: isHighlighted ? Colors.white : const Color(0xFFB0CDBA))),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: const BoxDecoration(color: _ivoryCard, border: Border(bottom: BorderSide(color: _borderGreen, width: 1))),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _goldAccent.withOpacity(0.5), width: 1.5)),
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: _subtleGreen, shape: BoxShape.circle),
                  child: const Icon(Icons.eco_rounded, color: _forestAccent, size: 26),
                ),
              ),
              Positioned(
                bottom: 2, right: 2,
                child: Container(width: 11, height: 11, decoration: BoxDecoration(color: _leafLight, shape: BoxShape.circle, border: Border.all(color: _ivoryCard, width: 2))),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Phytocoach IA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _textDark)),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _subtleGreen, borderRadius: BorderRadius.circular(4), border: Border.all(color: _borderGreen)),
                  child: const Text('Expert agricole tropical', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: _forestAccent)),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: startVoiceCall,
            child: Container(width: 42, height: 42, decoration: BoxDecoration(color: _forestDeep, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.call_rounded, color: Colors.white, size: 18)),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBody() {
    if (userId == null) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.warning_amber_rounded, size: 48, color: _textMuted),
        const SizedBox(height: 16),
        const Text('Veuillez vous connecter pour utiliser le chat', style: TextStyle(color: _textDark)),
        ElevatedButton(onPressed: () => Navigator.pushReplacementNamed(context, '/login'), child: const Text('Se connecter')),
      ]));
    }
    if (_loadingConversations) return const Center(child: CircularProgressIndicator());
    if (_activeConvId == null) {
      return _buildWelcomeBody();
    } else {
      return Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return _buildMessageBubble(msg);
              },
            ),
          ),
          if (_isTyping) const Padding(
            padding: EdgeInsets.all(8.0),
            child: Row(children: [TypingDots()]),
          ),
          if (_error != null) Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
        ],
      );
    }
  }

  Widget _buildMessageBubble(Message msg) {
    final isUser = msg.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser ? _forestAccent : _ivoryCard,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
            bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
          ),
          border: Border.all(color: _borderGreen),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(msg.content, style: TextStyle(color: isUser ? Colors.white : _textDark, fontSize: 14)),
            const SizedBox(height: 4),
            Text(_formatTime(msg.createdAt), style: TextStyle(fontSize: 10, color: isUser ? Colors.white70 : _textMuted)),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) => '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  Widget _buildWelcomeBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          RichText(
            text: const TextSpan(
              children: [
                TextSpan(text: 'Bonjour,\n', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w300, color: _textDark, height: 1.2)),
                TextSpan(text: 'comment puis-je vous aider ?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w400, color: _textMuted, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Row(children: [Container(width: 28, height: 1.5, color: _goldAccent), const SizedBox(width: 8), const Text('CHOISISSEZ UN MODE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _textMuted, letterSpacing: 2))]),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _buildModeCard(icon: Icons.chat_bubble_outline_rounded, title: 'Chat texte', subtitle: 'Posez vos questions par écrit', onTap: createNewConversation)),
              const SizedBox(width: 14),
              Expanded(child: _buildModeCard(icon: Icons.graphic_eq_rounded, title: 'Appel vocal', subtitle: 'Parlez directement à l\'assistant', onTap: startVoiceCall)),
            ],
          ),
          const SizedBox(height: 28),
          Row(children: [Container(width: 28, height: 1.5, color: _goldAccent), const SizedBox(width: 8), const Text('SUJETS FRÉQUENTS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _textMuted, letterSpacing: 2))]),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10, runSpacing: 10,
            children: ['🌿 Maladies des cultures', '💧 Irrigation', '🌾 Fertilisation', '🐛 Ravageurs', '🌦️ Météo agricole']
                .map((label) => _buildChip(label)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildModeCard({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _ivoryCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borderGreen, width: 1),
          boxShadow: [BoxShadow(color: const Color(0xFF0F2D1A).withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: _subtleGreen, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: _forestAccent, size: 20)),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textDark)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: _textMuted, height: 1.4)),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label) {
    return GestureDetector(
      onTap: () {
        if (_activeConvId == null) {
          createNewConversation().then((_) => sendMessage(label));
        } else {
          sendMessage(label);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: _ivoryCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: _borderGreen, width: 1)),
        child: Text(label, style: const TextStyle(fontSize: 12, color: _textDark)),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      decoration: const BoxDecoration(color: _ivoryCard, border: Border(top: BorderSide(color: _borderGreen, width: 1))),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(color: _ivoryBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: _borderGreen, width: 1.2)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: IconButton(
                    icon: const Icon(Icons.graphic_eq_rounded, color: _textMuted, size: 20),
                    onPressed: startVoiceCall,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    maxLines: 4,
                    minLines: 1,
                    style: const TextStyle(fontSize: 14, color: _textDark),
                    decoration: const InputDecoration(hintText: 'Posez votre question agricole…', hintStyle: TextStyle(fontSize: 13, color: _textMuted), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6, bottom: 6),
                  child: GestureDetector(
                    onTap: () {
                      if (_textController.text.trim().isNotEmpty) {
                        if (_activeConvId == null) {
                          createNewConversation().then((_) {
                            sendMessage(_textController.text.trim());
                            _textController.clear();
                          });
                        } else {
                          sendMessage(_textController.text.trim());
                          _textController.clear();
                        }
                      }
                    },
                    child: Container(width: 36, height: 36, decoration: BoxDecoration(color: _forestDeep, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('Phytocoach peut faire des erreurs. Vérifiez les informations importantes.', style: TextStyle(fontSize: 10, color: _textMuted), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ========== Models ==========
class Conversation {
  final String id;
  String title;
  final DateTime lastMessageAt;
  final int messageCount;

  Conversation({required this.id, required this.title, required this.lastMessageAt, required this.messageCount});

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['_id'],
      title: json['title'] ?? 'Nouvelle conversation',
      lastMessageAt: DateTime.parse(json['lastMessageAt'] ?? DateTime.now().toIso8601String()),
      messageCount: json['messageCount'] ?? 0,
    );
  }
}

class Message {
  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  Message({required this.id, required this.role, required this.content, required this.createdAt});

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['_id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      role: json['role'],
      content: json['content'],
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class TypingDots extends StatelessWidget {
  const TypingDots({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _dot(), const SizedBox(width: 4), _dot(delay: 200), const SizedBox(width: 4), _dot(delay: 400),
      ]),
    );
  }
  Widget _dot({int delay = 0}) => AnimatedOpacity(
    opacity: 1.0,
    duration: const Duration(milliseconds: 400),
    child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: _ChatScreenState._leafLight, shape: BoxShape.circle)),
  );
}