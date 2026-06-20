import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'user_management_screen.dart';
import 'activity_history_screen.dart'; // ✅ Import de la page historique des activités

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<dynamic> _searchResults = [];
  bool _searchLoading = false;
  String? _searchError;

  List<dynamic> _pendingSpecialists = [];
  bool _loadingSpecialists = true;
  String? _specialistsError;

  // Statistiques simulées (à remplacer par API)
  int _totalUsers = 13;
  int _newImages = 12;
  int _alerts = 5;
  int _totalAnalyses = 200;
  int _newUsers = 80;
  double _iaPrecision = 95;

  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _loadPendingSpecialists();
    _loadStats();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    // Ici vous appellerez votre API pour récupérer les vraies stats
    setState(() {});
  }

  Future<void> _loadPendingSpecialists() async {
    setState(() {
      _loadingSpecialists = true;
      _specialistsError = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.get(
        Uri.parse('$baseUrl/users/specialistes/pending'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() => _pendingSpecialists = data);
      } else {
        throw Exception('Erreur chargement spécialistes');
      }
    } catch (e) {
      setState(() => _specialistsError = e.toString());
    } finally {
      setState(() => _loadingSpecialists = false);
    }
  }

  Future<void> _searchUsers() async {
    if (_searchQuery.trim().isEmpty) return;
    setState(() {
      _searchLoading = true;
      _searchError = null;
      _searchResults = [];
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.get(
        Uri.parse('$baseUrl/users/search?query=${Uri.encodeComponent(_searchQuery)}'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() => _searchResults = data);
      } else {
        throw Exception('Erreur recherche');
      }
    } catch (e) {
      setState(() => _searchError = e.toString());
    } finally {
      setState(() => _searchLoading = false);
    }
  }

  Future<void> _approveSpecialist(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.put(
        Uri.parse('$baseUrl/users/specialistes/$id/approve'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        setState(() => _pendingSpecialists.removeWhere((s) => s['_id'] == id));
        _showSnack('Spécialiste validé');
      } else {
        throw Exception('Erreur validation');
      }
    } catch (e) {
      _showSnack('Erreur : $e', isError: true);
    }
  }

  Future<void> _rejectSpecialist(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.delete(
        Uri.parse('$baseUrl/users/specialistes/$id/reject'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        setState(() => _pendingSpecialists.removeWhere((s) => s['_id'] == id));
        _showSnack('Spécialiste rejeté');
      } else {
        throw Exception('Erreur rejet');
      }
    } catch (e) {
      _showSnack('Erreur : $e', isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : const Color(0xFF2E7D50),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showDiplomaDialog(String? diplomaPath) {
    if (diplomaPath == null) {
      _showSnack('Aucun diplôme fourni', isError: true);
      return;
    }
    String imageUrl = diplomaPath.startsWith('http')
        ? diplomaPath
        : '$baseUrl/${diplomaPath.replaceFirst('uploads/', '')}';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Diplôme du spécialiste'),
        content: SizedBox(
          width: 300,
          height: 300,
          child: Image.network(imageUrl, fit: BoxFit.contain, errorBuilder: (_, __, ___) =>
          const Center(child: Text('Image non disponible'))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A4A2E),
        title: const Text('Administration', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildHeaderSection(),
            const SizedBox(height: 20),
            _buildStatCards(),
            const SizedBox(height: 20),
            _buildStatCircles(),
            const SizedBox(height: 24),
            _buildAdminActions(),
            const SizedBox(height: 24),
            _buildValidationSpecialists(),
          ],
        ),
      ),
    );
  }

  // ---------- Section recherche utilisateur ----------
  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('ADMINISTRATEUR', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A4A2E))),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => _searchQuery = v,
                  decoration: InputDecoration(
                    hintText: 'Rechercher un utilisateur...',
                    hintStyle: const TextStyle(color: Color(0xFF6A8F76)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    suffixIcon: IconButton(
                      icon: _searchLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.search),
                      onPressed: _searchUsers,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_searchError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_searchError!, style: const TextStyle(color: Colors.red)),
            ),
          if (_searchResults.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 20,
                  columns: const [
                    DataColumn(label: Text('Nom', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Prénom', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Email', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Rôle', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                  rows: _searchResults.map((u) => DataRow(cells: [
                    DataCell(Text(u['nom'] ?? '')),
                    DataCell(Text(u['prenom'] ?? '')),
                    DataCell(Text(u['email'] ?? '')),
                    DataCell(Text((u['role'] ?? '').toString().toUpperCase())),
                  ])).toList(),
                ),
              ),
            ),
          if (_searchQuery.isNotEmpty && _searchResults.isEmpty && !_searchLoading)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Aucun utilisateur trouvé', style: TextStyle(color: Color(0xFF6A8F76))),
            ),
        ],
      ),
    );
  }

  // ---------- Cartes de statistiques clés ----------
  Widget _buildStatCards() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Indicateurs clés', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A4A2E))),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _infoCard('Total analyses', '$_totalAnalyses', Icons.analytics, const Color(0xFF4F46E5)),
              _infoCard('Nouveaux utilisateurs', '+$_newUsers', Icons.person_add, const Color(0xFF22C55E)),
              _infoCard('Précision IA', '$_iaPrecision%', Icons.speed, const Color(0xFFF97316)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: (MediaQuery.of(context).size.width - 56) / 3,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: color),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // ---------- Cercles statistiques ----------
  Widget _buildStatCircles() {
    final stats = [
      {'title': 'Utilisateurs', 'value': _totalUsers, 'color': const Color(0xFF3B82F6), 'icon': Icons.shield},
      {'title': 'Nouvelles images', 'value': _newImages, 'color': const Color(0xFF22C55E), 'icon': Icons.auto_awesome},
      {'title': 'Alertes', 'value': _alerts, 'color': const Color(0xFFEF4444), 'icon': Icons.warning},
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Statistiques générales', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A4A2E))),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: stats.map((s) {
              return Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: s['color'] as Color,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(s['icon'] as IconData, color: Colors.white, size: 24),
                        const SizedBox(height: 4),
                        Text('${s['value']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(s['title'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ---------- Actions admin (modifiée avec navigation) ----------
  Widget _buildAdminActions() {
    final actions = [
      {
        'title': 'Gérer les utilisateurs',
        'description': 'Ajouter, modifier ou désactiver les comptes',
        'icon': Icons.people,
        'color': const Color(0xFF3B82F6),
        'route': const UserManagementScreen(), // ✅ Page de destination
      },
      {
        'title': 'Activités récentes',
        'description': 'Voir les dernières actions et analyses',
        'icon': Icons.history,
        'color': const Color(0xFFF97316),
        'route': const ActivityHistoryScreen(), // ✅ Page d'historique des activités
      },
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Actions possibles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A4A2E))),
          const SizedBox(height: 16),
          Row(
            children: actions.map((a) {
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (a['route'] != null) {
                      // ✅ Redirection vers la page correspondante
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => a['route'] as Widget),
                      );
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFC8E6D0)),
                    ),
                    child: Column(
                      children: [
                        Icon(a['icon'] as IconData, size: 32, color: a['color'] as Color),
                        const SizedBox(height: 8),
                        Text(a['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(a['description'] as String, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF6A8F76))),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ---------- Validation spécialistes ----------
  Widget _buildValidationSpecialists() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Validation des spécialistes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A4A2E))),
          const SizedBox(height: 16),
          if (_loadingSpecialists)
            const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D50)))
          else if (_specialistsError != null)
            Center(child: Text(_specialistsError!, style: const TextStyle(color: Colors.red)))
          else if (_pendingSpecialists.isEmpty)
              const Center(child: Text('Aucune demande en attente', style: TextStyle(color: Color(0xFF6A8F76))))
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pendingSpecialists.length,
                itemBuilder: (ctx, idx) {
                  final s = _pendingSpecialists[idx];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFC8E6D0)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${s['nom'] ?? ''} ${s['prenom'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  const SizedBox(height: 4),
                                  Text(s['email'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  const SizedBox(height: 4),
                                  if (s['diplome'] != null)
                                    GestureDetector(
                                      onTap: () => _showDiplomaDialog(s['diplome']),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.picture_as_pdf, size: 14, color: Colors.blue),
                                          const SizedBox(width: 4),
                                          const Text('Voir le diplôme', style: TextStyle(fontSize: 12, color: Colors.blue, decoration: TextDecoration.underline)),
                                        ],
                                      ),
                                    )
                                  else
                                    const Text('Aucun diplôme fourni', style: TextStyle(fontSize: 12, color: Colors.orange)),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _approveSpecialist(s['_id']),
                                  icon: const Icon(Icons.check, size: 16),
                                  label: const Text('Valider'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2E7D50),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: () => _rejectSpecialist(s['_id']),
                                  icon: const Icon(Icons.close, size: 16),
                                  label: const Text('Rejeter'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}