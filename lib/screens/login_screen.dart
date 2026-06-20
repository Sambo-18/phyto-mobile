import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'farmer_dashboard_screen.dart';
import 'specialist_dashboard_screen.dart';
import 'admin_dashboard_screen.dart'; // Ajout

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _loading = false;

  static const Color darkGreen = Color(0xFF1A4A2E);
  static const Color midGreen = Color(0xFF2D7A4A);
  static const Color borderGreen = Color(0xFFC8E6D0);
  static const Color textDark = Color(0xFF1A3A24);
  static const Color textMuted = Color(0xFF6A8F76);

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
    _emailCtrl.dispose();
    _passCtrl.dispose();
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

    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;

    // Vérification admin hardcodé
    if (email == 'hermansambo57@gmail.com' && password == '12345678') {
      // Simuler une connexion admin
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', 'admin_fake_token');
      await prefs.setString('userId', 'admin_id');
      await prefs.setString('nom', 'Admin');
      await prefs.setString('prenom', 'Principal');
      await prefs.setString('email', email);
      await prefs.setString('role', 'admin');

      _showMessage('Connexion administrateur réussie !');
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
        );
      });
      setState(() => _loading = false);
      return;
    }

    // Connexion normale via API
    final Map<String, dynamic> loginData = {
      'email': email,
      'motdepasse': password,
    };

    final url = Uri.parse('${getBaseUrl()}/api/users/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(loginData),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'];
        final user = data['user'];
        final String role = user['role'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        await prefs.setString('userId', user['_id']);
        await prefs.setString('nom', user['nom']);
        await prefs.setString('prenom', user['prenom']);
        await prefs.setString('email', user['email']);
        await prefs.setString('role', role);

        _showMessage('Connexion réussie !');

        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;
          if (role == 'agriculteur') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const FarmerDashboardScreen()),
            );
          } else if (role == 'specialiste') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const SpecialistDashboardScreen()),
            );
          } else if (role == 'admin') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            );
          } else {
            _showMessage('Rôle non pris en charge actuellement : $role', isError: true);
          }
        });
      } else {
        String errorMessage = 'Email ou mot de passe incorrect';
        try {
          final error = jsonDecode(response.body);
          if (error['message'] != null) errorMessage = error['message'];
        } catch (e) {}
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
                        const Text('Bon retour !',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textDark)),
                        const SizedBox(height: 4),
                        const Text('Connectez-vous à votre compte PhytoDetect',
                            style: TextStyle(fontSize: 12, color: textMuted)),
                        const SizedBox(height: 18),

                        _label('Adresse e-mail'),
                        const SizedBox(height: 6),
                        _buildField(
                          controller: _emailCtrl,
                          hint: 'exemple@email.com',
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Champ requis';
                            if (!v.contains('@')) return 'E-mail invalide';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        _label('Mot de passe'),
                        const SizedBox(height: 6),
                        _buildField(
                          controller: _passCtrl,
                          hint: '••••••••',
                          icon: Icons.lock_outline,
                          obscure: _obscurePass,
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: textMuted,
                              size: 18,
                            ),
                            onPressed: () => setState(() => _obscurePass = !_obscurePass),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Champ requis';
                            if (v.length < 8) return 'Minimum 8 caractères';
                            return null;
                          },
                        ),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {},
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4)),
                            child: const Text('Mot de passe oublié ?',
                                style: TextStyle(color: midGreen, fontSize: 12)),
                          ),
                        ),
                        const SizedBox(height: 12),

                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: darkGreen,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _loading
                                ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Se connecter',
                                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                                SizedBox(width: 6),
                                Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Row(children: const [
                          Expanded(child: Divider(color: borderGreen, thickness: 0.5)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text('ou', style: TextStyle(color: textMuted, fontSize: 11)),
                          ),
                          Expanded(child: Divider(color: borderGreen, thickness: 0.5)),
                        ]),
                        const SizedBox(height: 16),

                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("Pas encore de compte ? ",
                                  style: TextStyle(color: textMuted, fontSize: 12)),
                              GestureDetector(
                                onTap: () {
                                  Navigator.pushReplacementNamed(context, '/register');
                                },
                                child: const Text("S'inscrire",
                                    style: TextStyle(
                                        color: midGreen, fontSize: 12, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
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
          image: const AssetImage('assets/images/login.jpg'),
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
              child: const Icon(Icons.person_outline, color: Colors.white, size: 26),
            ),
            const SizedBox(height: 6),
            const Text('Connexion',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            const Text('PhytoDetect',
                style: TextStyle(color: Color(0xFFE0F2E9), fontSize: 12, letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textDark));

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 13, color: textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: textMuted, fontSize: 12),
        prefixIcon: Icon(icon, color: midGreen, size: 16),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 0.8),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.0),
        ),
      ),
    );
  }
}