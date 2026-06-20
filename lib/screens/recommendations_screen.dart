import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  List<dynamic> _recommendations = [];
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _selectedRecommendation;

  String get baseUrl {
    const bool isAndroid = bool.fromEnvironment('dart.library.io') &&
        !bool.fromEnvironment('dart.library.html');
    if (isAndroid) return 'http://10.5.48.204:5000/api';
    return 'http://localhost:5000/api';
  }

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final token = prefs.getString('token');
      if (userId == null || token == null) {
        setState(() => _error = 'Utilisateur non connecté. Veuillez vous reconnecter.');
        return;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/recommendations/agriculteur/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() => _recommendations = data['data'] ?? []);
      } else {
        // Lire le message d'erreur du serveur
        String errorMsg = 'Erreur chargement recommandations';
        try {
          final errorData = jsonDecode(response.body);
          errorMsg = errorData['message'] ?? errorMsg;
        } catch (_) {}
        throw Exception(errorMsg);
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  String _formatDate(dynamic dateValue) {
    try {
      DateTime date;
      if (dateValue is String) {
        date = DateTime.parse(dateValue);
      } else if (dateValue is DateTime) {
        date = dateValue;
      } else {
        return 'Date inconnue';
      }
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inDays == 0) {
        return 'Aujourd\'hui à ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      } else if (diff.inDays == 1) {
        return 'Hier à ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (_) {
      return 'Date inconnue';
    }
  }

  void _openRecommendation(Map<String, dynamic> reco) {
    setState(() => _selectedRecommendation = reco);
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.message_outlined, color: Color(0xFF2E7D50)),
            const SizedBox(width: 8),
            const Text(
              'Recommandation',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (reco['specialiste'] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'De : ${reco['specialiste']['prenom'] ?? ''} ${reco['specialiste']['nom'] ?? ''}'.trim(),
                    style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF1A4A2E)),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                reco['message'] ?? '',
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 16),
              Text(
                _formatDate(reco['createdAt']),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer', style: TextStyle(color: Color(0xFF2E7D50))),
          ),
        ],
      ),
    ).then((_) => setState(() => _selectedRecommendation = null));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A4A2E),
        title: const Text(
          'Mes recommandations',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: _loading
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
              onPressed: _loadRecommendations,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text('Réessayer'),
            ),
          ],
        ),
      )
          : _recommendations.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined, size: 64, color: Color(0xFFB2D8BE)),
            const SizedBox(height: 16),
            const Text(
              'Aucune recommandation reçue',
              style: TextStyle(fontSize: 16, color: Color(0xFF6A8F76)),
            ),
            const SizedBox(height: 8),
            Text(
              'Les réponses des spécialistes apparaîtront ici',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _recommendations.length,
        itemBuilder: (context, index) {
          final reco = _recommendations[index];
          final String message = reco['message'] ?? '';
          final String preview = message.length > 100
              ? '${message.substring(0, 100)}...'
              : message;
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _openRecommendation(reco),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5ED),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.forum_outlined, color: Color(0xFF2E7D50), size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (reco['specialiste'] != null)
                                Text(
                                  '${reco['specialiste']['prenom'] ?? ''} ${reco['specialiste']['nom'] ?? ''}'.trim(),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A4A2E),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                preview,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF4A6A5A)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: Colors.grey.shade400),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(reco['createdAt']),
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}