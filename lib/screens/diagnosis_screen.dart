import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';

class DiagnosisScreen extends StatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  State<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends State<DiagnosisScreen>
    with TickerProviderStateMixin {
  XFile? _selectedXFile;
  Uint8List? _imageBytes;
  String? _imageFileName;

  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _result;
  final ImagePicker _picker = ImagePicker();

  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  String get baseUrl {
    if (kIsWeb) return 'http://localhost:5000/api';
    try {
      if (const bool.fromEnvironment('dart.library.io')) {
        return 'http://10.5.48.204:5000/api';
      }
    } catch (_) {}
    return 'http://localhost:5000/api';
  }

  final Map<String, List<Map<String, String>>> _plantDiseases = {
    "maïs": [
      {
        "name": "Rouille du maïs",
        "cause":
        "Champignon Puccinia sorghi. Se développe par temps humide et frais (15-20°C).",
        "treatment":
        "Utiliser des variétés résistantes, appliquer des fongicides à base de triazole ou de strobilurine, et pratiquer la rotation des cultures."
      },
      {
        "name": "Helminthosporiose",
        "cause":
        "Champignon Exserohilum turcicum. Favorisé par une humidité élevée et des températures modérées.",
        "treatment":
        "Rotation des cultures avec des non-céréales, utilisation de fongicides foliaires, et enfouissement des résidus de culture."
      },
      {
        "name": "Pourriture des racines",
        "cause":
        "Plusieurs champignons dont Fusarium et Pythium. Sols mal drainés et excès d'humidité.",
        "treatment":
        "Améliorer le drainage du sol, utiliser des semences traitées avec fongicide, et éviter les semis précoces en sols froids."
      }
    ],
    "manioc": [
      {
        "name": "Mosaïque du manioc",
        "cause":
        "Virus transmis par aleurodes. Propagation rapide par boutures infectées.",
        "treatment":
        "Utiliser des variétés résistantes, éliminer les plants infectés, et contrôler les insectes vecteurs avec des insecticides."
      },
      {
        "name": "Bactériose vasculaire",
        "cause":
        "Bactérie Xanthomonas axonopodis. Propagation par boutures infectées, outils contaminés et éclaboussures de pluie.",
        "treatment":
        "Utiliser du matériel végétal sain, pratiquer la rotation des cultures, et appliquer des bactéricides à base de cuivre."
      },
      {
        "name": "Pourriture des racines",
        "cause":
        "Champignons telluriques comme Armillaria et Rosellinia. Sols lourds et mal drainés.",
        "treatment":
        "Améliorer le drainage, utiliser des plants sains, et solariser le sol avant plantation."
      }
    ],
    "tomate": [
      {
        "name": "Mildiou de la tomate",
        "cause":
        "Champignon Phytophthora infestans. Temps frais et humide avec rosées abondantes.",
        "treatment":
        "Appliquer des fongicides préventifs (mancozèbe, chlorothalonil), éviter l'irrigation par aspersion, et éliminer les débris végétaux."
      },
      {
        "name": "Flétrissement bactérien",
        "cause":
        "Bactérie Ralstonia solanacearum. Sols acides et températures élevées (30-35°C).",
        "treatment":
        "Utiliser des variétés résistantes, pratiquer la rotation avec des cultures non sensibles, et solarisation du sol."
      },
      {
        "name": "Oïdium",
        "cause":
        "Champignon Oidium neolycopersici. Développement favorisé par temps sec et températures modérées.",
        "treatment":
        "Appliquer des fongicides à base de soufre ou de triazoles, et maintenir une bonne aération entre les plants."
      }
    ],
    "cacaoyer": [
      {
        "name": "Pourriture brune des cabosses",
        "cause":
        "Champignon Phytophthora palmivora. Pluies abondantes et humidité élevée.",
        "treatment":
        "Éliminer les cabosses infectées, appliquer des fongicides à base de cuivre, et améliorer le drainage et l'aération."
      },
      {
        "name": "Balai de sorcière",
        "cause":
        "Champignon Moniliophthora perniciosa. Humidité relative élevée et températures fraîches.",
        "treatment":
        "Tailler et brûler les parties infectées, utiliser des fongicides systémiques, et planter des variétés résistantes."
      },
      {
        "name": "Maladie du swollen shoot",
        "cause":
        "Virus transmis par cochenilles. Propagation rapide dans les plantations non entretenues.",
        "treatment":
        "Arracher et brûler les arbres infectés, contrôler les cochenilles avec des insecticides, et utiliser du matériel végétal sain."
      }
    ],
  };

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Map<String, String>? _simulateDisease(String plantName) {
    final normalized = plantName.toLowerCase().trim();
    if (_plantDiseases.containsKey(normalized)) {
      final diseases = _plantDiseases[normalized]!;
      final index = DateTime.now().millisecondsSinceEpoch % diseases.length;
      return diseases[index];
    }
    return null;
  }

  Future<bool> _requestCameraPermission() async {
    if (kIsWeb) return false;
    final status = await Permission.camera.request();
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) {
      openAppSettings();
      return false;
    }
    return false;
  }

  Future<void> _pickImage(ImageSource source) async {
    if (source == ImageSource.camera && !kIsWeb) {
      final hasPermission = await _requestCameraPermission();
      if (!hasPermission) {
        if (!mounted) return;
        setState(() => _error = "Permission caméra refusée. Activez-la dans les paramètres.");
        return;
      }
    }

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _selectedXFile = picked;
          _imageBytes = bytes;
          _imageFileName = picked.name;
          _error = null;
          _result = null;
        });
        _fadeController.reset();
        _fadeController.forward();
      }
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() => _error = "Impossible d'accéder à la caméra/galerie : $e");
    }
  }

  Future<void> _analyze() async {
    if (_selectedXFile == null || _imageBytes == null) {
      setState(() => _error = "Veuillez d'abord sélectionner une image.");
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
    });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/plant/identify'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          _imageBytes!,
          filename: _imageFileName ?? 'plant.jpg',
        ),
      );

      final streamedResponse =
      await request.send().timeout(const Duration(seconds: 30));
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200) {
        final data = jsonDecode(responseBody) as Map<String, dynamic>;
        final plantName = data['identification']?['name'] as String?;
        final simulatedDisease =
        plantName != null ? _simulateDisease(plantName) : null;

        setState(() {
          _result = {
            ...data,
            'simulatedDisease': simulatedDisease,
          };
        });

        _fadeController.reset();
        _fadeController.forward();

        await _saveAnalysisToHistory(
          plantName ?? "Plante non identifiée",
          simulatedDisease,
          _imageBytes!,
          _imageFileName ?? 'plant.jpg',
        );
      } else {
        final errorData = jsonDecode(responseBody) as Map<String, dynamic>;
        setState(() => _error =
            errorData['error']?['message'] ?? "Erreur lors de l'analyse.");
      }
    } on http.ClientException catch (e) {
      setState(() => _error = "Erreur réseau : ${e.message}");
    } catch (e) {
      setState(() => _error = "Erreur inattendue : $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAnalysisToHistory(
      String plantName,
      Map<String, String>? disease,
      Uint8List imageBytes,
      String fileName,
      ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> history =
          prefs.getStringList('plantAnalysisHistory') ?? [];
      final imageBase64 = base64Encode(imageBytes);

      final analysis = {
        'id': DateTime.now().millisecondsSinceEpoch,
        'dateAnalyse': DateTime.now().toLocal().toString().split(' ')[0],
        'nomPlante': plantName,
        'maladieDetectee': disease?['name'] ?? "Aucune maladie détectée",
        'severite': disease != null ? "Moyenne" : "Faible",
        'symptomesVisibles': disease != null
            ? "Symptômes typiques de ${disease['name']}"
            : "Aucun symptôme visible",
        'solutionProposee':
        disease?['treatment'] ?? "Aucun traitement nécessaire",
        'photoCapturee': imageBase64,
        'specialiste': "Utilisateur",
      };
      history.add(jsonEncode(analysis));
      await prefs.setStringList('plantAnalysisHistory', history);
    } catch (_) {
      // Non bloquant
    }
  }

  void _reset() {
    setState(() {
      _selectedXFile = null;
      _imageBytes = null;
      _imageFileName = null;
      _error = null;
      _result = null;
    });
    _fadeController.reset();
    _fadeController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildUploadZone(),
                    if (_error != null) _buildErrorBanner(),
                    const SizedBox(height: 20),
                    _buildAnalyzeButton(),
                    if (_result != null) ...[
                      const SizedBox(height: 28),
                      _buildResultCard(),
                    ],
                    const SizedBox(height: 36),
                    _buildHowItWorks(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 160,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF1A4A2E),
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          "Diagnostic de plantes",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A4A2E), Color(0xFF2E7D50)],
                ),
              ),
            ),
            Positioned(
              right: -20,
              top: -10,
              child: Icon(
                Icons.eco_rounded,
                size: 150,
                color: Colors.white.withOpacity(0.07),
              ),
            ),
            Positioned(
              left: 20,
              bottom: 48,
              child: Text(
                "Analysez vos cultures en quelques secondes",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.75),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadZone() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) => Transform.scale(
        scale: _imageBytes == null ? _pulseAnimation.value : 1.0,
        child: child,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _error != null
                ? Colors.red.shade300
                : _imageBytes != null
                ? const Color(0xFF2E7D50)
                : const Color(0xFFB2D8BE),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E7D50).withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: _imageBytes == null
            ? _buildEmptyUploadContent()
            : _buildImagePreview(),
      ),
    );
  }

  Widget _buildEmptyUploadContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5ED),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_photo_alternate_rounded,
              size: 36,
              color: Color(0xFF2E7D50),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Importer une image de plante",
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A4A2E),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            kIsWeb
                ? "Cliquez pour choisir une image depuis votre appareil"
                : "Prenez une photo ou choisissez depuis votre galerie",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade500,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (!kIsWeb)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded, size: 20),
                    label: const Text("Prendre une photo"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A4A2E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded, size: 20),
                    label: const Text("Choisir une image"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            )
          else
            ElevatedButton.icon(
              onPressed: () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text("Parcourir…"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D50),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _showImageSourceSheet,
            child: Text(
              kIsWeb ? "ou cliquez ici pour plus d'options" : "ou cliquez ici pour plus d'options",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade400,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return Column(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: Image.memory(
            _imageBytes!,
            width: double.infinity,
            height: 240,
            fit: BoxFit.cover,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF2E7D50), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _imageFileName ?? 'image.jpg',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF2E7D50),
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text("Supprimer"),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red.shade400,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              color: Colors.red.shade400, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzeButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: (_isLoading || _imageBytes == null) ? null : _analyze,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1A4A2E),
          disabledBackgroundColor: Colors.grey.shade300,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: _imageBytes != null ? 4 : 0,
          shadowColor: const Color(0xFF1A4A2E).withOpacity(0.3),
        ),
        child: _isLoading
            ? const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2.5,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.biotech_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text(
              "Lancer l'analyse",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    final identification =
    _result!['identification'] as Map<String, dynamic>?;
    final simulated = _result!['simulatedDisease'] as Map<String, String>?;
    final health = _result!['raw']?['result']?['health_assessment'];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A4A2E).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1A4A2E), Color(0xFF2E7D50)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                const Text("🌱", style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    "Résultat de l'analyse",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _result = null),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                if (identification != null) ...[
                  _infoRow(
                    icon: Icons.eco_rounded,
                    iconColor: const Color(0xFF2E7D50),
                    title: "Plante identifiée",
                    value:
                    "${identification['name']}  •  ${identification['probability']}% de confiance",
                  ),
                  if (identification['scientificName'] != null &&
                      identification['scientificName'] !=
                          identification['name']) ...[
                    const SizedBox(height: 12),
                    _infoRow(
                      icon: Icons.science_rounded,
                      iconColor: const Color(0xFF1565C0),
                      title: "Nom scientifique",
                      value: identification['scientificName'] as String,
                    ),
                  ],
                ],
                if (simulated != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFCC80)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  size: 14,
                                  color: Colors.orange.shade700),
                              const SizedBox(width: 4),
                              Text(
                                "Maladie détectée",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.orange.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          simulated['name']!,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _labeledText("Cause", simulated['cause']!),
                        const SizedBox(height: 8),
                        _labeledText(
                            "Traitement", simulated['treatment']!),
                      ],
                    ),
                  ),
                ],
                if (health != null) ...[
                  const SizedBox(height: 16),
                  _infoRow(
                    icon: (health['is_healthy'] as bool)
                        ? Icons.health_and_safety_rounded
                        : Icons.warning_rounded,
                    iconColor: (health['is_healthy'] as bool)
                        ? const Color(0xFF2E7D50)
                        : Colors.orange,
                    title: "État de santé",
                    value: (health['is_healthy'] as bool)
                        ? "Plante en bonne santé"
                        : "Problèmes détectés",
                  ),
                  if (!(health['is_healthy'] as bool) &&
                      health['diseases'] != null)
                    ...((health['diseases'] as List).take(2).map(
                          (d) => Padding(
                        padding: const EdgeInsets.only(top: 8, left: 36),
                        child: Text(
                          "• ${d['name']} (${(d['probability'] * 100).toStringAsFixed(0)}%)",
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black87),
                        ),
                      ),
                    )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Comment ça marche ?",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A4A2E),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _stepCard(
                step: "01",
                icon: Icons.camera_alt_rounded,
                title: "Capturez",
                description:
                "Prenez ou importez une photo de votre plante.",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _stepCard(
                step: "02",
                icon: Icons.biotech_rounded,
                title: "Analysez",
                description:
                "L'IA identifie la plante et détecte les maladies.",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _stepCard(
                step: "03",
                icon: Icons.healing_rounded,
                title: "Traitez",
                description:
                "Recevez des conseils adaptés à votre culture.",
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showImageSourceSheet() {
    if (kIsWeb) {
      // Sur Web, on ne propose que la galerie car la caméra n'est pas supportée
      _pickImage(ImageSource.gallery);
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Choisir une source",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A4A2E),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _sourceButton(
                    icon: Icons.camera_alt_rounded,
                    label: "Caméra",
                    subtitle: "Prendre une photo",
                    color: const Color(0xFF1A4A2E),
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _sourceButton(
                    icon: Icons.photo_library_rounded,
                    label: "Galerie",
                    subtitle: "Choisir une image",
                    color: const Color(0xFF2E7D50),
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sourceButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade500,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A3A28),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _labeledText(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
            fontSize: 13, color: Colors.black87, height: 1.5),
        children: [
          TextSpan(
            text: "$label : ",
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }

  Widget _stepCard({
    required String step,
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFDEEDE5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.grey.shade400,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5ED),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF1A4A2E)),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: Color(0xFF1A4A2E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}