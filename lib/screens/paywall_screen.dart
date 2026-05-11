import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/purchase_service.dart';
import '../services/analytics_service.dart'; // 📊
import '../providers/app_provider.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart'; // [NEW]

class PaywallScreen extends StatefulWidget {
  final bool isFromOnboarding;

  const PaywallScreen({super.key, this.isFromOnboarding = false});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  final PurchaseService _purchaseService = PurchaseService();
  bool _isLoading = true;
  List<ProductDetails> _products = [];

  @override
  void initState() {
    super.initState();
    _loadOfferings();
    // 📊 頁面追蹤
    AnalyticsService().logScreen('PaywallScreen');
    // 📊 埋點：Paywall 頁面被顯示
    AnalyticsService().logPaywallViewed(
      source: widget.isFromOnboarding ? 'onboarding' : 'quota_exceeded_or_manual',
    );
  }

  Future<void> _loadOfferings() async {
    setState(() => _isLoading = true);
    try {
      await _purchaseService.init();
      final products = await _purchaseService.getProducts();

      if (mounted) {
        setState(() {
          _products = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error loading offerings: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _isLoading = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      await _purchaseService.restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreSent)),
        );
      }
    } catch (e) {
      print("Restore error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _buy(ProductDetails product) async {
    setState(() => _isLoading = true);
    final l10n = AppLocalizations.of(context)!;

    // 📊 埋點：用戶點擊購買按鈕
    final planId = _resolvePlanId(product.id);
    AnalyticsService().logPurchaseTapped(planId: planId);

    _purchaseService.onPurchaseCompleted = () {
       if (mounted) {
         setState(() => _isLoading = false);
         Navigator.pop(context);
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(l10n.welcomePro)),
         );
         context.read<AppProvider>().refreshProStatus();
       }
    };

    try {
      await _purchaseService.buyNonConsumable(product);
    } catch (e) {
      print("Purchase failed start: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// 將 product ID 轉換為可讀的方案名稱
  String _resolvePlanId(String productId) {
    if (productId == PurchaseService.dailyPassId) return 'daily';
    if (productId == PurchaseService.weeklyPassId) return 'weekly';
    if (productId == PurchaseService.monthlyPassId) return 'monthly';
    return productId;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isPro = context.watch<AppProvider>().isPro;
    ProductDetails? daily;
    ProductDetails? weekly;
    ProductDetails? monthly;

    try {
      daily = _products.firstWhere((p) => p.id == PurchaseService.dailyPassId);
    } catch (_) {}

    try {
      weekly = _products.firstWhere((p) => p.id == PurchaseService.weeklyPassId);
    } catch (_) {}

    try {
      monthly = _products.firstWhere((p) => p.id == PurchaseService.monthlyPassId);
    } catch (_) {}

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Image / Gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/paywall_bg.jpg'), // Placeholder if you have one, else gradient
                  fit: BoxFit.cover,
                  opacity: 0.4,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.darkBackground, AppColors.darkSurface],
                ),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.black.withOpacity(0.3)),
              ),
            ),
          ),
          
          SafeArea(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: AppColors.brandPrimary))
              : Column(
                  children: [
                    // Navbar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                           IconButton(
                             icon: const Icon(Icons.close, color: Colors.white70, size: 28),
                             onPressed: () => Navigator.pop(context),
                           ),
                           TextButton(
                             onPressed: _restore,
                             child: Text(l10n.restorePurchases, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                           ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 10),
                            // Title & Icon
                            const Icon(Icons.flight_takeoff, color: AppColors.brandPrimary, size: 48)
                                .animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                            const SizedBox(height: 16),
                            Text(
                              widget.isFromOnboarding ? l10n.paywallTitleOnboarding : l10n.paywallTitle, // Different title
                              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                              textAlign: TextAlign.center,
                            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0),
                            const SizedBox(height: 8),
                            Text(
                              widget.isFromOnboarding ? l10n.paywallSubtitleOnboarding : l10n.paywallSubtitle, // Different subtitle
                              style: const TextStyle(color: Colors.white70, fontSize: 16),
                              textAlign: TextAlign.center,
                            ).animate().fadeIn(delay: 300.ms),
                            
                            const SizedBox(height: 40),

                            // Cards Area
                            widget.isFromOnboarding 
                            ? Column(
                                children: [
                                  // In Onboarding mode, Weekly is Hero (Free Trial)
                                  _buildHeroCard(weekly, l10n.weeklyPass, l10n.freeTrialBadge, l10n.cancelAnytime(weekly?.price ?? "--"), isRecommended: true)
                                      .animate().fadeIn(delay: 400.ms).slideX(begin: 0.2, end: 0),
                                  const SizedBox(height: 16),
                                  
                                  // Others are small
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildSmallCard(daily, l10n.dailyPass, l10n.dailyPassDesc, null)
                                            .animate().fadeIn(delay: 500.ms).slideX(begin: -0.2, end: 0),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildSmallCard(monthly, l10n.monthlyPass, l10n.monthlyPassDesc, l10n.saveBig)
                                            .animate().fadeIn(delay: 600.ms).slideX(begin: 0.2, end: 0),
                                      ),
                                    ],
                                  ),
                                ],
                              ) 
                            : Column(
                                children: [
                                  // Standard Mode: Monthly is Hero
                                  _buildHeroCard(monthly, l10n.monthlyPass, l10n.bestValue, l10n.monthlyPassProDesc, isRecommended: true)
                                      .animate().fadeIn(delay: 400.ms).slideX(begin: 0.2, end: 0),
                                  const SizedBox(height: 16),
                                  
                                  // Daily & Weekly Grid
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildSmallCard(daily, l10n.dailyPass, l10n.dailyPassDesc, null)
                                            .animate().fadeIn(delay: 500.ms).slideX(begin: -0.2, end: 0),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildSmallCard(weekly, l10n.weeklyPass, l10n.weeklyPassDesc, l10n.popular)
                                            .animate().fadeIn(delay: 600.ms).slideX(begin: 0.2, end: 0),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                            const SizedBox(height: 40),

                            // Comparison Table
                            _buildComparisonTable(l10n)
                                .animate().fadeIn(delay: 700.ms).slideY(begin: 0.2, end: 0),

                            const SizedBox(height: 30),
                            
                            // CTA Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () {
                                  // Determine product to buy
                                  // Onboarding -> Weekly (Recommended)
                                  // Standard -> Monthly (Recommended)
                                  final productToBuy = widget.isFromOnboarding ? weekly : monthly;
                                  if (productToBuy != null) {
                                    _buy(productToBuy);
                                  } else {
                                    print("No product found for CTA");
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.brandPrimary,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  elevation: 4,
                                ),
                                child: Text(
                                  widget.isFromOnboarding ? l10n.startFreeTrial : l10n.getImmediately,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.2, end: 0),
                            
                            const SizedBox(height: 16),

                            // Auto-renew Text
                            Text(
                              l10n.autoRenewable,
                              style: const TextStyle(color: Colors.white30, fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // Privacy & Terms Links
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                GestureDetector(
                                  onTap: () => _launchUrl('https://ethereal-throne-212.notion.site/Privacy-Policy-CamMenu-2ce56be2c5c2805fb297e233764a7389?source=copy_link'),
                                  child: Text(
                                    l10n.privacyPolicy,
                                    style: const TextStyle(color: Colors.white38, fontSize: 11, decoration: TextDecoration.underline),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                GestureDetector(
                                  onTap: () => _launchUrl('https://ethereal-throne-212.notion.site/Terms-of-Use-CamMenu-2ce56be2c5c28044b281cf4310fe59f2?pvs=74'),
                                  child: Text(
                                    l10n.termsOfUse,
                                    style: const TextStyle(color: Colors.white38, fontSize: 11, decoration: TextDecoration.underline),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),
                            
                            if (isPro)
                              TextButton.icon(
                                onPressed: () async {
                                   final Uri url = Uri.parse(
                                     Theme.of(context).platform == TargetPlatform.iOS
                                         ? 'https://apps.apple.com/account/subscriptions'
                                         : 'https://play.google.com/store/account/subscriptions'
                                   );
                                   if (await canLaunchUrl(url)) {
                                     await launchUrl(url);
                                   }
                                },
                                icon: const Icon(Icons.settings_backup_restore_rounded, color: Colors.white70),
                                label: Text(
                                  l10n.manageSubscription,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                              
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      print('Could not launch $url');
    }
  }

  Widget _buildHeroCard(ProductDetails? product, String title, String badge, String subtitle, {bool isRecommended = false}) {
    final price = product?.price ?? "--";
    
    return GestureDetector(
      onTap: () => product != null ? _buy(product) : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                    colors: isRecommended 
                    ? [AppColors.brandPrimary, AppColors.brandAccent] // Amber Gradient
                    : [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isRecommended ? Colors.white.withOpacity(0.5) : Colors.white10,
                width: 1.5,
              ),
              boxShadow: isRecommended 
                  ? [BoxShadow(color: AppColors.brandPrimary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))] 
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: isRecommended ? Colors.black87 : Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: isRecommended ? Colors.black54 : Colors.white54, fontSize: 15)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                     Text(price, style: TextStyle(color: isRecommended ? Colors.black : AppColors.brandPrimary, fontSize: 28, fontWeight: FontWeight.bold)),
                     if (isRecommended)
                       Text(AppLocalizations.of(context)!.autoRenew, style: TextStyle(color: Colors.black45, fontSize: 13, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          if (isRecommended)
            Positioned(
              top: -12,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.brandPrimary),
                ),
                child: Text(badge, style: const TextStyle(color: AppColors.brandPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSmallCard(ProductDetails? product, String title, String subtitle, String? badge) {
    final price = product?.price ?? "--";
    final bool isHighlighted = badge != null;

    return GestureDetector(
      onTap: () => product != null ? _buy(product) : null,
      child: Stack(
         clipBehavior: Clip.none,
         children: [
           Container(
             height: 140,
             padding: const EdgeInsets.all(16),
             decoration: BoxDecoration(
               color: Colors.white.withOpacity(0.08),
               borderRadius: BorderRadius.circular(24),
               border: Border.all(color: isHighlighted ? Colors.white30 : Colors.white10),
             ),
             child: Column(
               mainAxisAlignment: MainAxisAlignment.spaceBetween,
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                   children: [
                     Container(
                       width: double.infinity, // Ensure full width
                       child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                     ),
                     const SizedBox(height: 4),
                     Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 13)),
                   ],
                 ),
                 Text(price, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
               ],
             ),
           ),
           if (badge != null)
             Positioned(
               top: -10,
               right: 10,
               child: Container(
                 padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                 decoration: BoxDecoration(
                   color: Colors.white24,
                   borderRadius: BorderRadius.circular(12),
                 ),
                 child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
               ),
             ),
         ],
      ),
    );
  }

  Widget _buildComparisonTable(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.5), // Slate-800 like
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
             children: [
                Expanded(flex: 3, child: Text(l10n.features, style: const TextStyle(color: Colors.white54, fontSize: 14, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text(l10n.free, style: const TextStyle(color: Colors.white54, fontSize: 14, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text(l10n.pass, style: const TextStyle(color: AppColors.brandPrimary, fontSize: 14, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
             ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),
          _buildRow(l10n.dailyScans, l10n.scanLimitFree, l10n.scanLimitPro, isLast: false),
          _buildRow(l10n.ads, l10n.adSupported, l10n.noAdsDetailed, isLast: false),
          _buildRow(l10n.menuSaveFeature, l10n.lockedStatus, l10n.unlockedStatus, isLast: false),
          _buildRow(l10n.currencyFeature, l10n.lockedStatus, l10n.unlockedStatus, isLast: false),
          _buildRow(l10n.voiceFeature, l10n.lockedStatus, l10n.unlockedStatus, isLast: true),
        ],
      ),
    );
  }

  Widget _buildRow(String feature, String free, String pro, {bool isLast = false}) {
    // Determine highlight based on content comparison with "Pro" column expectations
    // Since we pass localized strings now, we can check if it matches the "positive" keys.
    // Or simpler: The "Pro" column usually highlights except if it says "Locked" (which it shouldn't for Pro).
    // Let's assume the Pro column always has the "good" value.
    final bool proHighlight = true; // In this specific table design, the third column is always the Pro/Pass column which implies the better feature status. 
    
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(feature, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500))),
          Expanded(flex: 2, child: Text(free, style: const TextStyle(color: Colors.white38, fontSize: 15), textAlign: TextAlign.center)),
          Expanded(flex: 2, child: 
             proHighlight 
               ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                   const Icon(Icons.check_circle, color: AppColors.brandPrimary, size: 16),
                   const SizedBox(width: 4),
                   Flexible(child: Text(pro, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis,),),
                 ])
               : Text(pro, style: const TextStyle(color: Colors.white, fontSize: 15), textAlign: TextAlign.center)
          ),
        ],
      ),
    );
  }
}
