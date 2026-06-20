import 'dart:math';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConsultantSpecialistScreen extends StatefulWidget {
  const ConsultantSpecialistScreen({super.key});

  @override
  State<ConsultantSpecialistScreen> createState() => _ConsultantSpecialistScreenState();
}

class _ConsultantSpecialistScreenState extends State<ConsultantSpecialistScreen> {
  List<dynamic> _specialists = [];
  bool _loading = false;
  String? _error;
  Position? _userPosition;

  // Formulaire de consultation
  bool _showConsultForm = false;
  Map<String, dynamic>? _selectedSpecialist;
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _objetCtrl = TextEditingController();
  final _contenuCtrl = TextEditingController();
  bool _sending = false;

  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _loadAllSpecialists();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _objetCtrl.dispose();
    _contenuCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAllSpecialists() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(Uri.parse('$baseUrl/users/specialistes-proches'));
      if (response.statusCode == 200) {
        setState(() => _specialists = jsonDecode(response.body));
      } else {
        throw Exception('Erreur chargement spécialistes');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadNearbySpecialists() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError('Activez la localisation dans les paramètres.');
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('Permission de localisation refusée.');
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      _showError('Permission de localisation refusée définitivement.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      Position position = await Geolocator.getCurrentPosition();
      _userPosition = position;
      final response = await http.get(Uri.parse(
          '$baseUrl/users/specialistes-proches?lat=${position.latitude}&lon=${position.longitude}'));
      if (response.statusCode == 200) {
        setState(() => _specialists = jsonDecode(response.body));
      } else {
        throw Exception('Erreur chargement spécialistes proches');
      }
    } catch (e) {
      setState(() => _error = e.toString());
      await _loadAllSpecialists();
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double R = 6371;
    double dLat = _toRad(lat2 - lat1);
    double dLon = _toRad(lon2 - lon1);
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRad(double deg) => deg * pi / 180;

  void _openConsultationForm(Map<String, dynamic> specialist) {
    setState(() {
      _selectedSpecialist = specialist;
      _showConsultForm = true;
    });
    _showConsultationDialog();
  }

  Future<void> _sendConsultation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _sending = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userId = prefs.getString('userId');
      final Map<String, dynamic> body = {
        'specialistId': _selectedSpecialist!['_id'],
        'expediteur': {
          'nom': _nomCtrl.text.trim(),
          'prenom': _prenomCtrl.text.trim(),
        },
        'objet': _objetCtrl.text.trim(),
        'contenu': _contenuCtrl.text.trim(),
      };
      if (userId != null) body['userId'] = userId;

      final response = await http.post(
        Uri.parse('$baseUrl/consultations'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccess('Consultation envoyée avec succès !');
        Navigator.pop(context); // ferme le dialogue
        setState(() => _showConsultForm = false);
        _nomCtrl.clear();
        _prenomCtrl.clear();
        _objetCtrl.clear();
        _contenuCtrl.clear();
      } else {
        throw Exception('Erreur lors de l\'envoi');
      }
    } catch (e) {
      _showError('Erreur : ${e.toString()}');
    } finally {
      setState(() => _sending = false);
    }
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  Future<void> _callPhone(String phone) async {
    final Uri url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      _showError('Impossible de passer l\'appel');
    }
  }

  void _showConsultationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.send, color: Color(0xFF2E7D50)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Consultation avec ${_selectedSpecialist!['prenom'] ?? ''} ${_selectedSpecialist!['nom'] ?? ''}'.trim(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nomCtrl,
                  decoration: const InputDecoration(labelText: 'Votre nom *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _prenomCtrl,
                  decoration: const InputDecoration(labelText: 'Votre prénom *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _objetCtrl,
                  decoration: const InputDecoration(labelText: 'Objet *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contenuCtrl,
                  decoration: const InputDecoration(labelText: 'Message *', border: OutlineInputBorder()),
                  maxLines: 5,
                  validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _sending
                ? null
                : () {
              Navigator.pop(ctx);
              setState(() => _showConsultForm = false);
            },
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: _sending ? null : _sendConsultation,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D50)),
            child: _sending
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Envoyer'),
          ),
        ],
      ),
    ).then((_) {
      if (_showConsultForm) setState(() => _showConsultForm = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A4A2E),
        title: const Text(
          'Consulter un spécialiste',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Column(
              children: [
                const Text(
                  'Trouvez et contactez des experts agricoles',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A4A2E)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Posez vos questions et obtenez des conseils professionnels.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF6A8F76)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _loadNearbySpecialists,
                        icon: const Icon(Icons.location_on, size: 18),
                        label: const Text('Spécialistes à proximité'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D50),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _loadAllSpecialists,
                        icon: const Icon(Icons.list, size: 18),
                        label: const Text('Tous'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2E7D50),
                          side: const BorderSide(color: Color(0xFF2E7D50)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF1A4A2E)))
                : _error != null
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(_error!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadAllSpecialists,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            )
                : _specialists.isEmpty
                ? const Center(child: Text('Aucun spécialiste trouvé.'))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _specialists.length,
              itemBuilder: (context, index) {
                final spec = _specialists[index];
                final double? distance = _userPosition != null &&
                    spec['location']?['coordinates'] != null
                    ? _calculateDistance(
                  _userPosition!.latitude,
                  _userPosition!.longitude,
                  spec['location']['coordinates'][1],
                  spec['location']['coordinates'][0],
                )
                    : null;
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5ED),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person, color: Color(0xFF2E7D50), size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${spec['prenom'] ?? ''} ${spec['nom'] ?? ''}'.trim(),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A4A2E),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    spec['specialite'] ?? 'Spécialiste agricole',
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF6A8F76)),
                                  ),
                                ],
                              ),
                            ),
                            if (distance != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5ED),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${distance.toStringAsFixed(1)} km',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (spec['ville'] != null)
                          Row(
                            children: [
                              const Icon(Icons.location_city, size: 14, color: Color(0xFF6A8F76)),
                              const SizedBox(width: 6),
                              Text(spec['ville'], style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openConsultationForm(spec),
                                icon: const Icon(Icons.chat_outlined, size: 16),
                                label: const Text('Consultation'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF2E7D50),
                                  side: const BorderSide(color: Color(0xFF2E7D50)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (spec['telephone'] != null)
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _callPhone(spec['telephone']),
                                  icon: const Icon(Icons.phone, size: 16),
                                  label: const Text('Appeler'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2E7D50),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                  ),
                                ),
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
        ],
      ),
    );
  }
}