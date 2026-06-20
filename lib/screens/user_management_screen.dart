import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;

  bool _isEditing = false;
  String? _editingUserId;
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedRole = 'agriculteur';
  String _selectedStatus = 'Actif';

  bool _submitting = false;

  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _loadUsers();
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

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.get(
        Uri.parse('$baseUrl/users'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _users = data.map((u) {
            return {
              ...u,
              'statut': u['statut'] ?? 'Actif',
            };
          }).toList();
        });
      } else {
        throw Exception('Erreur chargement utilisateurs');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  String _displayRole(String role) {
    switch (role) {
      case 'admin':
        return 'Administrateur';
      case 'specialiste':
        return 'Spécialiste';
      default:
        return 'Agriculteur';
    }
  }

  // ── Couleurs rôle ──────────────────────────────────────────────────────────
  Color _roleColor(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFFC53030);
      case 'specialiste':
        return const Color(0xFF2C5282);
      default:
        return const Color(0xFF276749);
    }
  }

  Color _roleBgColor(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFFFFF5F5);
      case 'specialiste':
        return const Color(0xFFEBF8FF);
      default:
        return const Color(0xFFF0FFF4);
    }
  }

  // ── Couleurs statut ────────────────────────────────────────────────────────
  Color _statusColor(String status) =>
      status == 'Actif' ? const Color(0xFF276749) : const Color(0xFFC53030);

  Color _statusBgColor(String status) =>
      status == 'Actif' ? const Color(0xFFF0FFF4) : const Color(0xFFFFF5F5);

  // ── Initiales avatar ───────────────────────────────────────────────────────
  String _initials(dynamic user) {
    final prenom = (user['prenom'] ?? '').toString();
    final nom = (user['nom'] ?? '').toString();
    final p = prenom.isNotEmpty ? prenom[0].toUpperCase() : '';
    final n = nom.isNotEmpty ? nom[0].toUpperCase() : '';
    return '$p$n';
  }

  Color _avatarBg(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFFEBF4FF);
      case 'specialiste':
        return const Color(0xFFE6FFFA);
      default:
        return const Color(0xFFF0FFF4);
    }
  }

  Color _avatarFg(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFF2B6CB0);
      case 'specialiste':
        return const Color(0xFF285E61);
      default:
        return const Color(0xFF276749);
    }
  }

  // ── Toggle statut ──────────────────────────────────────────────────────────
  Future<void> _toggleStatus(dynamic user) async {
    final newStatus = user['statut'] == 'Actif' ? 'Suspendu' : 'Actif';
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.put(
        Uri.parse('$baseUrl/users/${user['_id']}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({...user, 'statut': newStatus}),
      );
      if (response.statusCode == 200) {
        setState(() {
          final index = _users.indexWhere((u) => u['_id'] == user['_id']);
          if (index != -1) _users[index]['statut'] = newStatus;
        });
        _showSnack('Statut mis à jour');
      } else {
        throw Exception('Erreur');
      }
    } catch (e) {
      _showSnack('Erreur lors du changement de statut', isError: true);
    }
  }

  // ── Supprimer ──────────────────────────────────────────────────────────────
  Future<void> _deleteUser(dynamic user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFE53E3E), size: 22),
            SizedBox(width: 8),
            Text('Supprimer l\'utilisateur',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
        content: Text(
          'Voulez-vous vraiment supprimer ${user['prenom']} ${user['nom']} ? Cette action est irréversible.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF4A5568)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler',
                style: TextStyle(color: Color(0xFF718096))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53E3E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
              padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');
      final response = await http.delete(
        Uri.parse('$baseUrl/users/${user['_id']}'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        setState(() => _users.removeWhere((u) => u['_id'] == user['_id']));
        _showSnack('Utilisateur supprimé');
      } else {
        throw Exception('Erreur');
      }
    } catch (e) {
      _showSnack('Erreur lors de la suppression', isError: true);
    }
  }

  // ── Modals ─────────────────────────────────────────────────────────────────
  void _openAddModal() {
    _isEditing = false;
    _editingUserId = null;
    _nomController.clear();
    _prenomController.clear();
    _emailController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _selectedRole = 'agriculteur';
    _selectedStatus = 'Actif';
    _error = null;
    _showFormDialog();
  }

  void _openEditModal(dynamic user) {
    _isEditing = true;
    _editingUserId = user['_id'];
    _nomController.text = user['nom'] ?? '';
    _prenomController.text = user['prenom'] ?? '';
    _emailController.text = user['email'] ?? '';
    _passwordController.clear();
    _confirmPasswordController.clear();
    _selectedRole = user['role'] ?? 'agriculteur';
    _selectedStatus = user['statut'] ?? 'Actif';
    _error = null;
    _showFormDialog();
  }

  InputDecoration _fieldDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF718096)),
        filled: true,
        fillColor: const Color(0xFFF7FAFC),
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
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFF2E7D50), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE53E3E)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE53E3E), width: 1.5),
        ),
        labelStyle: const TextStyle(color: Color(0xFF718096), fontSize: 14),
      );

  void _showFormDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            insetPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── En-tête ──────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1A3A2A),
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isEditing ? Icons.edit_outlined : Icons.person_add_outlined,
                        color: Colors.white70,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isEditing
                              ? 'Modifier l\'utilisateur'
                              : 'Ajouter un utilisateur',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.white70, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                // ── Corps ─────────────────────────────────────────────────
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _nomController,
                                  decoration:
                                  _fieldDecoration('Nom *', Icons.badge_outlined),
                                  validator: (v) =>
                                  (v == null || v.isEmpty) ? 'Requis' : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _prenomController,
                                  decoration: _fieldDecoration(
                                      'Prénom *', Icons.person_outline),
                                  validator: (v) =>
                                  (v == null || v.isEmpty) ? 'Requis' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emailController,
                            decoration:
                            _fieldDecoration('Email *', Icons.email_outlined),
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Requis';
                              if (!v.contains('@')) return 'Email invalide';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            decoration: _fieldDecoration(
                              _isEditing
                                  ? 'Nouveau mot de passe (optionnel)'
                                  : 'Mot de passe *',
                              Icons.lock_outline,
                            ),
                            obscureText: true,
                            validator: (v) {
                              if (!_isEditing && (v == null || v.isEmpty))
                                return 'Requis';
                              if (v != null && v.isNotEmpty && v.length < 6)
                                return 'Minimum 6 caractères';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmPasswordController,
                            decoration: _fieldDecoration(
                                'Confirmer le mot de passe', Icons.lock_outline),
                            obscureText: true,
                            validator: (v) {
                              if (_passwordController.text.isNotEmpty &&
                                  v != _passwordController.text)
                                return 'Les mots de passe ne correspondent pas';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            value: _selectedRole,
                            items: const [
                              DropdownMenuItem(
                                  value: 'admin',
                                  child: Text('Administrateur')),
                              DropdownMenuItem(
                                  value: 'agriculteur',
                                  child: Text('Agriculteur')),
                              DropdownMenuItem(
                                  value: 'specialiste',
                                  child: Text('Spécialiste')),
                            ],
                            onChanged: (val) =>
                                setDialogState(() => _selectedRole = val!),
                            decoration:
                            _fieldDecoration('Rôle', Icons.shield_outlined),
                          ),
                          if (_isEditing) ...[
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              value: _selectedStatus,
                              items: const [
                                DropdownMenuItem(
                                    value: 'Actif', child: Text('Actif')),
                                DropdownMenuItem(
                                    value: 'Suspendu',
                                    child: Text('Suspendu')),
                              ],
                              onChanged: (val) =>
                                  setDialogState(() => _selectedStatus = val!),
                              decoration: _fieldDecoration(
                                  'Statut', Icons.toggle_on_outlined),
                            ),
                          ],
                          if (_error != null)
                            Container(
                              margin: const EdgeInsets.only(top: 14),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF5F5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: const Color(0xFFFEB2B2)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Color(0xFFE53E3E), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(_error!,
                                        style: const TextStyle(
                                            color: Color(0xFFC53030),
                                            fontSize: 13)),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                // ── Actions ───────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                  decoration: const BoxDecoration(
                    border: Border(
                        top: BorderSide(color: Color(0xFFEDF2F7))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Color(0xFFCBD5E0)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Annuler',
                              style: TextStyle(
                                  color: Color(0xFF4A5568),
                                  fontWeight: FontWeight.w500)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _submitting
                              ? null
                              : () => _submitForm(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A4A2E),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: _submitting
                              ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                              : Text(
                              _isEditing
                                  ? 'Mettre à jour'
                                  : 'Ajouter',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitForm(BuildContext dialogContext) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) throw Exception('Token manquant');

      final Map<String, dynamic> payload = {
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'email': _emailController.text.trim().toLowerCase(),
        'role': _selectedRole,
      };
      if (_passwordController.text.isNotEmpty) {
        payload['motdepasse'] = _passwordController.text;
      }
      if (_isEditing) {
        payload['statut'] = _selectedStatus;
      }

      final url = _isEditing
          ? Uri.parse('$baseUrl/users/$_editingUserId')
          : Uri.parse('$baseUrl/users/register');

      http.Response response;
      if (_isEditing) {
        response = await http.put(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(payload),
        );
      } else {
        response = await http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(payload),
        );
      }

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.pop(dialogContext);
        _showSnack(_isEditing ? 'Utilisateur mis à jour' : 'Utilisateur ajouté');
        await _loadUsers();
      } else {
        final errorData = jsonDecode(response.body);
        setState(() => _error = errorData['message'] ?? 'Erreur serveur');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3A2A),
        title: const Text(
          'Gestion des utilisateurs',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white70),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _openAddModal,
              icon: const Icon(Icons.add, size: 18, color: Colors.white),
              label: const Text('Ajouter',
                  style: TextStyle(color: Colors.white, fontSize: 13)),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF276749)))
          : _error != null && _users.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_outlined,
                  size: 40, color: Color(0xFFE53E3E)),
            ),
            const SizedBox(height: 16),
            const Text('Impossible de charger les données',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF2D3748))),
            const SizedBox(height: 6),
            Text(_error!,
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF718096))),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadUsers,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Réessayer'),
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
          : RefreshIndicator(
        color: const Color(0xFF276749),
        onRefresh: _loadUsers,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: _users.length,
          itemBuilder: (context, index) {
            final user = _users[index];
            final role = user['role'] ?? 'agriculteur';
            final statut = user['statut'] ?? 'Actif';
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFFE2E8F0), width: 0.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Ligne principale ───────────────────────
                    Row(
                      children: [
                        // Avatar initiales
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _avatarBg(role),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _initials(user),
                            style: TextStyle(
                              color: _avatarFg(role),
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${user['prenom']} ${user['nom']}',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A202C)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user['email'] ?? '',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF718096)),
                              ),
                            ],
                          ),
                        ),
                        // Badge rôle
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _roleBgColor(role),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _displayRole(role),
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _roleColor(role)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // ── Ligne secondaire ───────────────────────
                    Container(
                      height: 0.5,
                      color: const Color(0xFFEDF2F7),
                      margin: const EdgeInsets.only(bottom: 12),
                    ),
                    Row(
                      children: [
                        // Badge statut cliquable
                        GestureDetector(
                          onTap: () => _toggleStatus(user),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: _statusBgColor(statut),
                              borderRadius:
                              BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _statusColor(statut),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  statut,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _statusColor(statut)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Bouton modifier
                        _ActionButton(
                          icon: Icons.edit_outlined,
                          color: const Color(0xFF3182CE),
                          bgColor: const Color(0xFFEBF8FF),
                          onTap: () => _openEditModal(user),
                          tooltip: 'Modifier',
                        ),
                        const SizedBox(width: 8),
                        // Bouton supprimer
                        _ActionButton(
                          icon: Icons.delete_outline,
                          color: const Color(0xFFE53E3E),
                          bgColor: const Color(0xFFFFF5F5),
                          onTap: () => _deleteUser(user),
                          tooltip: 'Supprimer',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ── Widget bouton action ───────────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;
  final String tooltip;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}