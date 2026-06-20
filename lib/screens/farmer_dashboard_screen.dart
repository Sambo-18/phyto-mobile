import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FarmerDashboardScreen extends StatefulWidget {
  const FarmerDashboardScreen({super.key});

  @override
  State<FarmerDashboardScreen> createState() => _FarmerDashboardScreenState();
}

class _FarmerDashboardScreenState extends State<FarmerDashboardScreen> {
  int _selectedIndex = 0;

  // Météo
  String _temperature = "--";
  String _condition = "--";
  String _humidity = "--";
  String _vent = "--";
  String _ville = "Yaoundé";
  final TextEditingController _villeController = TextEditingController();
  bool _weatherLoading = false;
  String? _weatherError;

  // Recherche de maladies
  final TextEditingController _searchController = TextEditingController();
  bool _searchLoading = false;
  String? _searchError;
  List<dynamic> _searchResults = [];

  // Informations utilisateur
  String _userName = "Agriculteur";
  bool _userLoading = true;

  // Base URL du backend (identique à login)
  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _fetchWeather(_ville);
  }

  // Charger le nom de l'utilisateur depuis SharedPreferences
  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final nom = prefs.getString('nom') ?? '';
    final prenom = prefs.getString('prenom') ?? '';
    setState(() {
      if (nom.isNotEmpty || prenom.isNotEmpty) {
        _userName = "$prenom $nom".trim();
      } else {
        _userName = "Agriculteur";
      }
      _userLoading = false;
    });
  }

  // Appel API météo
  Future<void> _fetchWeather(String ville) async {
    setState(() {
      _weatherLoading = true;
      _weatherError = null;
    });
    try {
      final response = await http.get(Uri.parse('$baseUrl/meteo/${Uri.encodeComponent(ville)}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _temperature = data['température']?.toString() ?? '--';
          _condition = data['description'] ?? '--';
          _humidity = data['humidité']?.toString() ?? '--';
          _vent = data['vent']?.toString() ?? '--';
          _ville = data['ville'] ?? ville;
        });
      } else {
        throw Exception('Ville non trouvée');
      }
    } catch (e) {
      setState(() {
        _weatherError = e.toString().replaceFirst('Exception: ', '');
        _temperature = '--';
        _condition = '--';
        _humidity = '--';
        _vent = '--';
      });
    } finally {
      setState(() => _weatherLoading = false);
    }
  }

  // Appel API recherche de maladies
  Future<void> _searchDisease() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _searchLoading = true;
      _searchError = null;
      _searchResults = [];
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/maladies/search?nom=${Uri.encodeComponent(query)}'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        if (data.isEmpty) {
          setState(() => _searchError = "Aucun résultat trouvé");
        } else {
          setState(() => _searchResults = data);
        }
      } else {
        throw Exception('Erreur lors de la recherche');
      }
    } catch (e) {
      setState(() => _searchError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _searchLoading = false);
      _showSearchResultsDialog();
    }
  }

  // Afficher les résultats dans une boîte de dialogue
  void _showSearchResultsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Résultats de recherche'),
        content: _searchLoading
            ? const SizedBox(height: 50, child: Center(child: CircularProgressIndicator()))
            : _searchError != null
            ? Text(_searchError!, style: const TextStyle(color: Colors.red))
            : _searchResults.isEmpty
            ? const Text('Aucune maladie trouvée')
            : SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _searchResults.length,
            itemBuilder: (context, index) {
              final maladie = _searchResults[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(maladie['nom'] ?? 'Sans nom'),
                  subtitle: Text(
                    maladie['description'] ?? 'Pas de description',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.info_outline),
                  onTap: () {
                    // Afficher les détails complets
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(maladie['nom'] ?? 'Maladie'),
                        content: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                maladie['description'] ?? 'Aucune description',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 8),
                              if (maladie['traitement'] != null)
                                Text(
                                  'Traitement : ${maladie['traitement']}',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              if (maladie['cause'] != null)
                                Text('Cause : ${maladie['cause']}'),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Fermer'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  // Gestion du clic sur la barre de navigation
  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);

    switch (index) {
      case 0:
        Navigator.pushNamed(context, '/diagnosis');
        break;
      case 1:
        Navigator.pushNamed(context, '/history');
        break;
      case 2:
        Navigator.pushNamed(context, '/specialists');
        break;
      case 3:
        Navigator.pushNamed(context, '/payment');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWeatherCard(),
                    const SizedBox(height: 20),
                    _buildWelcomeSection(),
                    const SizedBox(height: 20),
                    _buildSearchSection(),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(child: _buildChatbotCard()),
                        const SizedBox(width: 16),
                        Expanded(child: _buildRecommendationsCard()),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  // ==================== HEADER ====================
  Widget _buildHeader() {
    return Container(
      color: const Color(0xFF1A4A2E),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          const Text(
            "PhytoDetect",
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          PopupMenuButton<String>(
            offset: const Offset(0, 40),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFC8E6D0), width: 0.5),
            ),
            // ✅ Modification : redirection vers la page de profil au lieu du SnackBar
            onSelected: (value) {
              if (value == "profile") {
                Navigator.pushNamed(context, '/profile');
              } else if (value == "logout") {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2D7A4A),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF4FA065), width: 0.5),
              ),
              child: const Icon(Icons.person_outline, color: Color(0xFFB8EDCB), size: 22),
            ),
            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: "profile",
                child: Row(
                  children: [
                    Icon(Icons.account_circle_outlined, color: Color(0xFF2D7A4A), size: 20),
                    SizedBox(width: 12),
                    Text("Mon profil", style: TextStyle(color: Color(0xFF1A4A2E))),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: "logout",
                child: Row(
                  children: [
                    Icon(Icons.logout_outlined, color: Color(0xFF2D7A4A), size: 20),
                    SizedBox(width: 12),
                    Text("Déconnexion", style: TextStyle(color: Color(0xFF1A4A2E))),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== MÉTÉO ====================
  Widget _buildWeatherCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF87CEEB), Color(0xFFB0E0E6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Météo aujourd'hui", style: TextStyle(color: Color(0xFF1A4A2E), fontSize: 12, fontWeight: FontWeight.w500)),
              GestureDetector(
                onTap: () => _showCityDialog(),
                child: const Icon(Icons.edit_location, color: Color(0xFF1A4A2E), size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_weatherLoading)
            const Center(child: CircularProgressIndicator(color: Color(0xFF1A4A2E)))
          else if (_weatherError != null)
            Text(_weatherError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12))
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_temperature, style: const TextStyle(color: Color(0xFF1A4A2E), fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(_condition, style: const TextStyle(color: Color(0xFF1A4A2E), fontSize: 14)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Icon(Icons.wb_sunny, color: Color(0xFF1A4A2E), size: 40),
                    const SizedBox(height: 8),
                    Text("Humidité : $_humidity%", style: const TextStyle(color: Color(0xFF1A4A2E), fontSize: 12)),
                    Text("Vent : $_vent m/s", style: const TextStyle(color: Color(0xFF1A4A2E), fontSize: 12)),
                  ],
                ),
              ],
            ),
          const SizedBox(height: 4),
          Text(_ville, style: const TextStyle(color: Color(0xFF1A4A2E), fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _showCityDialog() {
    _villeController.text = _ville;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer de ville'),
        content: TextField(
          controller: _villeController,
          decoration: const InputDecoration(hintText: 'Nom de la ville'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final newCity = _villeController.text.trim();
              if (newCity.isNotEmpty) {
                Navigator.pop(context);
                _fetchWeather(newCity);
              }
            },
            child: const Text('Rechercher'),
          ),
        ],
      ),
    );
  }

  // ==================== BIENVENUE ====================
  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _userLoading ? "Chargement..." : "Bonjour, $_userName !",
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A4A2E),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "Prêt à diagnostiquer vos cultures ?",
            style: TextStyle(fontSize: 14, color: Color(0xFF6A8F76)),
          ),
        ],
      ),
    );
  }

  // ==================== RECHERCHE DE MALADIES ====================
  Widget _buildSearchSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Rechercher une maladie",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1A4A2E)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "Ex: mildiou, rouille, tache brune...",
                  hintStyle: const TextStyle(color: Color(0xFF6A8F76), fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF2D7A4A), size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: Color(0xFFC8E6D0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: Color(0xFFC8E6D0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: Color(0xFF2D7A4A), width: 1.5),
                  ),
                ),
                onSubmitted: (_) => _searchDisease(),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _searchDisease,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A4A2E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
              child: const Text("Rechercher", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== CARTE CHATBOT ====================
  Widget _buildChatbotCard() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/chat'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC8E6D0), width: 1),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFE8F8EE), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.chat_bubble_outline, color: Color(0xFF2D7A4A), size: 28),
            ),
            const SizedBox(height: 12),
            const Text("Chatbot IA", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1A4A2E))),
            const SizedBox(height: 6),
            const Text(
              "Discutez avec notre intelligence artificielle pour obtenir des conseils instantanés.",
              style: TextStyle(fontSize: 12, color: Color(0xFF6A8F76), height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CARTE RECOMMANDATIONS ====================
  Widget _buildRecommendationsCard() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/recommendations'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC8E6D0), width: 1),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFE8F8EE), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.lightbulb_outline, color: Color(0xFF2D7A4A), size: 28),
            ),
            const SizedBox(height: 12),
            const Text("Vos recommandations", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1A4A2E))),
            const SizedBox(height: 6),
            const Text(
              "Conseils personnalisés par nos experts agricoles.",
              style: TextStyle(fontSize: 12, color: Color(0xFF6A8F76), height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== BOTTOM NAVIGATION BAR ====================
  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: _selectedIndex,
      onTap: _onItemTapped,
      selectedItemColor: const Color(0xFF1A4A2E),
      unselectedItemColor: const Color(0xFF6A8F76),
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
      unselectedLabelStyle: const TextStyle(fontSize: 12),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.camera_alt_outlined), activeIcon: Icon(Icons.camera_alt), label: "Diagnostiquer"),
        BottomNavigationBarItem(icon: Icon(Icons.analytics_outlined), activeIcon: Icon(Icons.analytics), label: "Rapports"),
        BottomNavigationBarItem(icon: Icon(Icons.medical_services_outlined), activeIcon: Icon(Icons.medical_services), label: "Spécialiste"),
        BottomNavigationBarItem(icon: Icon(Icons.subscriptions_outlined), activeIcon: Icon(Icons.subscriptions), label: "Abonnement"),
      ],
    );
  }
}