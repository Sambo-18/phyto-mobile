import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/farmer_dashboard_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/recommendations_screen.dart';
import 'screens/diagnosis_screen.dart';
import 'screens/payment_screen.dart';
import 'screens/consultantspecialistscreen.dart';
import 'screens/historique_analyses_screen.dart';
import 'screens/specialist_dashboard_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/user_management_screen.dart';
import 'screens/profile_screen.dart'; // ✅ Import du profil
import 'screens/activity_history_screen.dart';

void main() {
  runApp(const PhytoDetectApp());
}

class PhytoDetectApp extends StatelessWidget {
  const PhytoDetectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PhytoDetect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A4A2E)),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/dashboard': (context) => const FarmerDashboardScreen(),
        '/chat': (context) => const ChatScreen(),
        '/diagnosis': (context) => const DiagnosisScreen(),
        '/payment': (_) => const PaymentScreen(),
        '/specialists': (_) => const ConsultantSpecialistScreen(),
        '/recommendations': (_) => const RecommendationsScreen(),
        '/history': (_) => const HistoriqueAnalysesScreen(),
        '/specialist-dashboard': (_) => const SpecialistDashboardScreen(),
        '/admin-dashboard': (_) => const AdminDashboardScreen(),
        '/users-management': (context) => const UserManagementScreen(),
        '/profile': (context) => const ProfileScreen(), // ✅ Nouvelle route
        '/activity-history': (_) => const ActivityHistoryScreen(),
      },
    );
  }
}