import 'package:first_app/Auth/forgot_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'Screens/welcome_page.dart';
import 'Auth/login_page.dart';
import 'Auth/register_page.dart';
import 'Screens/dashboard_page.dart';
import 'Admin/adminDashboard_page.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Stripe publishable key
  if (!kIsWeb) {
    Stripe.publishableKey = 'pk_test_51OpD6vP7I4c3E8JtE9B6M9z3C6d8E0F1G2H3I4J5K6L7M8N9O0P1Q2R3S4T5U6V7W8X9Y0Z';
  }

  await Supabase.initialize(
    url: 'https://mlkaxzakphtycisilzuy.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1sa2F4emFrcGh0eWNpc2lsenV5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE1NjMwNzUsImV4cCI6MjA3NzEzOTA3NX0.iOy5SCBzjJ9rPIOL50RBgwGIZkNf-V-jk_YE6mXrvz0',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Train Ticket Booking",
      initialRoute: '/welcome',

      routes: {
          '/adminDashboard': (context) {
            final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return AdminDashboard(adminName: args['adminName']);
          },
        '/welcome': (context) => const WelcomePage(),
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/dashboard': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as Map<String,dynamic>;
          return DashboardPage(userName: args['userName'], userEmail: args['userEmail'],
          passengerId: args['Passenger_ID'],
          );
        },
        '/forgotPassword' : (context) => const ForgotPasswordPage(),
      },
    );
  }
}