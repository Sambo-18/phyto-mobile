import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:network_info_plus/network_info_plus.dart';

class SpecialistDashboardScreen extends StatefulWidget {
  const SpecialistDashboardScreen({super.key});

  @override
  State<SpecialistDashboardScreen> createState() =>
      _SpecialistDashboardScreenState();
}

// ─── Modèle interne pour les filtres ─────────────────────────────────────────
class _FilterItem {
  final String value;
  final String label;
  final Color color;
  const _FilterItem(this.value, this.label, this.color);
}

class _SpecialistDashboardScreenState
    extends State<SpecialistDashboardScreen> with TickerProviderStateMixin {

  // ─── État global ──────────────────────────────────────────────────────────
  List<dynamic> _consultations = [];
  bool _loading = true;
  String? _error;
  String _filterStatus = 'en_attente';
  String? _specialistId;
  String? _token;

  int _enAttente = 0;
  int _traitees = 0;
  int _agriculteurs = 0;

  String? _expandedId;

  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _submitting = {};

  // ─── Palette ──────────────────────────────────────────────────────────────
  static const Color _forestDark   = Color(0xFF0D2B1A);
  static const Color _forestMid    = Color(0xFF1A4A2E);
  static const Color _forestAccent = Color(0xFF2E7D50);
  static const Color _forestLight  = Color(0xFFE8F5ED);
  static const Color _amber        = Color(0xFFD4A843);
  static const Color _sky          = Color(0xFF87CEEB);
  static const Color _textDark     = Color(0xFF1A3A24);
  static const Color _textLight    = Color(0xFF6A8F76);
  static const Color _bg           = Color(0xFFF0F4F2);

  // ─── Filtres ──────────────────────────────────────────────────────────────
  static final List<_FilterItem> _filters = [
    _FilterItem('en_attente', 'En attente', _amber),
    _FilterItem('traite',     'Traitées',   _forestAccent),
    _FilterItem('tous',       'Toutes',     _sky),
  ];

  // ─── URL dynamique ────────────────────────────────────────────────────────
  String? _serverIp;

  Future<String> _resolveBaseUrl() async {
    if (_serverIp != null) return 'http://$_serverIp:5000/api';

    if (kIsWeb) {
      _serverIp = 'localhost';
    } else if (Platform.isAndroid) {
      try {
        final testResponse = await http
            .get(Uri.parse('http://10.5.48.204:5000/api/health'))
            .timeout(const Duration(seconds: 2));
        if (testResponse.statusCode < 500) {
          _serverIp = '10.0.2.2';
          return 'http://$_serverIp:5000/api';
        }
      } catch (_) {}
      final gateway = await NetworkInfo().getWifiGatewayIP();
      _serverIp = gateway ?? '10.0.2.2';
    } else if (Platform.isIOS) {
      try {
        final testResponse = await http
            .get(Uri.parse('http://127.0.0.1:5000/api/health'))
            .timeout(const Duration(seconds: 2));
        if (testResponse.statusCode < 500) {
          _serverIp = '127.0.0.1';
          return 'http://$_serverIp:5000/api';
        }
      } catch (_) {}
      final gateway = await NetworkInfo().getWifiGatewayIP();
      _serverIp = gateway ?? '127.0.0.1';
    } else {
      _serverIp = 'localhost';
    }
    return 'http://$_serverIp:5000/api';
  }

  // ─── Lifecycle ────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) c.dispose();
    super.dispose();
  }

  // ─── Données ──────────────────────────────────────────────────────────────
  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final token  = prefs.getString('token');
    if (userId != null && token != null) {
      setState(() { _specialistId = userId; _token = token; });
      await _loadConsultations();
    } else {
      setState(() {
        _loading = false;
        _error   = 'Session expirée. Veuillez vous reconnecter.';
      });
    }
  }

  Future<void> _loadConsultations() async {
    if (_specialistId == null || _token == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final url = await _resolveBaseUrl();
      final response = await http.get(
        Uri.parse('$url/consultations/specialist/$_specialistId'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      if (response.statusCode == 200) {
        final data         = jsonDecode(response.body);
        final List<dynamic> list = data['data'] ?? [];
        for (final c in list) {
          final id = c['_id'] as String;
          if (!_controllers.containsKey(id)) {
            _controllers[id] =
                TextEditingController(text: c['recommandation'] ?? '');
          }
        }
        setState(() {
          _consultations = list;
          _enAttente     = list.where((c) => c['statut'] == 'en_attente').length;
          _traitees      = list.where((c) => c['statut'] == 'traite').length;
          _agriculteurs  = list
              .map((c) => '${c["expediteur"]["nom"]} ${c["expediteur"]["prenom"]}')
              .toSet()
              .length;
        });
      } else {
        throw Exception('Erreur lors du chargement des consultations');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  // ✅ Méthode corrigée : envoie d’abord la recommandation (POST), puis met à jour la consultation (PUT)
  Future<void> _traiterConsultation(String consultationId) async {
    final recommandation = _controllers[consultationId]?.text.trim() ?? '';
    if (recommandation.isEmpty) {
      _showSnack('Veuillez rédiger une recommandation avant d\'envoyer.',
          isError: true);
      return;
    }
    setState(() => _submitting[consultationId] = true);
    try {
      final url = await _resolveBaseUrl();

      // 1️⃣ Créer la recommandation dans la collection dédiée
      final recResponse = await http.post(
        Uri.parse('$url/recommendations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'consultationId': consultationId,
          'message': recommandation,
        }),
      );
      if (recResponse.statusCode != 201) {
        throw Exception('Erreur lors de la création de la recommandation');
      }

      // 2️⃣ Mettre à jour la consultation (statut, recommandation, dateTraitement)
      final updateResponse = await http.put(
        Uri.parse('$url/consultations/$consultationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'statut':         'traite',
          'recommandation': recommandation,
          'dateTraitement': DateTime.now().toIso8601String(),
        }),
      );
      if (updateResponse.statusCode != 200) {
        throw Exception('Erreur lors de la mise à jour de la consultation');
      }

      setState(() => _expandedId = null);
      await _loadConsultations();
      _showSnack('Recommandation envoyée avec succès !');
    } catch (e) {
      _showSnack('Erreur : $e', isError: true);
    } finally {
      setState(() => _submitting[consultationId] = false);
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────
  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(message,
                    style: const TextStyle(fontSize: 14))),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade700 : _forestAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin:   const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (_) {
      return isoString;
    }
  }

  List<dynamic> _getFilteredConsultations() {
    if (_filterStatus == 'tous') return _consultations;
    return _consultations
        .where((c) => c['statut'] == _filterStatus)
        .toList();
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('assets/images/agronome.webp'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.35),
            BlendMode.darken,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo.jpeg',
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'PhytoDetect',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _headerIconBtn(
                          Icons.refresh_rounded, _loadConsultations),
                      const SizedBox(width: 8),
                      _headerIconBtn(
                          Icons.notifications_none_rounded, null,
                          badge: _enAttente),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Tableau de bord',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Gérez vos consultations agricoles',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _statPill('En attente', _enAttente,
                      Icons.schedule_rounded, _amber),
                  const SizedBox(width: 10),
                  _statPill('Traitées', _traitees,
                      Icons.check_circle_rounded, _forestAccent),
                  const SizedBox(width: 10),
                  _statPill('Agriculteurs', _agriculteurs,
                      Icons.people_alt_rounded, _sky),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerIconBtn(IconData icon, VoidCallback? onTap,
      {int badge = 0}) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          if (badge > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  color: _amber,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    badge > 9 ? '9+' : '$badge',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statPill(
      String label, int value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Body ─────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    if (_error != null) return _buildErrorState();
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: _forestAccent));
    }
    final filtered = _getFilteredConsultations();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
      children: [
        _buildFilterBar(),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          _buildEmptyState()
        else
          ...filtered
              .map((c) => _buildConsultationTile(c))
              .toList(),
      ],
    );
  }

  // ─── Barre de filtres ─────────────────────────────────────────────────────
  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: _filters.map((f) {
          final isSelected = _filterStatus == f.value;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _filterStatus = f.value;
                _expandedId   = null;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? f.color.withOpacity(0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  f.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isSelected ? f.color : _textLight,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Tile consultation (accordéon) ────────────────────────────────────────
  Widget _buildConsultationTile(Map<String, dynamic> consultation) {
    final id          = consultation['_id'] as String;
    final isPending   = consultation['statut'] == 'en_attente';
    final isExpanded  = _expandedId == id;
    final isSubmitting = _submitting[id] ?? false;

    if (!_controllers.containsKey(id)) {
      _controllers[id] = TextEditingController(
          text: consultation['recommandation'] ?? '');
    }
    final controller = _controllers[id]!;

    final statusColor = isPending ? _amber : _forestAccent;
    final statusLabel = isPending ? 'En attente' : 'Traitée';
    final statusIcon  =
    isPending ? Icons.hourglass_top_rounded : Icons.verified_rounded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isExpanded
              ? statusColor.withOpacity(0.4)
              : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isExpanded
                ? statusColor.withOpacity(0.1)
                : Colors.black.withOpacity(0.05),
            blurRadius: isExpanded ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── En-tête cliquable ──
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(
                    () => _expandedId = isExpanded ? null : id),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.assignment_rounded,
                        color: statusColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          consultation['objet'] ?? 'Sans objet',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                                Icons.person_outline_rounded,
                                size: 13,
                                color: _textLight),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${consultation['expediteur']['prenom']}'
                                    ' ${consultation['expediteur']['nom']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: _textLight),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: _textLight),
                            const SizedBox(width: 4),
                            Text(
                              _formatDate(consultation['dateEnvoi']),
                              style: const TextStyle(
                                  fontSize: 12, color: _textLight),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon,
                                size: 12, color: statusColor),
                            const SizedBox(width: 4),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration:
                        const Duration(milliseconds: 250),
                        child: Icon(
                          Icons.expand_more_rounded,
                          color: isExpanded
                              ? statusColor
                              : _textLight,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // ── Panneau déroulant ──
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild:
            const SizedBox(width: double.infinity),
            secondChild: _buildExpandedPanel(
              consultation: consultation,
              isPending: isPending,
              controller: controller,
              isSubmitting: isSubmitting,
              statusColor: statusColor,
              consultationId: id,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Panneau déroulé ──────────────────────────────────────────────────────
  Widget _buildExpandedPanel({
    required Map<String, dynamic> consultation,
    required bool isPending,
    required TextEditingController controller,
    required bool isSubmitting,
    required Color statusColor,
    required String consultationId,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Séparateur dégradé
          Container(
            height: 1,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  statusColor.withOpacity(0.3),
                  Colors.transparent
                ],
              ),
            ),
          ),
          // Description
          _sectionLabel('Description de la demande',
              Icons.description_outlined),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              consultation['contenu'] ??
                  'Aucune description fournie.',
              style: const TextStyle(
                  fontSize: 14,
                  color: _textDark,
                  height: 1.6),
            ),
          ),
          const SizedBox(height: 16),
          // Recommandation
          if (isPending) ...[
            _sectionLabel(
                'Votre recommandation', Icons.edit_note_rounded),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              maxLines: 5,
              minLines: 3,
              style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: _textDark),
              decoration: InputDecoration(
                hintText:
                'Rédigez votre recommandation professionnelle ici…',
                hintStyle:
                const TextStyle(color: _textLight),
                filled: true,
                fillColor: _bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                      color: statusColor.withOpacity(0.5),
                      width: 1.5),
                ),
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () =>
                    _traiterConsultation(consultationId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _forestAccent,
                  disabledBackgroundColor:
                  _forestAccent.withOpacity(0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(14)),
                ),
                child: isSubmitting
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Row(
                  mainAxisAlignment:
                  MainAxisAlignment.center,
                  children: [
                    Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Envoyer la recommandation',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            _sectionLabel(
              'Recommandation envoyée',
              Icons.check_circle_outline_rounded,
              color: _forestAccent,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _forestLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: _forestAccent.withOpacity(0.25)),
              ),
              child: Text(
                consultation['recommandation'] ??
                    'Aucune recommandation enregistrée.',
                style: const TextStyle(
                    fontSize: 14,
                    color: _forestMid,
                    height: 1.6),
              ),
            ),
            if (consultation['dateTraitement'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded,
                      size: 13, color: _textLight),
                  const SizedBox(width: 4),
                  Text(
                    'Traité le '
                        '${_formatDate(consultation['dateTraitement'])}',
                    style: const TextStyle(
                        fontSize: 12, color: _textLight),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, IconData icon,
      {Color? color}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color ?? _forestAccent),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color ?? _forestMid,
          ),
        ),
      ],
    );
  }

  // ─── États vide / erreur ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
                color: _forestLight, shape: BoxShape.circle),
            child: const Icon(Icons.inbox_rounded,
                size: 40, color: _forestAccent),
          ),
          const SizedBox(height: 20),
          const Text(
            'Aucune consultation',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _forestDark),
          ),
          const SizedBox(height: 8),
          Text(
            _filterStatus == 'en_attente'
                ? 'Toutes vos demandes ont été traitées.'
                : 'Aucune consultation dans cette catégorie.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 14, color: _textLight),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                  color: _forestLight, shape: BoxShape.circle),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 36, color: _forestAccent),
            ),
            const SizedBox(height: 20),
            const Text(
              'Erreur de chargement',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _forestDark),
            ),
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: _textLight, fontSize: 13)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadUserData,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _forestAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── FAB ──────────────────────────────────────────────────────────────────
  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: () => Navigator.pushNamed(context, '/chat'),
      backgroundColor: _forestAccent,
      elevation: 4,
      icon: const Icon(Icons.chat_bubble_rounded,
          color: Colors.white),
      label: const Text('Chat',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600)),
    );
  }
}