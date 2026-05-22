
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import '../providers/app_provider.dart';
import '../config/app_theme.dart';
import '../models/order_record.dart';
import '../models/menu_item.dart';
import 'package:intl/intl.dart';
import 'paywall_screen.dart';
import '../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cam_menu/services/database_service.dart';
import '../services/storage_service.dart';
import '../services/config_service.dart'; // 📣 Remote Config
import 'package:package_info_plus/package_info_plus.dart'; // 🔄 版本號
import 'package:url_launcher/url_launcher.dart'; // 🔗 開 App Store
import 'profile_screen.dart';
import 'history_screen.dart';
import '../services/analytics_service.dart'; // 📊 Analytics
import '../services/ad_service.dart'; // 🎬 Rewarded ad

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<XFile> _selectedImages = [];

  @override
  void initState() {
    super.initState();
    // 📊 頁面追蹤
    AnalyticsService().logScreen('HomeScreen');
    // 🌍 記錄 App 語言屬性
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lang = Localizations.localeOf(context).toString();
      AnalyticsService().setAppLanguage(lang);
      // 🔄 啟動後檢查強制更新
      _checkForceUpdate();
    });
  }

  /// 🔄 強制更新檢查：比較目前版本與 Remote Config 要求的最低版本
  Future<void> _checkForceUpdate() async {
    final requiredVersion = ConfigService().forceUpdateVersion.trim();
    if (requiredVersion.isEmpty) {
      print('🔄 [ForceUpdate] 不強制更新');
      return;
    }

    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version; // e.g. "1.0.0"
    print('🔄 [ForceUpdate] 目前版本: $currentVersion, 要求版本: $requiredVersion');

    if (_isVersionLower(currentVersion, requiredVersion)) {
      print('🚨 [ForceUpdate] 版本過舊，顯示強制更新對話框');
      if (mounted) _showForceUpdateDialog();
    }
  }

  /// 比較版本號，回傳 true 表示 current < required
  bool _isVersionLower(String current, String required) {
    final c = current.split('.').map(int.tryParse).toList();
    final r = required.split('.').map(int.tryParse).toList();
    for (int i = 0; i < r.length; i++) {
      final cv = i < c.length ? (c[i] ?? 0) : 0;
      final rv = r[i] ?? 0;
      if (cv < rv) return true;
      if (cv > rv) return false;
    }
    return false;
  }

  /// 強制更新對話框（無法關閉）
  void _showForceUpdateDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('🔄 需要更新', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('請更新到最新版本以繼續使用 CamMenu。'),
        actions: [
          ElevatedButton(
            onPressed: () async {
              // 跳轉到 App Store
              final url = Uri.parse('https://apps.apple.com/app/id6756558185');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
            child: const Text('前往更新'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Listen for errors and Quota
    final errorMessage = context.select<AppProvider, String?>((p) => p.errorMessage);
    if (errorMessage != null) {
      if (errorMessage == "QUOTA_EXCEEDED") {
         WidgetsBinding.instance.addPostFrameCallback((_) {
             if (ModalRoute.of(context)?.isCurrent == true) {
                _showQuotaExceededDialog(context);
             }
         });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final l10n = AppLocalizations.of(context)!;
          // Map stable error codes (thrown by services / app_provider) to
          // localized user-facing messages. Anything we don't recognise
          // falls back to `processingFailed(rawMessage)`.
          String displayMessage;
          if (errorMessage.contains("COMPLEX_MENU_ERROR")) {
            displayMessage = l10n.errorComplexMenu;
          } else if (errorMessage.contains("NOT_A_MENU")) {
            displayMessage = l10n.errorNotAMenu;
          } else if (errorMessage.contains("IMAGE_UNCLEAR")) {
            displayMessage = l10n.errorImageUnclear;
          } else {
            displayMessage = l10n.processingFailed(errorMessage);
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(displayMessage, style: const TextStyle(color: Colors.white)),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: l10n.dismiss,
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        });
      }
    }

    // Check for Expiration Alert — clear the flag BEFORE showing the dialog,
    // otherwise a rebuild between schedule and show can spawn the dialog twice.
    final showExpirationAlert = context.select<AppProvider, bool>((p) => p.showExpirationAlert);
    if (showExpirationAlert) {
        context.read<AppProvider>().dismissExpirationAlert();
        WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                title: Text(AppLocalizations.of(context)!.passExpiredTitle ?? "Pass Expired", textAlign: TextAlign.center),
                content: Text(AppLocalizations.of(context)!.passExpiredMessage ?? "Your pass has expired. Renew now to keep using premium features."),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(AppLocalizations.of(context)!.cancel, style: const TextStyle(color: Colors.grey)),
                  ),
                  TextButton(
                    onPressed: () {
                       Navigator.pop(ctx);
                       Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen()));
                    },
                    child: Text(AppLocalizations.of(context)!.renew ?? "Renew", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                  ),
                ],
              ),
            );
        });
    }

    final provider = context.watch<AppProvider>();
    final history = provider.history;
    final isDark = provider.themeMode == ThemeMode.dark;
    
    // Calculate total selected count for badges
    final selectedCount = _selectedImages.length;

    return Scaffold(
      body: Stack(
        children: [
          // Background Decor... (unchanged)
          Positioned(
            top: -50,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppColors.brandPrimary.withValues(alpha: 0.1)
                    : AppColors.brandAccent.withValues(alpha: 0.4),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
             .moveY(duration: 6.seconds, begin: 0, end: -20),
          ),
          Positioned(
            bottom: 100,
            left: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppColors.brandSecondary.withValues(alpha: 0.3)
                    : AppColors.brandPrimary.withValues(alpha: 0.2),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
             .moveY(duration: 7.seconds, begin: 0, end: 20, delay: 1.seconds),
          ),

          // Content
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header — flex 1:2:1 so Status (which can be Pro/Trial/Free of varying width)
                // always has 2× the room of the side buttons. Status is also FittedBox-wrapped
                // so it scales down on very narrow screens instead of overflowing.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        // Left: Pass button (aligned left)
                        Expanded(
                          flex: 1,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _buildHeaderButton(
                                context,
                                icon: Icons.card_membership_rounded,
                                label: AppLocalizations.of(context)!.pass,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const PaywallScreen()),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        // Middle: Status indicator (centered, can shrink to fit)
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Align(
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _buildStatusIndicator(context, provider),
                              ),
                            ),
                          ),
                        ),

                        // Right: Profile button (aligned right)
                        Expanded(
                          flex: 1,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: StreamBuilder<User?>(
                              stream: AuthService().authStateChanges,
                              builder: (context, snapshot) {
                                final user = snapshot.data;
                                Widget? avatar;
                                if (user?.photoURL != null) {
                                  avatar = Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      image: DecorationImage(image: NetworkImage(user!.photoURL!), fit: BoxFit.cover),
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                  );
                                }

                                return _buildHeaderButton(
                                  context,
                                  icon: user?.photoURL == null ? Icons.person_rounded : null,
                                  customIcon: avatar,
                                  label: AppLocalizations.of(context)!.profile,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // 📣 公告橫幅 — Remote Config announcement_text 不為空時顯示
                _buildAnnouncementBanner(context),

                // Selected Images Preview (If any)
                if (_selectedImages.isNotEmpty) ...[
                   Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.selectedPhotos,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _selectedImages.clear()),
                          child: Text(AppLocalizations.of(context)!.clearAll, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        )
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _selectedImages.length + 1, // +1 for "Add More" button
                      itemBuilder: (context, index) {
                         if (index == _selectedImages.length) {
                           // Add More Button at end of list
                           return Padding(
                             padding: const EdgeInsets.only(right: 16),
                             child: InkWell(
                               onTap: () => _showAddDialog(context),
                               borderRadius: BorderRadius.circular(16),
                               child: Container(
                                 width: 100,
                                 decoration: BoxDecoration(
                                   color: Theme.of(context).cardColor,
                                   borderRadius: BorderRadius.circular(16),
                                   border: Border.all(color: Theme.of(context).dividerColor, style: BorderStyle.solid),
                                 ),
                                 child: const Icon(Icons.add_a_photo, color: Colors.grey),
                               ),
                             ),
                           );
                         }
                         
                         // Image Thumbnail
                         final file = _selectedImages[index];
                         return Padding(
                           padding: const EdgeInsets.only(right: 12),
                           child: Stack(
                             children: [
                               ClipRRect(
                                 borderRadius: BorderRadius.circular(16),
                                 child: Image.file(
                                   File(file.path),
                                   width: 100,
                                   height: 100,
                                   fit: BoxFit.cover,
                                 ),
                               ),
                               Positioned(
                                 top: 4, right: 4,
                                 child: GestureDetector(
                                   onTap: () => setState(() => _selectedImages.removeAt(index)),
                                   child: Container(
                                     decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                     padding: const EdgeInsets.all(4),
                                     child: const Icon(Icons.close, color: Colors.white, size: 14),
                                   ),
                                 ),
                               )
                             ],
                           ),
                         );
                      },
                    ),
                  ),
                  const Divider(height: 32),
                ],

                // List
                Expanded(
                  child: StreamBuilder<User?>(
                     stream: FirebaseAuth.instance.authStateChanges(),
                     builder: (context, authSnapshot) {
                        final user = authSnapshot.data;
                        // 1. Not Logged In -> Show Local History (or Empty)
                        if (user == null) {
                           return history.isEmpty
                              ? _buildEmptyState(context)
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                                  itemCount: history.length,
                                  itemBuilder: (context, index) {
                                    final record = history[index];
                                    return _buildHistoryItem(context, record, index);
                                  },
                                );
                        }

                        // 2. Logged In -> Fetch Cloud History
                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .collection('history')
                              .orderBy('created_at', descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                             if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
                             if (snapshot.connectionState == ConnectionState.waiting) {
                               return const Center(child: CircularProgressIndicator());
                             }
                             
                             Widget _buildHistoryList(List<OrderRecord> records, List<DocumentSnapshot> cloudDocs) {
    if (records.isEmpty && cloudDocs.isEmpty) {
       return _buildEmptyState(context);
    }

    // Combine Local + Cloud (Basic merge, ideally de-dupe by ID if user saved locally then synced)
    // Fix: When logged in, we only show Cloud Records to avoid duplication with local cache
    List<dynamic> combinedList = [];
    
    // 1. Local Records - SKIPPED when logged in to avoid duplicates
    // combinedList.addAll(records); 
    
    // 2. Cloud Records
    // Convert docs to a simple map wrapper or specialized object
    for (var doc in cloudDocs) {
      combinedList.add(doc);
    }
    
    // Sort by timestamp descending
    combinedList.sort((a, b) {
       int timeA = (a is OrderRecord) ? a.timestamp : (a as DocumentSnapshot).get('created_at').millisecondsSinceEpoch;
       int timeB = (b is OrderRecord) ? b.timestamp : (b as DocumentSnapshot).get('created_at').millisecondsSinceEpoch;
       return timeB.compareTo(timeA);
    });

    // Group items by date
    Map<String, List<dynamic>> groupedItems = {};
    for (var item in combinedList) {
       int timestamp = (item is OrderRecord) ? item.timestamp : (item as DocumentSnapshot).get('created_at').millisecondsSinceEpoch;
       DateTime date = DateTime.fromMillisecondsSinceEpoch(timestamp);
       String dateKey = DateFormat('yyyy-MM-dd').format(date); // Use ISO format for sorting keys correctly if needed, but display will differ
       
       if (!groupedItems.containsKey(dateKey)) {
         groupedItems[dateKey] = [];
       }
       groupedItems[dateKey]!.add(item);
    }

    // Build list with separators
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 100),
      // We don't use simple itemCount, we iterate map keys
      itemCount: groupedItems.length, 
      itemBuilder: (context, groupIndex) {
         String dateKey = groupedItems.keys.elementAt(groupIndex);
         List<dynamic> itemsInGroup = groupedItems[dateKey]!;
         
         // Format display date: "Jan 14"
         DateTime date = DateFormat('yyyy-MM-dd').parse(dateKey);
         String displayDate = DateFormat('MMM d').format(date);
         
         return Column(
           crossAxisAlignment: CrossAxisAlignment.stretch,
           children: [
             // Date Header
             Padding(
               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24), // Adjusted padding
               child: Row(
                 children: [
                   Expanded(child: Divider(color: Theme.of(context).dividerColor)),
                   Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 16),
                     child: Text(
                       displayDate,
                       style: TextStyle(
                         color: Theme.of(context).primaryColor, // Use generic primary color or specific style
                         fontWeight: FontWeight.bold,
                         fontSize: 14,
                       ),
                     ),
                   ),
                   Expanded(child: Divider(color: Theme.of(context).dividerColor)),
                 ],
               ),
             ),
             
             // List of items for this date
             ...itemsInGroup.asMap().entries.map((entry) {
                int index = entry.key;
                var item = entry.value;
                if (item is OrderRecord) {
                   return _buildHistoryItem(context, item, index)
                        .animate()
                        .fadeIn(); // Simple fade
                } else {
                   var doc = item as DocumentSnapshot;
                   var data = doc.data() as Map<String, dynamic>;
                   // Create dummy OrderRecord for UI reuse (or refactor buildHistoryItem)
                   // Refactoring reuse:
                   int timestamp = (data['created_at'] as Timestamp).millisecondsSinceEpoch;
                   return _buildHistoryItem(
                      context,
                      OrderRecord(
                        id: doc.id,
                        timestamp: timestamp,
                        items: [], // Not needed for list view summary usually if just counting
                        totalAmount: (data['total_price'] ?? 0).toDouble(),
                        currency: data['currency'] ?? 'NT\$',
                        imagePaths: [],
                        imageBase64: data['image_base64'], // This might be heavy if not thumbnail
                        imageUrl: data['image_url'], // [NEW] Legacy support
                      ),
                      index,
                      data
                   ).animate().fadeIn();
                }
             }).toList(),
           ],
         );
      },
    );
  }
                             
                             final docs = snapshot.data?.docs ?? [];
                             return _buildHistoryList(history, docs);
                          },
                        );
                     },
                  ),
                ),
              ],
            ),
          ),

          // FAB Area
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 20,
            right: 20,
            child: _selectedImages.isNotEmpty 
            ? // Process Button (When images selected)
              Container(
                height: 64,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    colors: [AppColors.brandPrimary, AppColors.brandAccent],
                  ),
                  boxShadow: [
                    BoxShadow(color: AppColors.brandPrimary.withValues(alpha:0.4), blurRadius: 20, offset: const Offset(0, 10))
                  ],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                  ),
                  onPressed: () {
                    // Start Processing
                    // Pass a COPY of the list because we clear the original immediately
                    print("[UITrace] Process button pressed. Processing ${_selectedImages.length} images.");
                    context.read<AppProvider>().processImages(List.from(_selectedImages));
                    setState(() {
                       _selectedImages.clear(); // Clear local state after submitting
                    });
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                        Text(
                          AppLocalizations.of(context)!.processPhotos(selectedCount),
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ),
              ).animate().scale(curve: Curves.elasticOut, duration: 400.ms)
            : // Add Button (Default)
              Container(
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    colors: [AppColors.brandPrimary, AppColors.brandAccent],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandPrimary.withValues(alpha:0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    )
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(32),
                    onTap: () => _showAddDialog(context),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add, color: Colors.white, size: 28),
                        const SizedBox(width: 8),
                        Text(
                          AppLocalizations.of(context)!.newOrder,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().scale(delay: 500.ms, duration: 400.ms, curve: Curves.easeOutBack),
          ),
        ],
      ),
    );
  }

  void _showQuotaExceededDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final adReady = AdService().isRewardedReady && ConfigService().rewardedAdEnabled;
    final isGuest = AuthService().isGuestNotifier.value;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isGuest ? l10n.guestQuotaTitle : l10n.pointsExhaustedTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          isGuest ? l10n.guestQuotaMessage : l10n.pointsExhaustedMessage,
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Primary action — guest sees "buy without sign-in" (one-time tab),
              // signed-in users see standard upgrade.
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogCtx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaywallScreen(
                          initialTab: isGuest ? PaywallTab.oneTime : PaywallTab.subscription,
                        ),
                      ),
                    );
                    context.read<AppProvider>().clearError();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandPrimary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    isGuest ? l10n.guestBuyNoSignIn : l10n.getImmediately,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Guest-only: sign-in to unlock trial
              if (isGuest) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      context.read<AppProvider>().clearError();
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ProfileScreen()),
                      );
                    },
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: Text(l10n.guestSignInForTrial),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: BorderSide(color: AppColors.brandPrimary.withValues(alpha: 0.6)),
                      foregroundColor: AppColors.brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Rewarded ad (both guest & signed-in, if ready)
              if (adReady)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(dialogCtx);
                      context.read<AppProvider>().clearError();
                      final earned = await AdService().showRewardedAd();
                      if (!context.mounted) return;
                      if (earned) {
                        await context.read<AppProvider>().grantBonusScanFromAd();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.watchAdReward)),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.watchAdNotReady)),
                        );
                      }
                    },
                    icon: const Icon(Icons.play_circle_outline, size: 18),
                    label: Text(l10n.watchAdForScan),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                  ),
                ),
              if (adReady) const SizedBox(height: 4),

              // Tertiary: cancel
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  context.read<AppProvider>().clearError();
                },
                child: Text(l10n.cancel, style: const TextStyle(color: Colors.grey)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isDark
                      ? [AppColors.brandPrimary.withValues(alpha: 0.15), AppColors.brandAccent.withValues(alpha: 0.08)]
                      : [AppColors.brandAccent.withValues(alpha: 0.3), AppColors.brandPrimary.withValues(alpha: 0.1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: 52,
                color: isDark ? AppColors.brandPrimary.withValues(alpha: 0.7) : AppColors.brandPrimary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context)!.noOrdersYet,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              AppLocalizations.of(context)!.tapToAddPhotos,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).disabledColor,
                    height: 1.5,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => _showAddDialog(context),
              icon: const Icon(Icons.add_a_photo_rounded, size: 20),
              label: Text(AppLocalizations.of(context)!.newOrder),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
      ),
    );
  }

  Widget _buildHistoryItem(BuildContext context, OrderRecord record, int index, [Map<String, dynamic>? cloudData]) {
    final date = DateTime.fromMillisecondsSinceEpoch(record.timestamp);
    final isDark = Theme.of(context).brightness == Brightness.dark;


    final child = Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8), 
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            if (cloudData != null) {
               Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => HistoryDetailScreen(data: cloudData),
                  ),
               );
            } else {
               context.read<AppProvider>().loadOrder(record);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Image Thumbnail or Count Badge
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: (record.imagePaths.isNotEmpty || record.imageBase64 != null)
                        ? null 
                        : LinearGradient(
                            colors: isDark 
                              ? [AppColors.brandSecondary.withValues(alpha:0.8), AppColors.darkSurface]
                              : [AppColors.brandAccent.withValues(alpha:0.3), AppColors.lightSurface],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    image: (record.imageBase64 != null)
                        ? _tryBase64Image(record.imageBase64!)
                        : (record.imageUrl != null
                             ? DecorationImage(
                                  image: NetworkImage(record.imageUrl!),
                                  fit: BoxFit.cover,
                               )
                             : (record.imagePaths.isNotEmpty && File(StorageService().resolveImagePathSync(record.imagePaths.first)).existsSync()
                                ? DecorationImage(
                                    image: FileImage(File(StorageService().resolveImagePathSync(record.imagePaths.first))),
                                    fit: BoxFit.cover,
                                  )
                                : null)),
                  ),
                  child: (record.imageBase64 != null || record.imageUrl != null ||
                          (record.imagePaths.isNotEmpty && File(StorageService().resolveImagePathSync(record.imagePaths.first)).existsSync()))
                      ? null // image shown as background
                      : Center(
                          child: Text(
                            '${record.items.length}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.brandPrimary : AppColors.brandPrimary,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 16),
                
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (record.restaurantName != null && record.restaurantName!.isNotEmpty)
                        Text(
                          record.restaurantName!,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        DateFormat('MMM d · h:mm a').format(date),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                           color: Theme.of(context).disabledColor,
                           fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (record.items.isNotEmpty)
                        Text(
                          '${record.items.length} items',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).disabledColor,
                          ),
                        ),
                    ],
                  ),
                ),

                // Price
                Text(
                  '${record.currency}${record.totalAmount.toStringAsFixed(0)}', 
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (cloudData != null) {
       return Dismissible(
         key: Key(record.id),
         direction: DismissDirection.endToStart,
         background: Container(
           margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
           alignment: Alignment.centerRight,
           decoration: BoxDecoration(
             color: Theme.of(context).colorScheme.error,
             borderRadius: BorderRadius.circular(24),
           ),
           child: const Padding(
             padding: EdgeInsets.only(right: 32),
             child: Icon(Icons.delete, color: Colors.white, size: 32),
           ),
         ),
         confirmDismiss: (_) async {
            return await showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(AppLocalizations.of(context)!.deleteConfirm),
                content: Text(AppLocalizations.of(context)!.deleteIrreversible),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(AppLocalizations.of(context)!.cancel),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(AppLocalizations.of(context)!.delete, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ],
              ),
            );
         },
         onDismissed: (_) async {
             final uid = FirebaseAuth.instance.currentUser?.uid;
             if (uid != null) {
                await DatabaseService().deleteScanRecord(uid, record.id);
                // No need to set state locally if listening to stream, but usually HomeScreen uses Future/Stream?
                // HomeScreen uses combinedList which is local + passed cloud keys.
                // Actually HomeScreen uses StreamBuilder on HomeScreenState? 
                // Ah, HomeScreen uses StreamBuilder for cloudDocs! So it will auto-update.
             }
         },
         child: child,
       );
    } 
    
    return child;
  }

  void _showAddDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context)!.addPhotos, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    context, 
                    icon: Icons.camera_alt_rounded, 
                    label: AppLocalizations.of(context)!.camera,
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    }
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _buildActionButton(
                    context, 
                    icon: Icons.photo_library_rounded, 
                    label: AppLocalizations.of(context)!.gallery,
                    onTap: () {
                      Navigator.pop(context);
                      _pickMultiImage();
                    }
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    try {
      // For camera, we only get 1 image
      final XFile? image = await picker.pickImage(source: source);
      if (image != null) {
        print("[UITrace] Single image picked: ${image.path}");
        AnalyticsService().logPhotoSource(source: 'camera');
        setState(() {
          _selectedImages.add(image);
        });
      } else {
        print("[UITrace] Image pick cancelled (single)");
      }
    } catch (e) {
      print("[UITrace] Error picking image: $e");
    }
  }

  Future<void> _pickMultiImage() async {
    final ImagePicker picker = ImagePicker();
    try {
      // Pick multiple
      final List<XFile> images = await picker.pickMultiImage();
      if (images.isNotEmpty) {
        print("[UITrace] Multi images picked: ${images.length}");
        AnalyticsService().logPhotoSource(source: 'library');
        setState(() {
          _selectedImages.addAll(images);
        });
      } else {
         print("[UITrace] Image pick cancelled (multi)");
      }
    } catch (e) {
      print("[UITrace] Error picking images: $e");
    }
  }

  Widget _buildActionButton(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? AppColors.sun900.withValues(alpha:0.3) : AppColors.sun100,
              ),
              child: Icon(icon, color: isDark ? AppColors.citrus400 : AppColors.citrus600, size: 28),
            ),
            const SizedBox(height: 16),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHeaderButton(BuildContext context, {IconData? icon, Widget? customIcon, required String label, required VoidCallback onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final iconOnly = screenWidth < 360;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: iconOnly ? 10 : 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            customIcon ?? Icon(icon!, size: 20, color: isDark ? Colors.white : Colors.black87),
            if (!iconOnly) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Consumer<AppProvider>(
        builder: (context, provider, child) {
          return AlertDialog(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(AppLocalizations.of(context)!.settings, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
            content: Container(
              width: double.maxFinite,
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- 0. Auth Section (Dynamic) ---
                  StreamBuilder<User?>(
                    stream: AuthService().authStateChanges, // You might need to expose instance or make static
                    builder: (context, snapshot) {
                       final user = snapshot.data;
                       if (user == null) {
                         // Not Logged In
                         return Column(
                           children: [
                             SizedBox(
                               width: double.infinity,
                               child: ElevatedButton.icon(
                                 icon: const Icon(Icons.login),
                                 label: Text(AppLocalizations.of(context)!.signInGoogle),
                                 style: ElevatedButton.styleFrom(
                                   backgroundColor: Colors.white,
                                   foregroundColor: Colors.black,
                                   elevation: 1,
                                 ),
                                 onPressed: () async {
                                    final u = await AuthService().signInWithGoogle();
                                    if (u != null) Navigator.pop(context); // Close on success
                                 },
                               ),
                             ),
                             if (Platform.isIOS)
                               Padding(
                                 padding: const EdgeInsets.only(top: 8),
                                 child: SizedBox(
                                   width: double.infinity,
                                   height: 44,
                                   child: SignInWithAppleButton(
                                     onPressed: () async {
                                        final u = await AuthService().signInWithApple();
                                        if (u != null && mounted) Navigator.pop(context);
                                     },
                                     text: AppLocalizations.of(context)!.signInApple,
                                     style: Theme.of(context).brightness == Brightness.dark
                                         ? SignInWithAppleButtonStyle.white
                                         : SignInWithAppleButtonStyle.black,
                                     borderRadius: BorderRadius.circular(8),
                                   ),
                                 ),
                               ),
                             const Divider(),
                           ],
                         );
                       } else {
                         // Logged In
                         return Column(
                           children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
                                  child: user.photoURL == null ? const Icon(Icons.person) : null,
                                ),
                                title: Text(
                                  user.displayName ?? user.email ?? "User",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  user.email ?? user.uid,
                                  style: const TextStyle(fontSize: 10),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.logout, color: Colors.grey),
                                  onPressed: () => AuthService().signOut(),
                                ),
                              ),
                              const Divider(),
                           ],
                         );
                       }
                    },
                  ),
                  
                  // 1. Language Setting REMOVED (Handled by System)
                  
                  // 1. Currency Setting (Moved up)
                  _buildSettingItem(
                    context,
                    icon: Icons.currency_exchange,
                    title: AppLocalizations.of(context)!.targetCurrency, 
                    child: _buildDropdownPill<String>(
                      context,
                      value: provider.targetCurrency,
                      items: ['TWD', 'USD', 'JPY', 'KRW', 'CNY', 'HKD', 'EUR', 'GBP']
                          .map((val) => _buildDropdownItem(val, val))
                          .toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) provider.setTargetCurrency(newValue);
                      },
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 2. Theme Setting (Tri-state)
                  _buildSettingItem(
                    context,
                    icon: provider.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
                    title: AppLocalizations.of(context)!.darkMode, // Keeping label as "Dark Mode" or "Appearance" might be better but reusing key
                    child: _buildDropdownPill<ThemeMode>(
                      context,
                      value: provider.themeMode,
                      items: [
                         _buildDropdownItem(ThemeMode.system, AppLocalizations.of(context)!.followSystem),
                         _buildDropdownItem(ThemeMode.light, AppLocalizations.of(context)!.lightMode),
                         _buildDropdownItem(ThemeMode.dark, AppLocalizations.of(context)!.darkMode),
                      ],
                      onChanged: (ThemeMode? newMode) {
                        if (newMode != null) provider.setThemeMode(newMode);
                      },
                    ),
                  ),
                  
                  const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),

                  // 4. Clear History
                  InkWell(
                    onTap: () {
                      Navigator.pop(context); // Close dialog first
                      provider.clearHistory();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.of(context)!.clearHistory, 
                            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)
                          ),
                        ],
                      ),
                    ),
                  ),

                   const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),

                   // 5. Developer Options
                   ExpansionTile(
                     title: const Text("Developer Options", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                     leading: const Icon(Icons.bug_report, color: Colors.grey),
                     children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                              ActionChip(
                               label: const Text("Set Daily VIP"),
                               onPressed: () {
                                 provider.debugSetPro(1, type: 'daily');
                                 Navigator.pop(context);
                                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dev: Set Daily VIP")));
                               },
                             ),
                             ActionChip(
                               label: const Text("Set Weekly VIP"),
                               onPressed: () {
                                 provider.debugSetPro(7, type: 'weekly');
                                 Navigator.pop(context);
                                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dev: Set Weekly VIP")));
                               },
                             ),
                             ActionChip(
                               label: const Text("Set Monthly VIP"),
                               onPressed: () {
                                 provider.debugSetPro(30, type: 'monthly');
                                 Navigator.pop(context);
                                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dev: Set Monthly VIP")));
                               },
                             ),
                              ActionChip(
                               label: const Text("Reset to Free"),
                               backgroundColor: Colors.red.withValues(alpha:0.1),
                               onPressed: () {
                                 provider.debugResetMonetization();
                                 Navigator.pop(context);
                                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dev: Reset to Free")));
                               },
                             ),
                             ActionChip(
                               label: const Text("Inc Daily Usage"),
                               backgroundColor: Colors.orange.withValues(alpha:0.1),
                               onPressed: () {
                                 provider.debugIncrementStats();
                                 Navigator.pop(context);
                                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dev: Daily Usage +1")));
                               },
                             ),
                          ],
                        ),
                        const SizedBox(height: 10),
                     ],
                   ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- UI Helpers for Settings Dialog ---

  Widget _buildSettingItem(BuildContext context, {required IconData icon, required String title, required Widget child}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha:0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Theme.of(context).primaryColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title, 
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            maxLines: 2, 
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        child,
      ],
    );
  }

  Widget _buildDropdownPill<T>(BuildContext context, {
    required T value, 
    required List<DropdownMenuItem<T>> items, 
    required ValueChanged<T?> onChanged
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          items: items,
          onChanged: onChanged,
          borderRadius: BorderRadius.circular(16),
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyMedium?.color,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
        ),
      ),
    );
  }

  DropdownMenuItem<T> _buildDropdownItem<T>(T value, String text) {
    return DropdownMenuItem<T>(
      value: value,
      child: Text(text),
    );
  }

  Widget _buildStatusIndicator(BuildContext context, AppProvider provider) {
    if (provider.isPro) {
        return GestureDetector(
          onTap: () {
             Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen()));
          },
          child: Container(
            padding: const EdgeInsets.all(2), // Border width
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.purple, Colors.blue, Colors.green, Colors.yellow, Colors.orange, Colors.red],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
               decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor, 
                  borderRadius: BorderRadius.circular(18),
               ),
               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
               child: Row(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                   const Icon(Icons.stars, color: Colors.amber, size: 20),
                   const SizedBox(width: 8),
                   Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       const Text("Travel Pass", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                       if (provider.proExpirationDate != null)
                         Builder(
                           builder: (context) {
                              final date = provider.proExpirationDate!;
                              final diff = date.difference(DateTime.now());
                              final isUrgent = diff.inHours < 3; 
                              
                              return Text(
                                _formatExpiry(date),
                                style: TextStyle(
                                  fontSize: 10, 
                                  color: isUrgent ? Colors.red : Colors.grey, 
                                  fontWeight: FontWeight.bold
                                )
                              );
                           }
                         ),
                     ],
                   ),
                 ],
               ),
            ),
          ),
        );
    }

    // Trial badge — new users get unlimited for N days.
    if (provider.isInTrial) {
      final l10n = AppLocalizations.of(context)!;
      final days = provider.trialDaysRemaining.clamp(1, 999);
      return GestureDetector(
        onTap: () {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen()));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.brandPrimary.withValues(alpha: 0.18),
                AppColors.brandAccent.withValues(alpha: 0.10),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.brandPrimary.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.card_giftcard_rounded, color: AppColors.brandPrimary, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.trialActiveBadge(days),
                  style: const TextStyle(
                    color: AppColors.brandPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final dailyRemaining = (provider.dailyLimit - provider.dailyUsage).clamp(0, 999);
    final credits = provider.scanCredits;
    final total = provider.dailyLimit;
    final hasAnything = dailyRemaining > 0 || credits > 0;

    Color badgeColor = hasAnything ? Colors.green : Colors.red;

    // Split daily quota from paid/earned credits so a 30-credit purchase
    // doesn't render as "Free (31/1)". Daily resets, credits don't.
    final label = credits > 0
        ? "Free ($dailyRemaining/$total) +$credits"
        : "Free ($dailyRemaining/$total)";

    return GestureDetector(
      onTap: () {
         Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen()));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: badgeColor.withValues(alpha:0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: badgeColor.withValues(alpha:0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt, color: badgeColor, size: 20),
            const SizedBox(width: 8),
            Text(
               label,
               style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 15)
            ),
          ],
        ),
      ),
    );
  }

  DecorationImage? _tryBase64Image(String base64) {
    try {
      return DecorationImage(
        image: MemoryImage(base64Decode(base64)),
        fit: BoxFit.cover,
      );
    } catch (_) {
      return null;
    }
  }

  String _formatExpiry(DateTime date) {
    if (date.isBefore(DateTime.now())) return "Expired";
    
    final diff = date.difference(DateTime.now());
    
    // Logic: 
    // < 3 hours: Show Red/Orange icon implicitly by parent checking this string? 
    // Actually the icon color is static Amber in parent. 
    // We should return styled Widget or handle style in parent.
    // Parent calls: Text(_formatExpiry(...), style: ...)
    // So we just return string here.
    
    if (diff.inHours < 24) {
       // Countdown
       return "Expires in ${diff.inHours}h ${diff.inMinutes % 60}m";
    } else {
       return "Exp: ${DateFormat('MM/dd').format(date)}";
    }
  }

  // ══════════════════════════════════════════════════════════
  // 📣 公告橫幅
  // ══════════════════════════════════════════════════════════

  /// 本次 session 是否已被用戶關閉
  bool _announcementDismissed = false;

  /// 📣 從 Remote Config 讀取公告文字
  /// 若為空字串 或 已關閉 → 不顯示（回傳 SizedBox.shrink()）
  Widget _buildAnnouncementBanner(BuildContext context) {
    if (_announcementDismissed) return const SizedBox.shrink();

    // 根據當前語言取得對應公告（zh / en / ja 自動選擇）
    final languageCode = Localizations.localeOf(context).languageCode;
    final text = ConfigService().getAnnouncementForLocale(languageCode);
    if (text.isEmpty) return const SizedBox.shrink();

    print('📣 [Announcement] 語言=$languageCode 顯示公告: $text');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        // 橙色系漸層，顯眼但不過分
        gradient: LinearGradient(
          colors: [
            AppColors.brandPrimary.withValues(alpha:0.85),
            AppColors.brandAccent.withValues(alpha:0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha:0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.campaign_rounded, color: Colors.black87, size: 20),
          const SizedBox(width: 10),
          // 公告文字（可多行）
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // 關閉按鈕（只在本次 session 內有效）
          GestureDetector(
            onTap: () {
              print('📣 [Announcement] 用戶關閉公告');
              setState(() => _announcementDismissed = true);
            },
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close, color: Colors.black54, size: 18),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.3, end: 0);
  }
}
