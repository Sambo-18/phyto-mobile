import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// ─────────────────────────── DESIGN TOKENS ────────────────────────────
class _K {
  // Palette
  static const bg = Color(0xFFF0F5F2);
  static const surface = Colors.white;
  static const primary = Color(0xFF1B5E35);
  static const primaryLight = Color(0xFF2E8B57);
  static const accent = Color(0xFFB7E4C7);

  // Semantic
  static const inscription = Color(0xFF1565C0);
  static const inscriptionBg = Color(0xFFE3F2FD);
  static const analyse = Color(0xFF2E7D32);
  static const analyseBg = Color(0xFFE8F5E9);
  static const paiement = Color(0xFFE65100);
  static const paiementBg = Color(0xFFFFF3E0);

  // Text
  static const textDark = Color(0xFF0D2B1A);
  static const textMid = Color(0xFF4A6B55);
  static const textLight = Color(0xFF90A89A);

  // Misc
  static const divider = Color(0xFFDDE8E3);
  static const shadow = Color(0x14000000);
  static const radius = 20.0;
  static const cardRadius = 16.0;
}

class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _activities = [];
  bool _isLoading = true;
  String? _error;
  String? _token;

  String _filterType = 'tous';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  late TabController _tabController;

  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadActivities();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');

    if (_token == null) {
      setState(() {
        _error = 'Session expirée. Veuillez vous reconnecter.';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final usersResponse = await http.get(
        Uri.parse('$baseUrl/users'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      List<dynamic> users =
      usersResponse.statusCode == 200 ? jsonDecode(usersResponse.body) : [];

      final analysesResponse = await http.get(
        Uri.parse('$baseUrl/analyses'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      List<dynamic> analyses = analysesResponse.statusCode == 200
          ? jsonDecode(analysesResponse.body)
          : [];

      final paymentsResponse = await http.get(
        Uri.parse('$baseUrl/payments'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      List<dynamic> payments = paymentsResponse.statusCode == 200
          ? jsonDecode(paymentsResponse.body)
          : [];

      List<Map<String, dynamic>> activities = [];

      for (var user in users) {
        activities.add({
          'type': 'inscription',
          'date': user['createdAt'] ?? DateTime.now().toIso8601String(),
          'user': user,
          'details': 'Inscription de ${user['prenom']} ${user['nom']}',
        });
      }

      for (var analysis in analyses) {
        activities.add({
          'type': 'analyse',
          'date': analysis['createdAt'] ?? DateTime.now().toIso8601String(),
          'user': analysis['user'] ?? {'nom': 'Inconnu', 'prenom': ''},
          'details':
          'Analyse de ${analysis['plantName'] ?? 'plante'} : ${analysis['disease'] ?? 'aucune maladie'}',
          'plantName': analysis['plantName'],
          'disease': analysis['disease'],
        });
      }

      for (var payment in payments) {
        activities.add({
          'type': 'paiement',
          'date': payment['createdAt'] ?? DateTime.now().toIso8601String(),
          'user': payment['user'] ?? {'nom': 'Inconnu', 'prenom': ''},
          'details':
          'Paiement de ${payment['amount'] ?? 0} FCFA (${payment['plan'] ?? 'plan'})',
          'amount': payment['amount'],
          'plan': payment['plan'],
        });
      }

      activities.sort((a, b) => b['date'].compareTo(a['date']));

      setState(() {
        _activities = activities;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Erreur lors du chargement : $e';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _getFilteredActivities() {
    List<Map<String, dynamic>> filtered = _activities;

    if (_filterType != 'tous') {
      filtered = filtered.where((a) => a['type'] == _filterType).toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((a) {
        final user = a['user'] as Map<String, dynamic>?;
        final nom = (user?['nom'] ?? '').toLowerCase();
        final prenom = (user?['prenom'] ?? '').toLowerCase();
        final email = (user?['email'] ?? '').toLowerCase();
        final details = (a['details'] ?? '').toLowerCase();
        return nom.contains(query) ||
            prenom.contains(query) ||
            email.contains(query) ||
            details.contains(query);
      }).toList();
    }

    return filtered;
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('dd MMM yyyy · HH:mm', 'fr_FR').format(date);
    } catch (_) {
      return isoString;
    }
  }

  String _formatDateShort(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('dd MMM', 'fr_FR').format(date);
    } catch (_) {
      return '';
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'inscription':
        return Icons.person_add_rounded;
      case 'analyse':
        return Icons.biotech_rounded;
      case 'paiement':
        return Icons.receipt_long_rounded;
      default:
        return Icons.circle;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'inscription':
        return _K.inscription;
      case 'analyse':
        return _K.analyse;
      case 'paiement':
        return _K.paiement;
      default:
        return _K.textLight;
    }
  }

  Color _getTypeBg(String type) {
    switch (type) {
      case 'inscription':
        return _K.inscriptionBg;
      case 'analyse':
        return _K.analyseBg;
      case 'paiement':
        return _K.paiementBg;
      default:
        return _K.bg;
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'inscription':
        return 'Inscription';
      case 'analyse':
        return 'Analyse';
      case 'paiement':
        return 'Paiement';
      default:
        return type;
    }
  }

  // ── Compteurs pour les badges ──
  int _countByType(String type) =>
      _activities.where((a) => a['type'] == type).length;

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredActivities();

    return Scaffold(
      backgroundColor: _K.bg,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          _buildSliverAppBar(innerBoxIsScrolled),
        ],
        body: Column(
          children: [
            _buildSearchBar(),
            _buildSummaryRow(),
            Expanded(
              child: _isLoading
                  ? _buildLoading()
                  : _error != null
                  ? _buildError()
                  : filtered.isEmpty
                  ? _buildEmpty()
                  : _buildList(filtered),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  // ─────────────────────────── SLIVER APP BAR ───────────────────────────
  Widget _buildSliverAppBar(bool innerBoxIsScrolled) {
    return SliverAppBar(
      expandedHeight: 130,
      pinned: true,
      elevation: innerBoxIsScrolled ? 2 : 0,
      backgroundColor: _K.primary,
      surfaceTintColor: _K.primary,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 64),
        title: const Text(
          'Activités',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1B5E35), Color(0xFF2E8B57)],
                ),
              ),
            ),
            // Motif décoratif subtil
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            Positioned(
              right: 40,
              bottom: 20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
          ],
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: _buildTabBar(),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: _K.primary,
      child: TabBar(
        controller: _tabController,
        indicatorColor: _K.accent,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          letterSpacing: 0.2,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 13,
        ),
        tabs: [
          _buildTab('Tous', _activities.length),
          _buildTab('Inscriptions', _countByType('inscription')),
          _buildTab('Analyses', _countByType('analyse')),
          _buildTab('Paiements', _countByType('paiement')),
        ],
        onTap: (index) {
          setState(() {
            switch (index) {
              case 0:
                _filterType = 'tous';
                break;
              case 1:
                _filterType = 'inscription';
                break;
              case 2:
                _filterType = 'analyse';
                break;
              case 3:
                _filterType = 'paiement';
                break;
            }
          });
        },
      ),
    );
  }

  Tab _buildTab(String label, int count) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────── SEARCH BAR ───────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      color: _K.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(fontSize: 14, color: _K.textDark),
        decoration: InputDecoration(
          hintText: 'Rechercher par nom, email, détails…',
          hintStyle: const TextStyle(color: _K.textLight, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: _K.primaryLight, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
            onTap: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
            child: const Icon(Icons.close_rounded, color: _K.textLight, size: 18),
          )
              : null,
          filled: true,
          fillColor: _K.bg,
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(_K.radius),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(_K.radius),
            borderSide: const BorderSide(color: _K.primaryLight, width: 1.5),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────── SUMMARY ROW ──────────────────────────────
  Widget _buildSummaryRow() {
    if (_isLoading || _activities.isEmpty) return const SizedBox.shrink();

    final filtered = _getFilteredActivities();

    return Container(
      color: _K.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          const Icon(Icons.filter_list_rounded, size: 14, color: _K.textLight),
          const SizedBox(width: 6),
          Text(
            '${filtered.length} résultat${filtered.length > 1 ? 's' : ''}',
            style: const TextStyle(fontSize: 12, color: _K.textMid, fontWeight: FontWeight.w500),
          ),
          if (_searchQuery.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              'pour « $_searchQuery »',
              style: const TextStyle(fontSize: 12, color: _K.textLight),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────── LIST ─────────────────────────────────────
  Widget _buildList(List<Map<String, dynamic>> items) {
    // Grouper par date
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final activity in items) {
      final dateKey = _formatDateShort(activity['date'] as String);
      grouped.putIfAbsent(dateKey, () => []).add(activity);
    }

    final dateKeys = grouped.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: dateKeys.length,
      itemBuilder: (context, groupIndex) {
        final dateKey = dateKeys[groupIndex];
        final groupItems = grouped[dateKey]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête de groupe date
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8, left: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _K.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      dateKey,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _K.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(height: 1, color: _K.divider),
                  ),
                ],
              ),
            ),
            // Cards du groupe
            ...groupItems.map((activity) => _buildActivityCard(activity)),
          ],
        );
      },
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    final type = activity['type'] as String;
    final date = activity['date'] as String;
    final user = activity['user'] as Map<String, dynamic>?;
    final details = activity['details'] as String? ?? 'Détails indisponibles';
    final typeColor = _getTypeColor(type);
    final typeBg = _getTypeBg(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _K.surface,
        borderRadius: BorderRadius.circular(_K.cardRadius),
        boxShadow: const [
          BoxShadow(color: _K.shadow, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(_K.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(_K.cardRadius),
          splashColor: typeColor.withOpacity(0.06),
          highlightColor: typeColor.withOpacity(0.03),
          onTap: () {}, // extensible
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icône type
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: typeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_getTypeIcon(type), color: typeColor, size: 22),
                ),
                const SizedBox(width: 14),
                // Contenu principal
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Label type + heure
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _TypeChip(label: _getTypeLabel(type), color: typeColor, bg: typeBg),
                          Text(
                            _timeOnly(date),
                            style: const TextStyle(
                              fontSize: 11,
                              color: _K.textLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Détails
                      Text(
                        details,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _K.textDark,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Utilisateur
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded,
                              size: 13, color: _K.textLight),
                          const SizedBox(width: 4),
                          Text(
                            user != null
                                ? '${user['prenom'] ?? ''} ${user['nom'] ?? ''}'.trim()
                                : 'Utilisateur inconnu',
                            style: const TextStyle(fontSize: 12, color: _K.textMid),
                          ),
                          if (user?['email'] != null) ...[
                            const SizedBox(width: 6),
                            const Text('·', style: TextStyle(color: _K.textLight)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                user!['email'],
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11, color: _K.textLight),
                              ),
                            ),
                          ],
                        ],
                      ),
                      // Badge montant si paiement
                      if (type == 'paiement') ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE6F4EA),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: const Color(0xFF81C784), width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check_circle_rounded,
                                      size: 12, color: Color(0xFF2E7D32)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${activity['amount'] ?? 0} FCFA',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (activity['plan'] != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                '${activity['plan']}',
                                style: const TextStyle(
                                    fontSize: 11, color: _K.textLight),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _timeOnly(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('HH:mm').format(date);
    } catch (_) {
      return '';
    }
  }

  // ─────────────────────────── STATES ───────────────────────────────────
  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: _K.primaryLight,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Chargement des activités…',
            style: TextStyle(fontSize: 14, color: _K.textMid),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off_rounded,
                  size: 36, color: Colors.red.shade400),
            ),
            const SizedBox(height: 20),
            const Text(
              'Impossible de charger les données',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _K.textDark),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _K.textMid),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _loadActivities,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: _K.primary,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _K.accent.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.inbox_rounded,
                size: 40, color: _K.primaryLight),
          ),
          const SizedBox(height: 20),
          const Text(
            'Aucune activité trouvée',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _K.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Aucun résultat pour « $_searchQuery »'
                : 'Aucune activité à afficher pour ce filtre',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _K.textMid),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _loadActivities,
      icon: const Icon(Icons.refresh_rounded, size: 20),
      label: const Text(
        'Actualiser',
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      backgroundColor: _K.primary,
      foregroundColor: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
}

// ─────────────────────────── CHIP WIDGET ──────────────────────────────
class _TypeChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _TypeChip({required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}