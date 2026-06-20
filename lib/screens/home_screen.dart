import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color darkGreen = Color(0xFF1A4A2E);
  static const Color midGreen = Color(0xFF2D7A4A);
  static const Color lightGreen = Color(0xFF3DE87A);
  static const Color paleGreen = Color(0xFFE8F8EE);
  static const Color borderGreen = Color(0xFFC8E6D0);
  static const Color textDark = Color(0xFF1A3A24);
  static const Color textMuted = Color(0xFF6A8F76);
  static const Color bgPage = Color(0xFFF4F8F1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPage,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildHero(),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStats(),
                          const SizedBox(height: 18),
                          _sectionLabel('Fonctionnalités clés'),
                          const SizedBox(height: 12),
                          _buildScanCard(),
                          const SizedBox(height: 10),
                          _buildFeatureGrid(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HEADER avec image de fond ────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('assets/images/home.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.4),
            BlendMode.darken,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/logo.jpeg',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('PhytoDetect',
                  style: TextStyle(
                      color: Color(0xFFE8F5E2),
                      fontSize: 17,
                      fontWeight: FontWeight.w500)),
              Text('IA Agricole Intelligente',
                  style: TextStyle(color: Color(0xFF7DBFA8), fontSize: 9, letterSpacing: 0.5)),
            ],
          ),
          const Spacer(),
          PopupMenuButton<String>(
            offset: const Offset(0, 40),
            color: const Color(0xFF1E3A28),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF3B6B4A), width: 0.5),
            ),
            onSelected: (String value) {
              if (value == 'login') {
                Navigator.pushNamed(context, '/login');
              } else if (value == 'register') {
                Navigator.pushNamed(context, '/register');
              }
            },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF2D6B3E),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF4FA065), width: 0.5),
              ),
              child: const Icon(Icons.person_outline, color: Color(0xFFB8EDCB), size: 17),
            ),
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'login',
                child: Row(
                  children: [
                    Icon(Icons.login, color: Color(0xFF7DBF8A), size: 15),
                    SizedBox(width: 9),
                    Text('Connexion', style: TextStyle(color: Color(0xFFC8E8C4), fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'register',
                child: Row(
                  children: [
                    Icon(Icons.person_add_outlined, color: Color(0xFF7DBF8A), size: 15),
                    SizedBox(width: 9),
                    Text('Inscription', style: TextStyle(color: Color(0xFFC8E8C4), fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── HERO avec image de fond (même image pour la continuité) ──
  Widget _buildHero() {
    return Container(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('assets/images/home.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.4),
            BlendMode.darken,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: Opacity(
              opacity: 0.18,
              child: Icon(Icons.park, size: 110, color: Colors.white),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.2), width: 0.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.memory, color: Color(0xFF7EF09A), size: 12),
                    SizedBox(width: 6),
                    Text("Propulsé par l'IA",
                        style: TextStyle(color: Color(0xFFB8EDCB), fontSize: 11, letterSpacing: 0.5)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, height: 1.4),
                  children: [
                    TextSpan(text: "L'IA au service d'une agriculture\n", style: TextStyle(color: Color(0xFFF0FDF4))),
                    TextSpan(text: 'plus intelligente', style: TextStyle(color: Color(0xFF7EF09A))),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Détectez les maladies des plantes, consultez des experts et obtenez des conseils agricoles instantanés.",
                style: TextStyle(color: Color(0xFFA7D9B5), fontSize: 13, height: 1.6),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _showSnack('Commencer'),
                    icon: const Icon(Icons.eco, size: 14, color: Color(0xFF0F2D1A)),
                    label: const Text('Commencer',
                        style: TextStyle(color: Color(0xFF0F2D1A), fontSize: 13, fontWeight: FontWeight.w500)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: lightGreen,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () => _showSnack('Explorer'),
                    child: const Text('Explorer',
                        style: TextStyle(color: Color(0xFFB8EDCB), fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0x4DFFFFFF), width: 0.5),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── STATS ──────────────────────────────────────────────────────
  Widget _buildStats() {
    final stats = [
      {'num': '98%', 'lbl': 'Précision\nde détection'},
      {'num': '50+', 'lbl': 'Maladies\nidentifiées'},
      {'num': '12k', 'lbl': 'Agriculteurs\nactifs'},
    ];
    return Row(
      children: stats.map((s) {
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: s == stats.last ? 0 : 8),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderGreen, width: 0.5),
            ),
            child: Column(
              children: [
                Text(s['num']!,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: darkGreen)),
                const SizedBox(height: 2),
                Text(s['lbl']!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10, color: textMuted, height: 1.3)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── LABEL SECTION ──────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(text.toUpperCase(),
        style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF4A7A5A),
            letterSpacing: 1,
            fontWeight: FontWeight.w500));
  }

  // ── CARTE DÉTECTION PAR IMAGE ──────────────────────────────────
  Widget _buildScanCard() {
    return GestureDetector(
      onTap: () => _showSnack('Détection par image'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderGreen, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.camera_alt_outlined, color: midGreen, size: 26),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Détection par image',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textDark)),
                  SizedBox(height: 4),
                  Text('Photographiez votre plante pour identifier instantanément toute maladie.',
                      style: TextStyle(fontSize: 12, color: textMuted, height: 1.5)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: midGreen, size: 20),
          ],
        ),
      ),
    );
  }

  // ── GRILLE 2 CARTES ────────────────────────────────────────────
  Widget _buildFeatureGrid() {
    return Row(
      children: [
        Expanded(child: _miniCard(
          icon: Icons.medical_services_outlined,
          iconColor: midGreen,
          bgColor: paleGreen,
          title: 'Consulter un spécialiste',
          subtitle: 'Experts agricoles disponibles 24h/24',
          dark: false,
          onTap: () => _showSnack('Consulter un spécialiste'),
        )),
        const SizedBox(width: 10),
        Expanded(child: _miniCard(
          icon: Icons.smart_toy_outlined,
          iconColor: const Color(0xFF7EF09A),
          bgColor: Colors.white.withOpacity(0.12),
          title: 'Coach IA agricole',
          subtitle: 'Réponses instantanées à vos questions',
          dark: true,
          onTap: () => _showSnack('Coach IA agricole'),
        )),
      ],
    );
  }

  Widget _miniCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required bool dark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: dark ? darkGreen : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: dark ? darkGreen : borderGreen, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 10),
            Text(title,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: dark ? const Color(0xFFE8F5E2) : textDark,
                    height: 1.3)),
            const SizedBox(height: 3),
            Text(subtitle,
                style: TextStyle(
                    fontSize: 11,
                    color: dark ? const Color(0xFF7DBFA8) : textMuted,
                    height: 1.4)),
          ],
        ),
      ),
    );
  }

  void _showSnack(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(label),
        backgroundColor: midGreen,
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}