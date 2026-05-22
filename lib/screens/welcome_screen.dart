import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../services/analytics_service.dart';
import '../config/app_theme.dart';
import '../main.dart'; // For AuthWrapper

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('WelcomeScreen');
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final user = await _authService.signInWithGoogle();
    
    if (mounted) {
      if (user != null) {
        // Failsafe: If StreamBuilder doesn't update, manually reload AuthWrapper
        // Check if we are still mounted after a short delay
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthWrapper()),
        );
      } else {
         setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleAppleSignIn() async {
    setState(() => _isLoading = true);
    final user = await _authService.signInWithApple();
    
    if (mounted) {
      if (user != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthWrapper()),
        );
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Dark background base
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Background — layered radial glow over deep base
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.5),
                radius: 1.2,
                colors: [Color(0xFF2A1E08), Color(0xFF0A0A12)],
              ),
            ),
          ),
          Positioned(
            top: -120,
            right: -100,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFFB300).withOpacity(0.25),
                      const Color(0xFFFFB300).withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  
                  // 2. Logo & Branding
                  Container(
                    width: 100,
                    height: 100,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(Icons.restaurant_menu_rounded, size: 60, color: Theme.of(context).primaryColor),
                  ),
                  const SizedBox(height: 24),
                  
                  // App Title
                  Text(
                    AppLocalizations.of(context)!.appTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // 3. Slogan
                  Text(
                    AppLocalizations.of(context)!.welcomeSlogan,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  const Spacer(flex: 3),
                  
                  // 4. Social Logins
                  _buildSocialButton(
                    icon: Icons.login, // TODO: Use real Google Logo Asset
                    label: AppLocalizations.of(context)!.signInGoogle,
                    onPressed: _handleGoogleSignIn,
                    backgroundColor: Colors.white,
                    textColor: Colors.black87,
                    isPrimary: true,
                  ),
                  
                  const SizedBox(height: 16),
                  
                  if (Platform.isIOS)
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: SignInWithAppleButton(
                        onPressed: _handleAppleSignIn,
                        text: AppLocalizations.of(context)!.signInApple,
                        style: SignInWithAppleButtonStyle.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Guest Login (Visitor Mode)
                  TextButton.icon(
                    icon: const Icon(Icons.person_outline, color: Colors.white70),
                    label: Text(
                       AppLocalizations.of(context)!.guestLoginLabel,
                       style: const TextStyle(color: Colors.white70, decoration: TextDecoration.underline),
                    ),
                    onPressed: () {
                       // 在 onPressed 裡先存好 l10n，避免 async gap 後 context 失效
                       final l10n = AppLocalizations.of(context)!;
                       showDialog(
                         context: context,
                         builder: (ctx) => AlertDialog(
                           title: Text(l10n.visitorModeTitle, style: const TextStyle(color: Colors.orange)),
                           content: Text(l10n.visitorModeDesc),
                           actions: [
                             TextButton(
                               onPressed: () => Navigator.pop(ctx),
                               child: Text(l10n.cancel),
                             ),
                             TextButton(
                               onPressed: () async {
                                 Navigator.pop(ctx);
                                 await _authService.signInAsGuest();
                                 if (mounted) {
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(builder: (_) => const AuthWrapper()),
                                    );
                                 }
                               },
                               child: Text(l10n.continueAsGuest, style: const TextStyle(fontWeight: FontWeight.bold)),
                             ),
                           ],
                         )
                       );
                    },
                  ),
                    
                  const SizedBox(height: 32),
                  
                  // 5. Terms Footer
                  Text(
                    AppLocalizations.of(context)!.termsDisclaimer,
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? backgroundColor,
    Color? textColor,
    bool isPrimary = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        icon: Icon(icon, color: textColor ?? Colors.black),
        label: Text(
          label,
          style: TextStyle(
            color: textColor ?? Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? Colors.white,
          elevation: isPrimary ? 4 : 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onPressed,
      ),
    );
  }
}
