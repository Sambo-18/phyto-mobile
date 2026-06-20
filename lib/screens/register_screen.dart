import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  static const Color darkGreen = Color(0xFF1A4A2E);
  static const Color midGreen = Color(0xFF2D7A4A);
  static const Color borderGreen = Color(0xFFC8E6D0);
  static const Color textDark = Color(0xFF1A3A24);
  static const Color textMuted = Color(0xFF6A8F76);

  // URL de base adaptée à la plateforme
  String getBaseUrl() {
    if (kIsWeb) {
      return 'http://localhost:5000';
    } else if (Platform.isAndroid) {
      return 'http://10.5.48.204:5000';
    } else {
      return 'http://localhost:5000';
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : midGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    // Données strictement conformes à ce qu'attend le backend
    final Map<String, dynamic> userData = {
      'nom': _nomCtrl.text.trim(),
      'prenom': _prenomCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'password': _passCtrl.text,
      'confirmPassword': _confirmCtrl.text,  // obligatoire côté backend
      'role': 'agriculteur',                 // rôle fixe pour cette version
    };

    final url = Uri.parse('${getBaseUrl()}/api/users/register');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(userData),
      );

      if (response.statusCode == 201) {
        _showMessage('Compte créé avec succès !');
        // Redirection vers la page de connexion après 1 seconde
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          }
        });
      } else {
        // Lecture du message d'erreur renvoyé par le backend
        String errorMessage = 'Erreur lors de l\'inscription';
        try {
          final error = jsonDecode(response.body);
          if (error['message'] != null) errorMessage = error['message'];
        } catch (e) {
          errorMessage = 'Erreur ${response.statusCode} : ${response.body}';
        }
        _showMessage(errorMessage, isError: true);
      }
    } catch (e) {
      _showMessage('Erreur réseau : $e\nVérifiez que le backend est démarré', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Créer un compte',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: textDark)),
                        const SizedBox(height: 2),
                        const Text('Rejoignez la communauté PhytoDetect',
                            style: TextStyle(fontSize: 12, color: textMuted)),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(child: _buildFieldRow('Nom', _nomCtrl, Icons.person_outline)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildFieldRow('Prénom', _prenomCtrl, Icons.person_outline)),
                          ],
                        ),
                        const SizedBox(height: 10),

                        _label('Adresse e-mail'),
                        const SizedBox(height: 6),
                        _buildEmailField(),
                        const SizedBox(height: 10),

                        _label('Mot de passe'),
                        const SizedBox(height: 6),
                        _buildPasswordField(),
                        const SizedBox(height: 10),

                        _label('Confirmer le mot de passe'),
                        const SizedBox(height: 6),
                        _buildConfirmPasswordField(),
                        const SizedBox(height: 18),

                        _buildSubmitButton(),
                        const SizedBox(height: 12),
                        _buildDivider(),
                        const SizedBox(height: 12),
                        _buildLoginLink(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('assets/images/register.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.35),
            BlendMode.darken,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 16, left: 8, right: 8),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: const Icon(Icons.person_add_outlined, color: Colors.white, size: 26),
            ),
            const SizedBox(height: 6),
            const Text('Inscription',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            const Text('PhytoDetect',
                style: TextStyle(color: Color(0xFFE0F2E9), fontSize: 12, letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textDark));
  }

  Widget _buildFieldRow(String label, TextEditingController ctrl, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textDark)),
        const SizedBox(height: 4),
        TextFormField(
          controller: ctrl,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: label,
            hintStyle: const TextStyle(color: textMuted, fontSize: 12),
            prefixIcon: Icon(icon, color: midGreen, size: 16),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: borderGreen),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: midGreen),
            ),
          ),
          validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailCtrl,
      keyboardType: TextInputType.emailAddress,
      style: const TextStyle(fontSize: 13),
      decoration: _inputDecoration('exemple@email.com', Icons.mail_outline),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Champ requis';
        if (!v.contains('@')) return 'E-mail invalide';
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passCtrl,
      obscureText: _obscurePass,
      style: const TextStyle(fontSize: 13),
      decoration: _inputDecoration('Mot de passe', Icons.lock_outline).copyWith(
        suffixIcon: IconButton(
          icon: Icon(_obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: textMuted, size: 18),
          onPressed: () => setState(() => _obscurePass = !_obscurePass),
        ),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Champ requis';
        if (v.length < 6) return 'Minimum 6 caractères';
        return null;
      },
    );
  }

  Widget _buildConfirmPasswordField() {
    return TextFormField(
      controller: _confirmCtrl,
      obscureText: _obscureConfirm,
      style: const TextStyle(fontSize: 13),
      decoration: _inputDecoration('Confirmer', Icons.lock_outline).copyWith(
        suffixIcon: IconButton(
          icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: textMuted, size: 18),
          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
        ),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Champ requis';
        if (v != _passCtrl.text) return 'Mots de passe différents';
        return null;
      },
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textMuted, fontSize: 12),
      prefixIcon: Icon(icon, color: midGreen, size: 16),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: borderGreen),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: midGreen),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton(
        onPressed: _loading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: darkGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _loading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Créer mon compte', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
            SizedBox(width: 6),
            Icon(Icons.arrow_forward, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: const [
        Expanded(child: Divider(color: borderGreen, thickness: 0.5)),
        Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('ou', style: TextStyle(color: textMuted, fontSize: 11))),
        Expanded(child: Divider(color: borderGreen, thickness: 0.5)),
      ],
    );
  }

  Widget _buildLoginLink() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Déjà un compte ? ', style: TextStyle(color: textMuted, fontSize: 12)),
          GestureDetector(
            onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: const Text('Se connecter', style: TextStyle(color: midGreen, fontSize: 12, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}