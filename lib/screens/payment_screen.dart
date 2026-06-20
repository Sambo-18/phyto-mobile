import 'package:flutter/material.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _selectedPlan = "yearly"; // "monthly" ou "yearly"

  final List<Map<String, dynamic>> _plans = [
    {
      "id": "monthly",
      "name": "Mensuel",
      "price": "2 500",
      "period": "mois",
      "priceId": "price_monthly",
      "features": [
        "Analyse illimitée de plantes",
        "Historique des diagnostics",
        "Chatbot IA avancé",
        "Support prioritaire",
      ],
      "isPopular": false,
    },
    {
      "id": "yearly",
      "name": "Annuel",
      "price": "10 000",
      "period": "an",
      "priceId": "price_yearly",
      "features": [
        "Tout du mensuel",
        "Économie de 30%",
        "Rapports détaillés PDF",
        "Consultation illimitée avec spécialistes",
      ],
      "isPopular": true,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1A4A2E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Choisir votre abonnement",
          style: TextStyle(
            color: Color(0xFF1A4A2E),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec illustration
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A4A2E), Color(0xFF2E7D50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Icon(Icons.workspace_premium_rounded,
                      size: 48, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text(
                    "PhytoDetect Premium",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Accédez à toutes les fonctionnalités avancées",
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Plans
            const Text(
              "Offres spéciales",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A4A2E),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: _plans.map((plan) {
                final isSelected = _selectedPlan == plan["id"];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedPlan = plan["id"]),
                    child: Container(
                      margin: EdgeInsets.only(
                        right: plan["id"] == _plans.first["id"] ? 12 : 0,
                      ),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF2E7D50)
                              : const Color(0xFFDEEDE5),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (plan["isPopular"] == true)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0E0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                "POPULAIRE",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFE67E22),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          Text(
                            plan["name"],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A4A2E),
                            ),
                          ),
                          const SizedBox(height: 6),
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: "${plan["price"]} FCFA",
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A4A2E),
                                  ),
                                ),
                                TextSpan(
                                  text: " / ${plan["period"]}",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            // Détails de l'offre sélectionnée
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Ce que vous obtenez",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A4A2E),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...(_plans.firstWhere((p) => p["id"] == _selectedPlan)["features"]
                  as List<String>)
                      .map((feature) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 20, color: Color(0xFF2E7D50)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            feature,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF2D3E2B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ))
                      .toList(),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Bouton de souscription (sans simulation)
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  // Ici, vous intégrerez plus tard un vrai paiement (Stripe, Orange Money, etc.)
                  // Pour l'instant, on affiche juste un message informatif.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          "Paiement non simulé – Page d’abonnement purement illustrative."),
                      backgroundColor: Color(0xFF2E7D50),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A4A2E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
                child: const Text(
                  "Souscrire maintenant",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
            Center(
              child: Text(
                "Paiement sécurisé • Annulation possible à tout moment",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}