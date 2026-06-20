// lib/screens/splash_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'auth_gate.dart'; // 1. التعديل الأول هنا (استبدلنا auth_screen بـ auth_gate)

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final Color _primaryColor = const Color(0xFF00E5FF);

  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          // 2. التعديل الثاني والأخير هنا:
          pageBuilder: (_, __, ___) => const AuthGate(), 
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050914),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFF0F172A), 
                    Color(0xFF050914), 
                  ],
                ),
              ),
            ),
          ),
          
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _primaryColor.withValues(alpha: 0.06), 
                    blurRadius: 100,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 160,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.car_rental,
                    size: 100,
                    color: _primaryColor, 
                  ),
                ).animate().scale(duration: 800.ms, curve: Curves.easeOutBack).fadeIn(),
                
                const SizedBox(height: 30),
                
                const Text(
                  'وصلني',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 2.0,
                  ),
                ).animate().fade(delay: 300.ms).slideY(begin: 0.3),
                
                const SizedBox(height: 8),
                
                Text(
                  'أسرع طريق إليك',
                  style: TextStyle(
                    fontSize: 16,
                    color: _primaryColor, 
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ).animate().fade(delay: 500.ms),

                const SizedBox(height: 60),
                
                CircularProgressIndicator(
                  color: _primaryColor, 
                  strokeWidth: 3,
                ).animate().fade(delay: 800.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}