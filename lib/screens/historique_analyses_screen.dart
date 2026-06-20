import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

class HistoriqueAnalysesScreen extends StatefulWidget {
  const HistoriqueAnalysesScreen({super.key});

  @override
  State<HistoriqueAnalysesScreen> createState() => _HistoriqueAnalysesScreenState();
}

class _HistoriqueAnalysesScreenState extends State<HistoriqueAnalysesScreen> {
  List<Map<String, dynamic>> _analyses = [];
  List<Map<String, dynamic>> _filteredAnalyses = [];
  String _searchTerm = '';
  String _selectedFilter = 'toutes';
  bool _loading = true;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAnalyses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalyses() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? stored = prefs.getStringList('plantAnalysisHistory');
      if (stored != null) {
        _analyses = stored.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
        _analyses.sort((a, b) => (b['dateAnalyse'] ?? '').compareTo(a['dateAnalyse'] ?? ''));
      } else {
        _analyses = [];
      }
      _applyFilters();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement : $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredAnalyses = _analyses.where((a) {
        final matchesSearch = a['nomPlante'].toLowerCase().contains(_searchTerm.toLowerCase()) ||
            a['maladieDetectee'].toLowerCase().contains(_searchTerm.toLowerCase());
        final matchesFilter = _selectedFilter == 'toutes' ||
            a['severite'].toLowerCase() == _selectedFilter.toLowerCase();
        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  void _onSearchChanged(String value) {
    _searchTerm = value;
    _applyFilters();
  }

  void _onFilterChanged(String? filter) {
    if (filter != null) {
      _selectedFilter = filter;
      _applyFilters();
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'élevée': return Colors.red.shade100;
      case 'moyenne': return Colors.orange.shade100;
      case 'faible': return Colors.green.shade100;
      default: return Colors.grey.shade100;
    }
  }

  Color _getSeverityTextColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'élevée': return Colors.red.shade800;
      case 'moyenne': return Colors.orange.shade800;
      case 'faible': return Colors.green.shade800;
      default: return Colors.grey.shade800;
    }
  }

  Future<void> _deleteAnalysis(int index) async {
    final analysis = _filteredAnalyses[index];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l’analyse'),
        content: Text('Voulez-vous vraiment supprimer l’analyse de ${analysis['nomPlante']} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final idToDelete = analysis['id'];
    setState(() {
      _analyses.removeWhere((a) => a['id'] == idToDelete);
      _applyFilters();
    });
    final prefs = await SharedPreferences.getInstance();
    final List<String> toStore = _analyses.map((a) => jsonEncode(a)).toList();
    await prefs.setStringList('plantAnalysisHistory', toStore);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analyse supprimée'), backgroundColor: Colors.green),
    );
  }

  Future<void> _shareAnalysis(Map<String, dynamic> analysis) async {
    final imageBytes = analysis['photoCapturee'] != null
        ? base64Decode(analysis['photoCapturee'])
        : null;
    final String text = """
🌱 Analyse Phytosanitaire
📅 Date : ${analysis['dateAnalyse']}
🌿 Plante : ${analysis['nomPlante']}
⚠️ Maladie : ${analysis['maladieDetectee']}
👁 Symptômes : ${analysis['symptomesVisibles']}
💥 Impact : ${analysis['impactMaladie']}
💡 Traitement : ${analysis['solutionProposee']}
👨‍⚕️ Spécialiste : ${analysis['specialiste']}
""";
    if (imageBytes != null) {
      final tempDir = await getTemporaryDirectory();
      // Pour simplifier, on partage juste le texte (le share_plus supporte aussi les fichiers)
      await Share.share(text);
    } else {
      await Share.share(text);
    }
  }

  Future<void> _generatePdf(Map<String, dynamic> analysis) async {
    final pdf = pw.Document();
    final imageBytes = analysis['photoCapturee'] != null
        ? base64Decode(analysis['photoCapturee'])
        : null;
    final imageWidget = imageBytes != null ? pw.MemoryImage(imageBytes) : null;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(20),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text('Rapport d’analyse phytosanitaire',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 20),
          pw.Row(children: [
            pw.Text('📅 Date : ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(analysis['dateAnalyse']),
          ]),
          pw.Row(children: [
            pw.Text('🌱 Plante : ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(analysis['nomPlante']),
          ]),
          pw.Row(children: [
            pw.Text('⚠️ Maladie : ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(analysis['maladieDetectee']),
          ]),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.red50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('👁 Symptômes observés',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text(analysis['symptomesVisibles']),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.orange50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('💥 Impact potentiel',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text(analysis['impactMaladie']),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.green50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('💡 Solution recommandée',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text(analysis['solutionProposee']),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(children: [
            pw.Text('👨‍⚕️ Spécialiste : ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(analysis['specialiste'] ?? 'Non renseigné'),
          ]),
          if (imageWidget != null) ...[
            pw.SizedBox(height: 20),
            pw.Center(
              child: pw.Image(imageWidget, width: 400, height: 300),
            ),
          ],
          pw.SizedBox(height: 20),
          pw.Text('Document généré par PhytoDetect',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
        ],
      ),
    );
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'analyse_${analysis['nomPlante']}.pdf',
    );
  }

  void _showDetailsDialog(Map<String, dynamic> analysis) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.description, color: Color(0xFF2E7D50)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      analysis['nomPlante'],
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _detailRow('📅 Date', analysis['dateAnalyse']),
              _detailRow('⚠️ Maladie', analysis['maladieDetectee']),
              _detailRow('👁 Symptômes', analysis['symptomesVisibles']),
              _detailRow('💥 Impact', analysis['impactMaladie']),
              _detailRow('💡 Traitement', analysis['solutionProposee']),
              _detailRow('👨‍⚕️ Spécialiste', analysis['specialiste']),
              const SizedBox(height: 12),
              if (analysis['photoCapturee'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    base64Decode(analysis['photoCapturee']),
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Fermer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: Text(value ?? '—')),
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
        title: const Text('Historique des analyses', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1A4A2E)))
          : Column(
        children: [
          // Barre recherche et filtre
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Rechercher par plante ou maladie...',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF2E7D50)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.filter_list, color: Color(0xFF6A8F76)),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: _selectedFilter,
                      items: const [
                        DropdownMenuItem(value: 'toutes', child: Text('Toutes sévérités')),
                        DropdownMenuItem(value: 'élevée', child: Text('Sévérité élevée')),
                        DropdownMenuItem(value: 'moyenne', child: Text('Sévérité moyenne')),
                        DropdownMenuItem(value: 'faible', child: Text('Sévérité faible')),
                      ],
                      onChanged: _onFilterChanged,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF2E7D50)),
                      style: const TextStyle(color: Color(0xFF1A4A2E)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Entête avec compteur
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Mes analyses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('${_filteredAnalyses.length} analyse${_filteredAnalyses.length > 1 ? 's' : ''}',
                    style: const TextStyle(color: Color(0xFF6A8F76))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Liste des analyses
          Expanded(
            child: _filteredAnalyses.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inbox_outlined, size: 64, color: Color(0xFFB2D8BE)),
                  const SizedBox(height: 16),
                  const Text('Aucune analyse trouvée', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(
                    _searchTerm.isNotEmpty || _selectedFilter != 'toutes'
                        ? 'Modifiez vos critères'
                        : 'Commencez par diagnostiquer une plante',
                    style: const TextStyle(color: Color(0xFF6A8F76)),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _filteredAnalyses.length,
              itemBuilder: (context, index) {
                final a = _filteredAnalyses[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.eco, color: Color(0xFF2E7D50), size: 28),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(a['nomPlante'],
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Text('${_formatDate(a['dateAnalyse'])} • IA PhytoDetect',
                                          style: const TextStyle(fontSize: 12, color: Color(0xFF6A8F76))),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _getSeverityColor(a['severite']),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: _getSeverityTextColor(a['severite']).withValues(alpha: 0.3)),
                                  ),
                                  child: Text(
                                    a['severite'],
                                    style: TextStyle(fontSize: 12, color: _getSeverityTextColor(a['severite'])),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildDetailChip(Icons.warning_amber, 'Maladie', a['maladieDetectee']),
                            const SizedBox(height: 12),
                            _buildDetailChip(Icons.visibility, 'Symptômes', a['symptomesVisibles']),
                            const SizedBox(height: 12),
                            _buildDetailChip(Icons.lightbulb, 'Traitement', a['solutionProposee']),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _showDetailsDialog(a),
                                    icon: const Icon(Icons.visibility, size: 18),
                                    label: const Text('Détails'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF2E7D50),
                                      side: const BorderSide(color: Color(0xFF2E7D50)),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _shareAnalysis(a),
                                    icon: const Icon(Icons.share, size: 18),
                                    label: const Text('Partager'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.blue,
                                      side: const BorderSide(color: Colors.blue),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _generatePdf(a),
                                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                                    label: const Text('PDF'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _deleteAnalysis(index),
                                icon: const Icon(Icons.delete, size: 18),
                                label: const Text('Supprimer'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                ),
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
          ),
        ],
      ),
    );
  }

  Widget _buildDetailChip(IconData icon, String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF2E7D50)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6A8F76))),
                Text(value, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}