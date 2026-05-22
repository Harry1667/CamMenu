import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/purchase_service.dart';
import '../services/analytics_service.dart';
import '../providers/app_provider.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';

enum PaywallTab { subscription, oneTime }

class PaywallScreen extends StatefulWidget {
  final bool isFromOnboarding;
  final PaywallTab initialTab;

  const PaywallScreen({
    super.key,
    this.isFromOnboarding = false,
    this.initialTab = PaywallTab.subscription,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  final PurchaseService _purchaseService = PurchaseService();
  bool _isLoading = true;
  List<ProductDetails> _products = [];
  late PaywallTab _tab = widget.initialTab;
  String? _selectedId;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
    AnalyticsService().logScreen('PaywallScreen');
    AnalyticsService().logPaywallViewed(
      source: widget.isFromOnboarding ? 'onboarding' : 'quota_exceeded_or_manual',
    );
  }

  @override
  void dispose() {
    // Don't leave stale callbacks pointing at this disposed State — the next
    // paywall opener would have its handlers overwritten the moment they set
    // them and find them firing on a dead widget.
    _purchaseTimeout?.cancel();
    if (_purchaseService.onPurchaseCompleted != null) {
      _purchaseService.onPurchaseCompleted = null;
    }
    if (_purchaseService.onPurchaseError != null) {
      _purchaseService.onPurchaseError = null;
    }
    super.dispose();
  }

  Future<void> _loadOfferings() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      await _purchaseService.init();
      final products = await _purchaseService.getProducts();
      if (!mounted) return;
      setState(() {
        _products = products;
        _isLoading = false;
        _loadFailed = products.isEmpty;
        // Pick the default selection from what's actually available.
        _selectedId = _pickDefaultSelection(products);
      });
    } catch (e) {
      debugPrint('Error loading offerings: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  String? _pickDefaultSelection(List<ProductDetails> products) {
    if (products.isEmpty) return null;
    final ids = products.map((p) => p.id).toSet();
    final preferred = _tab == PaywallTab.oneTime
        ? [
            PurchaseService.lifetimeId,
            PurchaseService.scanCredits30Id,
            PurchaseService.scanCredits10Id,
            PurchaseService.dailyPassId,
          ]
        : widget.isFromOnboarding
            ? [PurchaseService.weeklyPassId, PurchaseService.annualPassId]
            : [PurchaseService.annualPassId, PurchaseService.monthlyPassId];
    for (final id in preferred) {
      if (ids.contains(id)) return id;
    }
    return products.first.id;
  }

  Future<void> _restore() async {
    setState(() => _isLoading = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      await _purchaseService.restorePurchases();
      AnalyticsService().logRestoreSuccess();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreSent)),
        );
      }
    } catch (e) {
      debugPrint('Restore error: $e');
      AnalyticsService().logRestoreFailed(reason: e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Timer? _purchaseTimeout;

  void _clearPurchaseHandlers() {
    _purchaseService.onPurchaseCompleted = null;
    _purchaseService.onPurchaseError = null;
    _purchaseTimeout?.cancel();
    _purchaseTimeout = null;
  }

  Future<void> _buy(ProductDetails product) async {
    setState(() => _isLoading = true);
    final l10n = AppLocalizations.of(context)!;
    // Snapshot the references we'll need post-purchase BEFORE any async gap.
    // After Navigator.pop the BuildContext is invalid, so we resolve these now.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final appProvider = context.read<AppProvider>();

    final planId = _resolvePlanId(product.id);
    AnalyticsService().logPurchaseTapped(planId: planId);

    _purchaseService.onPurchaseCompleted = () {
      _clearPurchaseHandlers();
      if (!mounted) {
        // User dismissed paywall before purchase finished — still refresh
        // monetization so the rest of the app picks up the new Pro state.
        appProvider.refreshProStatus();
        return;
      }
      setState(() => _isLoading = false);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.welcomePro)));
      appProvider.refreshProStatus();
    };

    // If the user cancels the Apple purchase sheet or StoreKit reports an
    // error, we need to clear the loading spinner — otherwise the paywall
    // is stuck and the user can't get out (the spinner overlay hides the
    // close button).
    _purchaseService.onPurchaseError = (reason) {
      _clearPurchaseHandlers();
      if (!mounted) return;
      setState(() => _isLoading = false);
    };

    // Safety net: in rare cases (sandbox flakiness, deferred receipts) the
    // purchase stream never fires either success or error and the user is
    // left staring at a spinner. Two minutes is long enough to cover a
    // legitimate slow purchase but short enough that a stranded user can
    // recover without force-quitting the app.
    _purchaseTimeout?.cancel();
    _purchaseTimeout = Timer(const Duration(minutes: 2), () {
      if (!mounted) {
        _clearPurchaseHandlers();
        return;
      }
      _clearPurchaseHandlers();
      context.read<AppProvider>().refreshProStatus();
      setState(() => _isLoading = false);
    });

    try {
      final isConsumable = product.id == PurchaseService.scanCredits10Id ||
          product.id == PurchaseService.scanCredits30Id;
      if (isConsumable) {
        await _purchaseService.buyConsumable(product);
      } else {
        await _purchaseService.buyNonConsumable(product);
      }
    } catch (e) {
      debugPrint('Purchase failed start: $e');
      _clearPurchaseHandlers();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _resolvePlanId(String productId) {
    if (productId == PurchaseService.dailyPassId) return 'daily';
    if (productId == PurchaseService.weeklyPassId) return 'weekly';
    if (productId == PurchaseService.monthlyPassId) return 'monthly';
    if (productId == PurchaseService.annualPassId) return 'annual';
    if (productId == PurchaseService.lifetimeId) return 'lifetime';
    if (productId == PurchaseService.scanCredits10Id) return 'credits_10';
    if (productId == PurchaseService.scanCredits30Id) return 'credits_30';
    return productId;
  }

  ProductDetails? _find(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isPro = context.watch<AppProvider>().isPro;

    final annual = _find(PurchaseService.annualPassId);
    final monthly = _find(PurchaseService.monthlyPassId);
    final weekly = _find(PurchaseService.weeklyPassId);
    final daily = _find(PurchaseService.dailyPassId);
    final lifetime = _find(PurchaseService.lifetimeId);
    final credits10 = _find(PurchaseService.scanCredits10Id);
    final credits30 = _find(PurchaseService.scanCredits30Id);

    final selected = _selectedId == null ? null : _find(_selectedId!);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: Stack(
        children: [
          // Layered background: radial glow + subtle vignette.
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.7),
                  radius: 1.3,
                  colors: [Color(0xFF2A1E08), Color(0xFF0A0A12)],
                ),
              ),
            ),
          ),
          Positioned(
            top: -100,
            right: -80,
            child: _buildBlurredOrb(220, AppColors.brandPrimary.withOpacity(0.22)),
          ),
          Positioned(
            top: 120,
            left: -100,
            child: _buildBlurredOrb(180, AppColors.brandAccent.withOpacity(0.14)),
          ),

          SafeArea(
            child: _isLoading
                ? Column(
                    // Keep the top bar (which holds the close button) visible
                    // even during loading. Previously the entire body was
                    // replaced with a spinner, so any callback miss left the
                    // user with no way to leave the paywall.
                    children: [
                      _buildTopBar(l10n),
                      const Expanded(
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.brandPrimary),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _buildTopBar(l10n),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHero(l10n),
                              const SizedBox(height: 24),
                              if (_loadFailed) ...[
                                _buildEmptyState(l10n),
                                const SizedBox(height: 24),
                                _buildFeatureGrid(l10n),
                              ] else ...[
                                _buildTabSwitcher(),
                                const SizedBox(height: 20),
                                if (_tab == PaywallTab.subscription)
                                  _buildSubscriptionList(l10n, annual, monthly, weekly, daily)
                                else
                                  _buildOneTimeList(l10n, lifetime, credits30, credits10),
                                const SizedBox(height: 24),
                                _buildFeatureGrid(l10n),
                              ],
                              const SizedBox(height: 20),
                              if (isPro) _buildManageRow(l10n),
                              const SizedBox(height: 8),
                              _buildLegalRow(l10n),
                              const SizedBox(height: 100), // space for sticky CTA
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),

          // Sticky CTA at bottom (only when products loaded).
          if (!_isLoading && !_loadFailed)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildStickyCta(l10n, selected),
            ),
        ],
      ),
    );
  }

  // ─── Top bar ──────────────────────────────────────────────────────────────

  Widget _buildTopBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 26),
            onPressed: () {
              AnalyticsService().logPaywallClosed();
              Navigator.pop(context);
            },
          ),
          TextButton(
            onPressed: _restore,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white60,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            child: Text(
              l10n.restorePurchases,
              style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Hero ─────────────────────────────────────────────────────────────────

  Widget _buildHero(AppLocalizations l10n) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.brandPrimary, AppColors.brandAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandPrimary.withOpacity(0.45),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.restaurant_menu_rounded, color: Colors.black, size: 38),
        ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
        const SizedBox(height: 18),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.white, Color(0xFFFFE082)],
          ).createShader(bounds),
          child: Text(
            widget.isFromOnboarding ? l10n.paywallTitleOnboarding : l10n.paywallTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              height: 1.15,
            ),
            textAlign: TextAlign.center,
          ),
        ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2, end: 0),
        const SizedBox(height: 8),
        Text(
          widget.isFromOnboarding ? l10n.paywallSubtitleOnboarding : l10n.paywallSubtitle,
          style: const TextStyle(color: Colors.white60, fontSize: 15, height: 1.4),
          textAlign: TextAlign.center,
        ).animate().fadeIn(delay: 250.ms),
      ],
    );
  }

  // ─── Tab switcher ─────────────────────────────────────────────────────────

  Widget _buildTabSwitcher() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _buildTab(AppLocalizations.of(context)!.subscriptionTab, _tab == PaywallTab.subscription, () {
            setState(() {
              _tab = PaywallTab.subscription;
              _selectedId = widget.isFromOnboarding
                  ? PurchaseService.weeklyPassId
                  : PurchaseService.annualPassId;
            });
            AnalyticsService().logPaywallTabSwitched(tab: 'subscription');
          }),
          _buildTab(AppLocalizations.of(context)!.oneTimeTab, _tab == PaywallTab.oneTime, () {
            setState(() {
              _tab = PaywallTab.oneTime;
              _selectedId = PurchaseService.lifetimeId;
            });
            AnalyticsService().logPaywallTabSwitched(tab: 'one_time');
          }),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildTab(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [AppColors.brandPrimary, AppColors.brandAccent],
                  )
                : null,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white60,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  // ─── Subscription list (Annual / Monthly / Weekly / Daily) ────────────────

  Widget _buildSubscriptionList(
    AppLocalizations l10n,
    ProductDetails? annual,
    ProductDetails? monthly,
    ProductDetails? weekly,
    ProductDetails? daily,
  ) {
    // Order: Annual (BEST) → Monthly (POPULAR) → Weekly → Daily.
    final entries = <_PlanEntry>[
      if (annual != null)
        _PlanEntry(
          product: annual,
          title: l10n.annualPass,
          subtitle: l10n.annualSubscriptionLabel,
          badge: l10n.bestValue,
          accent: true,
          perUnitHint: _perWeekHint(l10n, annual.price, 52),
        ),
      if (monthly != null)
        _PlanEntry(
          product: monthly,
          title: l10n.monthlyPass,
          subtitle: l10n.monthlySubscriptionLabel,
          badge: l10n.popular,
          perUnitHint: _perWeekHint(l10n, monthly.price, 4.33),
        ),
      if (weekly != null)
        _PlanEntry(
          product: weekly,
          title: l10n.weeklyPass,
          subtitle: l10n.weeklySubscriptionLabel,
          badge: widget.isFromOnboarding ? l10n.freeTrialBadge : null,
        ),
      if (daily != null)
        _PlanEntry(
          product: daily,
          title: l10n.dailyPass,
          subtitle: l10n.dailyPassDesc,
        ),
    ];

    return Column(
      children: [
        for (int i = 0; i < entries.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == entries.length - 1 ? 0 : 10),
            child: _buildPlanCard(entries[i]).animate().fadeIn(delay: (350 + i * 60).ms).slideY(begin: 0.1, end: 0),
          ),
      ],
    );
  }

  // ─── One-time list (Lifetime / Credits30 / Credits10) ─────────────────────

  Widget _buildOneTimeList(
    AppLocalizations l10n,
    ProductDetails? lifetime,
    ProductDetails? credits30,
    ProductDetails? credits10,
  ) {
    final entries = <_PlanEntry>[
      if (lifetime != null)
        _PlanEntry(
          product: lifetime,
          title: l10n.lifetimeAccess,
          subtitle: l10n.lifetimeAccessDesc,
          badge: l10n.bestValue,
          accent: true,
          icon: Icons.all_inclusive_rounded,
        ),
      if (credits30 != null)
        _PlanEntry(
          product: credits30,
          title: l10n.scanCredits30,
          subtitle: l10n.scanCredits30Desc,
          badge: l10n.saveBig,
          icon: Icons.burst_mode_rounded,
        ),
      if (credits10 != null)
        _PlanEntry(
          product: credits10,
          title: l10n.scanCredits10,
          subtitle: l10n.scanCredits10Desc,
          icon: Icons.photo_camera_outlined,
        ),
    ];

    return Column(
      children: [
        for (int i = 0; i < entries.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == entries.length - 1 ? 0 : 10),
            child: _buildPlanCard(entries[i]).animate().fadeIn(delay: (350 + i * 60).ms).slideY(begin: 0.1, end: 0),
          ),
      ],
    );
  }

  // ─── Plan card (selectable) ───────────────────────────────────────────────

  Widget _buildPlanCard(_PlanEntry entry) {
    final isSelected = _selectedId == entry.product.id;

    final selectedDecoration = BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.brandPrimary.withOpacity(0.18),
          AppColors.brandAccent.withOpacity(0.10),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.brandPrimary, width: 1.6),
      boxShadow: [
        BoxShadow(
          color: AppColors.brandPrimary.withOpacity(0.20),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    );

    final idleDecoration = BoxDecoration(
      color: Colors.white.withOpacity(0.05),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withOpacity(entry.accent ? 0.18 : 0.08)),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedId = entry.product.id),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: isSelected ? selectedDecoration : idleDecoration,
            child: Row(
              children: [
                _buildRadio(isSelected),
                const SizedBox(width: 14),
                if (entry.icon != null) ...[
                  Icon(entry.icon, color: AppColors.brandPrimary, size: 22),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.subtitle,
                        style: const TextStyle(color: Colors.white54, fontSize: 12.5, height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.product.price,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (entry.perUnitHint != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        entry.perUnitHint!,
                        style: const TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (entry.badge != null)
            Positioned(
              top: -9,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.brandPrimary, AppColors.brandAccent],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandPrimary.withOpacity(0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  entry.badge!,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRadio(bool isSelected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? AppColors.brandPrimary : Colors.white24,
          width: 2,
        ),
        color: isSelected ? AppColors.brandPrimary : Colors.transparent,
      ),
      child: isSelected
          ? const Icon(Icons.check_rounded, size: 14, color: Colors.black)
          : null,
    );
  }

  // ─── Feature grid ─────────────────────────────────────────────────────────

  Widget _buildFeatureGrid(AppLocalizations l10n) {
    final features = <_Feature>[
      _Feature(Icons.all_inclusive_rounded, l10n.featureUnlimitedTitle, l10n.featureUnlimitedSubtitle),
      _Feature(Icons.block_outlined, l10n.featureNoAdsTitle, l10n.featureNoAdsSubtitle),
      _Feature(Icons.currency_exchange_rounded, l10n.featureCurrencyTitle, l10n.featureCurrencySubtitle),
      _Feature(Icons.record_voice_over_rounded, l10n.featureVoiceTitle, l10n.featureVoiceSubtitle),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.whyUpgrade,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildFeatureCell(features[0])),
                const SizedBox(width: 10),
                Expanded(child: _buildFeatureCell(features[1])),
              ],
            ),
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildFeatureCell(features[2])),
                const SizedBox(width: 10),
                Expanded(child: _buildFeatureCell(features[3])),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 500.ms);
  }

  Widget _buildFeatureCell(_Feature f) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(f.icon, color: AppColors.brandPrimary, size: 20),
          const SizedBox(height: 8),
          Text(
            f.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            f.subtitle,
            style: const TextStyle(color: Colors.white54, fontSize: 11.5, height: 1.3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ─── Sticky CTA ───────────────────────────────────────────────────────────

  Widget _buildStickyCta(AppLocalizations l10n, ProductDetails? selected) {
    final canBuy = selected != null;
    final isSubscription = _tab == PaywallTab.subscription;
    final ctaLabel = widget.isFromOnboarding && isSubscription
        ? l10n.startFreeTrial
        : l10n.getImmediately;

    return ClipRect(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0A0A12).withOpacity(0.0),
              const Color(0xFF0A0A12).withOpacity(0.85),
              const Color(0xFF0A0A12),
            ],
            stops: const [0.0, 0.35, 1.0],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: canBuy ? () => _buy(selected) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandPrimary,
                    disabledBackgroundColor: Colors.white12,
                    foregroundColor: Colors.black,
                    disabledForegroundColor: Colors.white38,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ctaLabel,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      if (canBuy) ...[
                        const SizedBox(width: 8),
                        Text(
                          '· ${selected.price}',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isSubscription ? l10n.autoRenewable : l10n.oneTimeForever,
                style: const TextStyle(color: Colors.white38, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Empty / failure state ────────────────────────────────────────────────

  Widget _buildEmptyState(AppLocalizations l10n) {
    final notFound = _purchaseService.lastNotFoundIds;
    final storeAvailable = _purchaseService.storeAvailable;
    final queryError = _purchaseService.lastQueryError;

    String mainMsg;
    String hintMsg;
    if (!storeAvailable) {
      mainMsg = l10n.loadFailedStoreUnavailable;
      hintMsg = l10n.loadFailedStoreUnavailableHint;
    } else if (notFound.length == 7) {
      mainMsg = l10n.loadFailedNotReady;
      hintMsg = l10n.loadFailedNotReadyHint;
    } else if (notFound.isNotEmpty) {
      mainMsg = l10n.loadFailedPartial;
      hintMsg = l10n.loadFailedPartialHint;
    } else {
      mainMsg = l10n.loadFailedGeneric;
      hintMsg = queryError ?? '';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shopping_bag_outlined, color: AppColors.warning, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mainMsg,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hintMsg,
            style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.5),
          ),
          if (notFound.isNotEmpty && notFound.length < 7) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final id in notFound)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '· $id',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11.5,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _loadOfferings,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(l10n.retry),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandPrimary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _restore,
              child: Text(l10n.restorePurchases,
                  style: const TextStyle(color: Colors.white54, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Manage / Legal ───────────────────────────────────────────────────────

  Widget _buildManageRow(AppLocalizations l10n) {
    return Center(
      child: TextButton.icon(
        onPressed: () async {
          final Uri url = Uri.parse('https://apps.apple.com/account/subscriptions');
          if (await canLaunchUrl(url)) await launchUrl(url);
        },
        icon: const Icon(Icons.manage_accounts_outlined, color: Colors.white54, size: 18),
        label: Text(l10n.manageSubscription, style: const TextStyle(color: Colors.white54, fontSize: 13)),
      ),
    );
  }

  Widget _buildLegalRow(AppLocalizations l10n) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegalLink(l10n.privacyPolicy,
            'https://ethereal-throne-212.notion.site/Privacy-Policy-CamMenu-2ce56be2c5c2805fb297e233764a7389?source=copy_link'),
        const SizedBox(width: 6),
        const Text('·', style: TextStyle(color: Colors.white24)),
        const SizedBox(width: 6),
        _buildLegalLink(l10n.termsOfUse,
            'https://ethereal-throne-212.notion.site/Terms-of-Use-CamMenu-2ce56be2c5c28044b281cf4310fe59f2?pvs=74'),
      ],
    );
  }

  Widget _buildLegalLink(String label, String url) {
    return GestureDetector(
      onTap: () => _launchUrl(url),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white38,
            fontSize: 11.5,
            decoration: TextDecoration.underline,
            decorationColor: Colors.white24,
          ),
        ),
      ),
    );
  }

  // ─── Decorative orb ───────────────────────────────────────────────────────

  Widget _buildBlurredOrb(double size, Color color) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withOpacity(0)],
          ),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch $url');
    }
  }

  /// Returns a "per-week" hint when we can extract a numeric price.
  /// Falls back to null if locale formatting prevents parsing.
  String? _perWeekHint(AppLocalizations l10n, String formattedPrice, double divisor) {
    final numericMatch = RegExp(r'[\d.,]+').firstMatch(formattedPrice);
    if (numericMatch == null) return null;
    final raw = numericMatch.group(0)!.replaceAll(',', '');
    final value = double.tryParse(raw);
    if (value == null || value <= 0) return null;
    final perWeek = value / divisor;
    final currencySymbol = formattedPrice.replaceAll(RegExp(r'[\d.,\s]'), '');
    final perWeekFormatted = perWeek >= 100
        ? perWeek.toStringAsFixed(0)
        : perWeek.toStringAsFixed(2);
    return l10n.perWeekApprox('$currencySymbol$perWeekFormatted');
  }
}

class _PlanEntry {
  final ProductDetails product;
  final String title;
  final String subtitle;
  final String? badge;
  final String? perUnitHint;
  final bool accent;
  final IconData? icon;
  const _PlanEntry({
    required this.product,
    required this.title,
    required this.subtitle,
    this.badge,
    this.perUnitHint,
    this.accent = false,
    this.icon,
  });
}

class _Feature {
  final IconData icon;
  final String title;
  final String subtitle;
  const _Feature(this.icon, this.title, this.subtitle);
}
