import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = false; // pas de chargement réseau
  bool _isEditing = false;
  String? _error;
  String? _userId;
  String? _token;

  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _loadUserDataFromPrefs();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Chargement depuis SharedPreferences (pas d'appel API)
  Future<void> _loadUserDataFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('userId');
    _token = prefs.getString('token');

    setState(() {
      _nomController.text = prefs.getString('nom') ?? '';
      _prenomController.text = prefs.getString('prenom') ?? '';
      _emailController.text = prefs.getString('email') ?? '';
    });

    if (_userId == null || _token == null) {
      setState(() {
        _error = 'Session expirée. Veuillez vous reconnecter.';
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_nomController.text.trim().isEmpty ||
        _prenomController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty) {
      _showSnack('Tous les champs sont obligatoires', isError: true);
      return;
    }

    if (_passwordController.text.isNotEmpty &&
        _passwordController.text != _confirmPasswordController.text) {
      _showSnack('Les mots de passe ne correspondent pas', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    // 1️⃣ Mise à jour locale (SharedPreferences)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nom', _nomController.text.trim());
    await prefs.setString('prenom', _prenomController.text.trim());
    await prefs.setString('email', _emailController.text.trim().toLowerCase());

    // 2️⃣ Tentative de mise à jour sur le serveur
    final Map<String, dynamic> payload = {
      'nom': _nomController.text.trim(),
      'prenom': _prenomController.text.trim(),
      'email': _emailController.text.trim().toLowerCase(),
    };
    if (_passwordController.text.isNotEmpty) {
      payload['motdepasse'] = _passwordController.text;
    }

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/$_userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        _showSnack('Profil mis à jour avec succès !');
        setState(() => _isEditing = false);
      } else {
        // La mise à jour serveur a échoué, mais les données locales sont sauvegardées
        _showSnack('Modifications enregistrées localement, mais la synchronisation serveur a échoué (${response.statusCode})', isError: true);
        setState(() => _isEditing = false);
      }
    } catch (e) {
      // Erreur réseau, mais les données locales sont à jour
      _showSnack('Modifications enregistrées localement. Erreur réseau : $e', isError: true);
      setState(() => _isEditing = false);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor:
        isError ? const Color(0xFFE53E3E) : const Color(0xFF276749),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
    );
  }

  String get _initials {
    final p = _prenomController.text.isNotEmpty
        ? _prenomController.text[0].toUpperCase()
        : '';
    final n = _nomController.text.isNotEmpty
        ? _nomController.text[0].toUpperCase()
        : '';
    return '$p$n';
  }

  String get _fullName =>
      '${_prenomController.text} ${_nomController.text}'.trim();

  InputDecoration _fieldDecoration(String label, IconData icon,
      {bool enabled = true}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon,
            size: 20,
            color: enabled
                ? const Color(0xFF276749)
                : const Color(0xFFA0AEC0)),
        filled: true,
        fillColor:
        enabled ? Colors.white : const Color(0xFFF7FAFC),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEDF2F7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFF276749), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE53E3E)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFFE53E3E), width: 1.5),
        ),
        labelStyle: TextStyle(
          color: enabled
              ? const Color(0xFF718096)
              : const Color(0xFFA0AEC0),
          fontSize: 14,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3A2A),
        title: const Text(
          'Mon profil',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white70),
        actions: [
          if (!_isEditing && !_isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit_outlined,
                    size: 16, color: Colors.white),
                label: const Text('Modifier',
                    style:
                    TextStyle(color: Colors.white, fontSize: 13)),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                ),
              ),
            ),
          if (_isEditing)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                icon: const Icon(Icons.close,
                    color: Colors.white70, size: 22),
                onPressed: () {
                  setState(() => _isEditing = false);
                  _loadUserDataFromPrefs(); // annule les modifications
                },
              ),
            ),
        ],
      ),
      body: _userId == null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF5F5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_outlined,
                  size: 40, color: Color(0xFFE53E3E)),
            ),
            const SizedBox(height: 16),
            const Text('Session expirée',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF2D3748))),
            const SizedBox(height: 6),
            const Text('Veuillez vous reconnecter',
                style: TextStyle(
                    fontSize: 13, color: Color(0xFF718096))),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/login');
              },
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Se reconnecter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A4A2E),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          children: [
            // ── Hero banner ──────────────────────────────────
            Container(
              width: double.infinity,
              color: const Color(0xFF1A3A2A),
              padding: const EdgeInsets.only(
                  top: 28, bottom: 36, left: 20, right: 20),
              child: Column(
                children: [
                  // Avatar avec anneau
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 3),
                    ),
                    child: CircleAvatar(
                      radius: 42,
                      backgroundColor:
                      const Color(0xFF2E6B4A),
                      child: Text(
                        _initials,
                        style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _fullName,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _emailController.text,
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.65)),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5F5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Color(0xFFE53E3E), fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // ── Corps ────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Carte infos ──────────────────────────
                  if (!_isEditing) ...[
                    _SectionCard(
                      title: 'Informations personnelles',
                      icon: Icons.person_outline,
                      children: [
                        _InfoRow(
                          icon: Icons.badge_outlined,
                          label: 'Nom',
                          value: _nomController.text,
                        ),
                        _InfoRow(
                          icon: Icons.person_outline,
                          label: 'Prénom',
                          value: _prenomController.text,
                        ),
                        _InfoRow(
                          icon: Icons.email_outlined,
                          label: 'Adresse e-mail',
                          value: _emailController.text,
                          isLast: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Bouton modifier
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            setState(() => _isEditing = true),
                        icon: const Icon(Icons.edit_outlined,
                            size: 18),
                        label:
                        const Text('Modifier le profil'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                          const Color(0xFF1A3A2A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(
                              vertical: 15),
                          textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Bouton déconnexion
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final prefs =
                          await SharedPreferences
                              .getInstance();
                          await prefs.clear();
                          Navigator.pushReplacementNamed(
                              context, '/login');
                        },
                        icon: const Icon(Icons.logout,
                            color: Color(0xFFE53E3E),
                            size: 18),
                        label: const Text('Se déconnecter',
                            style: TextStyle(
                                color: Color(0xFFE53E3E),
                                fontWeight: FontWeight.w500)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFFEB2B2)),
                          backgroundColor:
                          const Color(0xFFFFF5F5),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(
                              vertical: 15),
                        ),
                      ),
                    ),
                  ],

                  // ── Mode édition ─────────────────────────
                  if (_isEditing) ...[
                    _SectionLabel(
                        'Informations personnelles',
                        Icons.person_outline),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nomController,
                            decoration: _fieldDecoration(
                                'Nom', Icons.badge_outlined),
                            style: const TextStyle(
                                fontSize: 15),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _prenomController,
                            decoration: _fieldDecoration(
                                'Prénom',
                                Icons.person_outline),
                            style: const TextStyle(
                                fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _fieldDecoration(
                          'Adresse e-mail',
                          Icons.email_outlined),
                      style:
                      const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 24),
                    _SectionLabel(
                        'Sécurité', Icons.lock_outline),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: _fieldDecoration(
                          'Nouveau mot de passe (optionnel)',
                          Icons.lock_outline),
                      style:
                      const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: true,
                      decoration: _fieldDecoration(
                          'Confirmer le mot de passe',
                          Icons.lock_outline),
                      style:
                      const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(
                                      () => _isEditing = false);
                              _loadUserDataFromPrefs();
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                  color: Color(0xFFCBD5E0)),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(
                                      12)),
                              padding:
                              const EdgeInsets.symmetric(
                                  vertical: 14),
                            ),
                            child: const Text('Annuler',
                                style: TextStyle(
                                    color: Color(0xFF4A5568),
                                    fontWeight:
                                    FontWeight.w500)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: _saveProfile,
                            icon: const Icon(
                                Icons.check_outlined,
                                size: 18),
                            label: const Text(
                                'Enregistrer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color(0xFF1A3A2A),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(
                                      12)),
                              padding:
                              const EdgeInsets.symmetric(
                                  vertical: 14),
                              textStyle: const TextStyle(
                                  fontSize: 15,
                                  fontWeight:
                                  FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Widget section label ───────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionLabel(this.title, this.icon);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF718096)),
        const SizedBox(width: 6),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF718096),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

// ── Widget carte section ───────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _SectionCard(
      {required this.title,
        required this.icon,
        required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
            const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(icon,
                    size: 15, color: const Color(0xFFA0AEC0)),
                const SizedBox(width: 6),
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFA0AEC0),
                      letterSpacing: 0.6),
                ),
              ],
            ),
          ),
          Container(
              height: 0.5, color: const Color(0xFFEDF2F7)),
          ...children,
        ],
      ),
    );
  }
}

// ── Widget ligne info ──────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
            bottom: BorderSide(color: Color(0xFFF7FAFC))),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF0FFF4),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon,
                size: 18, color: const Color(0xFF276749)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFFA0AEC0))),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF2D3748))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}