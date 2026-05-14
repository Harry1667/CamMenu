
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🔓 開發者模式持久化

import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../services/analytics_service.dart'; // 📊 Analytics
import '../providers/app_provider.dart';
import '../config/app_theme.dart';
import 'developer_screen.dart'; // 開發者模式頁面
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final DatabaseService _dbService = DatabaseService();
  bool _isUploading = false;
  bool _isDeletingAccount = false;
  final TextEditingController _nameController = TextEditingController();
  String? _guestAvatarPath;
  String _version = '';
  String _cacheSize = '';
  bool _isDevMode = false; // Dev Mode State（內部顯示用）

  // 🔓 開發者模式：連點 7 次 + SharedPreferences 持久化解鎖狀態
  int _tapCount = 0;
  bool _devModeEnabled = false; // 是否已永久解鎖
  static const String _devModeKey = 'dev_mode_enabled';

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('ProfileScreen'); // 📊 頁面追蹤
    if (_authService.isGuestNotifier.value) {
      _loadGuestProfile();
    }
    _loadVersion();
    _loadCacheSize();
    _loadDevModeState(); // 🔓 讀取持久化狀態
  }

  /// 🔓 讀取 SharedPreferences 內的開發者模式狀態
  Future<void> _loadDevModeState() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_devModeKey) ?? false;
    if (mounted) setState(() => _devModeEnabled = enabled);
    print('🔓 [Dev] devModeEnabled = $enabled');
  }

  /// 🔓 連點版本號 7 次解鎖開發者模式
  Future<void> _handleVersionTap() async {
    _tapCount++;
    print('🔓 [Dev] 點擊次數: $_tapCount/7');

    if (_tapCount >= 7) {
      _tapCount = 0; // 重置計數

      if (_devModeEnabled) {
        // 已解鎖 → 直接進入
        _enterDeveloperScreen();
      } else {
        // 未解鎖 → 請求輸入密碼
        _showDevUnlockDialog();
      }
    }
  }

  /// 🔓 進入開發者頁面
  void _enterDeveloperScreen() {
    print('🛠️ [Dev] 進入開發者模式');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DeveloperScreen(),
        fullscreenDialog: true,
      ),
    ).then((_) {
      // 從開發者頁面返回後，重新讀取狀態（可能已被套件內部關閉）
      _loadDevModeState();
    });
  }
  
  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) setState(() => _version = 'v${info.version} (${info.buildNumber})');
  }

  Future<void> _confirmAndDeleteAccount(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteAccount, style: const TextStyle(color: Colors.red)),
        content: Text(l10n.deleteAccountConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.delete,
              style: TextStyle(
                color: Theme.of(ctx).colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => _isDeletingAccount = true);

    try {
      await _authService.deleteAccount();
      if (!mounted) return;
      navigator.popUntil((route) => route.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteAccountSuccess)));
    } on ReauthCancelledException {
      // User dismissed the re-auth picker. Nothing was deleted — stay silent.
    } catch (e, stack) {
      // Don't surface raw Firebase error codes; log to Crashlytics and show
      // a generic, localised message instead.
      try {
        FirebaseCrashlytics.instance.recordError(e, stack, reason: 'deleteAccount');
      } catch (_) {}
      if (mounted) {
        final code = Localizations.localeOf(context).languageCode;
        final msg = {
          'en': 'Could not delete account. Please try again later.',
          'zh': '無法刪除帳號，請稍後再試。',
          'ja': 'アカウントを削除できませんでした。後ほどお試しください。',
        }[code] ?? 'Could not delete account. Please try again later.';
        messenger.showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _isDeletingAccount = false);
    }
  }

  Future<void> _loadCacheSize() async {
    try {
      final tempDir = await getTemporaryDirectory();
      int totalSize = 0;
      
      if (tempDir.existsSync()) {
        tempDir.listSync(recursive: true, followLinks: false).forEach((FileSystemEntity entity) {
          if (entity is File) {
            totalSize += entity.lengthSync();
          }
        });
      }
      
      if (mounted) {
        setState(() {
          _cacheSize = (totalSize / (1024 * 1024)).toStringAsFixed(1) + ' MB';
        });
      }
    } catch (e) {
      print("Error calc cache: $e");
    }
  }

  Future<void> _clearCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        final List<FileSystemEntity> children = tempDir.listSync();
        for (final child in children) {
          try {
            // Avoid deleting the cache manager's database files if they are in use
            if (child.path.endsWith('.db') || child.path.endsWith('.db-shm') || child.path.endsWith('.db-wal')) {
              continue;
            }
            child.deleteSync(recursive: true);
          } catch (e) {
            // Ignore individual file deletion errors (e.g. file in use)
            debugPrint("Skipping file: ${child.path}, error: $e");
          }
        }
      }
      _loadCacheSize();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(AppLocalizations.of(context)!.processingComplete)),
        );
      }
    } catch (e) {
      debugPrint("Error clearing cache: $e");
    }
  }

  // ... (rest of the file until Widget build)



  Future<void> _loadGuestProfile() async {
    final profile = await StorageService().getGuestProfile();
    final avatarName = profile['avatar'];
    String? fullPath;
    
    if (avatarName != null) {
      // Reconstruct absolute path for iOS Sandbox consistency
      try {
        final directory = await getApplicationDocumentsDirectory();
        fullPath = '${directory.path}/$avatarName';
        
        // Optional: Check if file exists, if not, maybe it was an old absolute path?
        if (!File(fullPath).existsSync()) {
           // Fallback: If the stored value was somehow an absolute path from before or file is gone
           // Try to see if it works as is (for legacy support during dev) or just ignore
           if (File(avatarName).existsSync()) {
              fullPath = avatarName;
           } else {
              fullPath = null; // Invalid
           }
        }
      } catch (e) {
        debugPrint("Error reconstructing guest avatar path: $e");
      }
    }

    if (mounted) {
      setState(() {
        if (profile['name'] != null) _nameController.text = profile['name']!;
        _guestAvatarPath = fullPath;
      });
    }
  }
  void _updateAvatar() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
    
    if (pickedFile != null) {
      setState(() => _isUploading = true);
      
      File file = File(pickedFile.path);

      // Check Guest Mode
      if (_authService.isGuestNotifier.value) {
        try {
          // Save locally for guest
          final directory = await getApplicationDocumentsDirectory();
          final String fileName = 'guest_avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final File localImage = await file.copy('${directory.path}/$fileName');
          
          // Update StorageService
          await StorageService().setGuestProfile(
            name: _nameController.text.isNotEmpty ? _nameController.text : AppLocalizations.of(context)!.guestNameDefault, 
            avatarPath: fileName // Store only filename for iOS compatibility
          );
          
          debugPrint("✅ Guest Avatar saved locally: ${localImage.path} (Name: $fileName)");
        } catch (e) {
          debugPrint("❌ Failed to save guest avatar: $e");
        }
      } else {
        // Cloud User
        await _dbService.updateUserAvatar(file);
      }
      
      if (mounted) {
        setState(() => _isUploading = false);
        // Force refresh of profile data if needed, or just let setState handle it 
        // if UI reads from StorageService directly (it currently initializes in initState).
        // We might need to update the _guestAvatarPath variable if we have one.
        // Let's re-fetch the guest profile to update UI.
        if (_authService.isGuestNotifier.value) {
          _loadGuestProfile();
        }

        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(AppLocalizations.of(context)!.processingComplete)), 
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to Auth State
    final user = context.watch<User?>(); // Assumes StreamProvider<User?> is set up at root, OR we use StreamBuilder locally.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    
    return ValueListenableBuilder<bool>(
      valueListenable: _authService.isGuestNotifier,
      builder: (context, isGuest, child) {
        return StreamBuilder<User?>(
          stream: _authService.authStateChanges,
          builder: (context, snapshot) {
            final user = snapshot.data;
            
            // Allow access if User is logged in OR is Guest
            if (user == null && !isGuest) {
               // Show Login Prompt only if NOT logged in AND NOT a guest
               return Scaffold(
                 appBar: AppBar(
                   title: Text(AppLocalizations.of(context)!.profile),
                   centerTitle: true,
                   elevation: 0,
                   backgroundColor: Colors.transparent,
                 ),
                 body: Padding(
                   padding: const EdgeInsets.all(24.0),
                   child: Column(
                     mainAxisAlignment: MainAxisAlignment.center,
                     children: [
                       Icon(Icons.account_circle, size: 80, color: textSecondary),
                       const SizedBox(height: 24),
                       Text(
                         AppLocalizations.of(context)!.signInPromptTitle,
                         style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                       ),
                       const SizedBox(height: 8),
                       Text(
                         AppLocalizations.of(context)!.signInPromptDesc,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: textSecondary),
                          textAlign: TextAlign.center,
                       ),
                       const SizedBox(height: 48),
                       
                       // Google Sign In
                       SizedBox(
                         width: double.infinity,
                         child: ElevatedButton.icon(
                           icon: const Icon(Icons.login), // Or Google Icon if available
                           label: Text(AppLocalizations.of(context)!.signInGoogle),
                           style: ElevatedButton.styleFrom(
                             backgroundColor: Colors.white,
                             foregroundColor: Colors.black,
                             elevation: 1,
                             padding: const EdgeInsets.symmetric(vertical: 16),
                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                           ),
                           onPressed: () async {
                              // No need to pop, just await. The stream will update and rebuild with user != null view.
                              await _authService.signInWithGoogle();
                           },
                         ),
                       ),
                       
                       const SizedBox(height: 16),
                       
                       // Apple Sign In (iOS only)
                       if (Platform.isIOS)
                         SizedBox(
                           width: double.infinity,
                           height: 52,
                           child: SignInWithAppleButton(
                             onPressed: () async {
                                await _authService.signInWithApple();
                             },
                             text: AppLocalizations.of(context)!.signInApple,
                             style: isDark
                                 ? SignInWithAppleButtonStyle.white
                                 : SignInWithAppleButtonStyle.black,
                             borderRadius: BorderRadius.circular(12),
                           ),
                         ),
                     ],
                   ),
                 ),
               );
            }

        return Scaffold(
          appBar: AppBar(
            title: Text(AppLocalizations.of(context)!.settings),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            actions: const [],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // --- 1. Glass Hero Card (avatar + identity + pass status) ---
                _buildProfileHero(context, user, textSecondary),
                const SizedBox(height: 24),

                // --- 3. Settings Section (Migrated from Home) ---
                Consumer<AppProvider>(
                  builder: (context, provider, child) {
                    return Column(
                      children: [
                        // Currency
                        _buildSettingTile(
                          context,
                          icon: Icons.currency_exchange,
                          title: AppLocalizations.of(context)!.targetCurrency,
                          trailing: DropdownButton<String>(
                             value: provider.targetCurrency,
                             underline: const SizedBox(),
                             items: ['TWD', 'USD', 'JPY', 'KRW', 'CNY', 'HKD', 'EUR', 'GBP']
                                .map((val) => DropdownMenuItem(value: val, child: Text(val)))
                                .toList(),
                             onChanged: (v) => v != null ? provider.setTargetCurrency(v) : null,
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Theme
                        _buildSettingTile(
                          context,
                          icon: provider.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
                          title: AppLocalizations.of(context)!.darkMode,
                          trailing: DropdownButton<ThemeMode>(
                             value: provider.themeMode,
                               underline: const SizedBox(),
                               items: [
                                  DropdownMenuItem(value: ThemeMode.system, child: Text(AppLocalizations.of(context)!.followSystem)),
                                  DropdownMenuItem(value: ThemeMode.light, child: Text(AppLocalizations.of(context)!.lightMode)),
                                  DropdownMenuItem(value: ThemeMode.dark, child: Text(AppLocalizations.of(context)!.darkMode)),
                               ],
                               onChanged: (v) => v != null ? provider.setThemeMode(v) : null,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Clear Cache
                         SizedBox(
                           width: double.infinity,
                           child: TextButton.icon(
                             onPressed: () {
                               // Confirm
                               showDialog(context: context, builder: (ctx) => AlertDialog(
                                 title: const Text('Clear Cache'),
                                 content: Text('Free up space? Current size: $_cacheSize'),
                                 actions: [
                                   TextButton(onPressed: ()=>Navigator.pop(ctx), child: Text(AppLocalizations.of(context)!.cancel)),
                                   TextButton(onPressed: () {
                                      _clearCache();
                                      Navigator.pop(ctx);
                                   }, child: Text(AppLocalizations.of(context)!.clear)),
                                 ],
                               ));
                             },
                             icon: const Icon(Icons.cleaning_services_outlined, color: Colors.blueGrey),
                             label: Text('Clear Cache ($_cacheSize)', style: const TextStyle(color: Colors.blueGrey)),
                             style: TextButton.styleFrom(
                               padding: const EdgeInsets.symmetric(vertical: 16),
                               backgroundColor: Colors.blueGrey.withOpacity(0.05),
                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                             ),
                           ),
                         ),
                        const SizedBox(height: 16),

                        // Clear History
                         SizedBox(
                           width: double.infinity,
                           child: TextButton.icon(
                             onPressed: () {
                               // Confirm Dialog
                               showDialog(context: context, builder: (ctx) => AlertDialog(
                                 title: Text(AppLocalizations.of(context)!.clearHistory),
                                 content: Text(AppLocalizations.of(context)!.confirmClearHistory),
                                 actions: [
                                   TextButton(onPressed: ()=>Navigator.pop(ctx), child: Text(AppLocalizations.of(context)!.cancel)),
                                   TextButton(onPressed: () {
                                      provider.clearHistory();
                                      Navigator.pop(ctx);
                                   }, child: Text(AppLocalizations.of(context)!.delete, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                                 ],
                               ));
                             },
                             icon: const Icon(Icons.delete_outline, color: AppColors.warning), // Changed to Orange to distinguish
                             label: Text(AppLocalizations.of(context)!.clearHistory, style: const TextStyle(color: AppColors.warning)),
                             style: TextButton.styleFrom(
                               padding: const EdgeInsets.symmetric(vertical: 16),
                               backgroundColor: AppColors.warning.withOpacity(0.05),
                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                             ),
                           ),
                         ),

                         const SizedBox(height: 16),

                         // Delete Account
                         SizedBox(
                           width: double.infinity,
                           child: TextButton.icon(
                             onPressed: _isDeletingAccount ? null : () => _confirmAndDeleteAccount(context),
                             icon: _isDeletingAccount
                                 ? const SizedBox(
                                     width: 18,
                                     height: 18,
                                     child: CircularProgressIndicator(strokeWidth: 2),
                                   )
                                 : Icon(Icons.warning_amber_rounded, color: Theme.of(context).colorScheme.error),
                             label: Text(AppLocalizations.of(context)!.deleteAccount, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                             style: TextButton.styleFrom(
                               padding: const EdgeInsets.symmetric(vertical: 16),
                               backgroundColor: Theme.of(context).colorScheme.error.withOpacity(0.05),
                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                             ),
                           ),
                         ),


                      ],
                    );
                  },
                ),
                
                const SizedBox(height: 48),
                // 🔓 版本號（連點 7 次解鎖開發者模式）
                Center(
                  child: GestureDetector(
                    onTap: _handleVersionTap,
                    child: Padding(
                      padding: const EdgeInsets.all(12), // 擴大點擊區域
                      child: Text(
                        _devModeEnabled
                            ? '🛠️ $_version  — Dev Mode'
                            : _version,
                        style: TextStyle(color: textSecondary, fontSize: 12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
      },
    );
  }

  /// 🔐 開發者模式密碼驗證彈窗
  void _showDevUnlockDialog() {
    final TextEditingController pwdController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.construction, color: Colors.orange, size: 20),
            SizedBox(width: 8),
            Text('開發者模式', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: TextField(
          controller: pwdController,
          obscureText: true,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '請輸入密碼',
            border: OutlineInputBorder(),
          ),
          // 按 Enter 也可以確認
          onSubmitted: (_) => _tryUnlock(ctx, pwdController.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () => _tryUnlock(ctx, pwdController.text),
            child: const Text('解鎖', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  /// 🔓 驗證密碼並跳轉到開發者頁面
  void _tryUnlock(BuildContext ctx, String input) {
    Navigator.pop(ctx); // 關閉密碼彈窗
    if (input == '83683276') {
      print('🛠️ [Dev] 開發者模式解鎖成功');
      // 🔓 將解鎖狀態寫入 SharedPreferences
      SharedPreferences.getInstance().then((prefs) {
        prefs.setBool(_devModeKey, true);
        if (mounted) setState(() => _devModeEnabled = true);
      });
      _enterDeveloperScreen();
    } else {
      print('⛔ [Dev] 開發者模式密碼錯誤');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⛔ 密碼錯誤'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showEditGuestProfileDialog(BuildContext context) {
    final TextEditingController _nameController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark; 

    showDialog(
      context: context, 
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.editGuestProfile),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: AppLocalizations.of(context)!.displayName, hintText: AppLocalizations.of(context)!.enterNameHint),
            ),
            const SizedBox(height: 16),
            Text(AppLocalizations.of(context)!.avatarChangeTip, style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppLocalizations.of(context)!.cancel)),
          ElevatedButton(
            onPressed: () async {
              if (_nameController.text.isNotEmpty) {
                 await StorageService().setGuestProfile(name: _nameController.text);
                 setState(() {}); // Refresh UI
                 Navigator.pop(ctx);
              }
            }, 
            child: Text(AppLocalizations.of(context)!.save)
          ),
        ],
      )
    );
  }

  Widget _buildSettingTile(BuildContext context, {required IconData icon, required String title, required Widget trailing}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).iconTheme.color?.withOpacity(0.7)),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))),
          trailing,
        ],
      ),
    );
  }

  // ─── Glass Hero ─────────────────────────────────────────────────────────────

  Widget _buildProfileHero(BuildContext context, User? user, Color textSecondary) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isGuest = _authService.isGuestNotifier.value;
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<AppProvider>();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        // Faux glass: layered translucent gradient over surface color.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandPrimary.withValues(alpha: isDark ? 0.18 : 0.12),
            AppColors.brandAccent.withValues(alpha: isDark ? 0.08 : 0.05),
            (isDark ? Colors.white : Colors.black).withValues(alpha: 0.02),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.6)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Top-right sign-out / exit button
          Positioned(
            top: -4,
            right: -4,
            child: IconButton(
              tooltip: isGuest ? l10n.exitGuestMode : l10n.signOut,
              icon: Icon(
                isGuest ? Icons.exit_to_app_rounded : Icons.logout_rounded,
                color: textSecondary,
                size: 20,
              ),
              onPressed: () {
                _authService.signOut();
                Navigator.pop(context);
              },
            ),
          ),

          // Main column: avatar → name → pass badge
          Column(
            children: [
              // Avatar with glow
              GestureDetector(
                onTap: _isUploading ? null : _updateAvatar,
                child: Stack(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.brandPrimary.withValues(alpha: 0.6), width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandPrimary.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        image: (isGuest && _guestAvatarPath != null)
                            ? DecorationImage(image: FileImage(File(_guestAvatarPath!)), fit: BoxFit.cover)
                            : (user?.photoURL != null
                                ? DecorationImage(image: NetworkImage(user!.photoURL!), fit: BoxFit.cover)
                                : null),
                        color: Theme.of(context).cardColor,
                      ),
                      child: ((isGuest && _guestAvatarPath != null) || user?.photoURL != null)
                          ? null
                          : Icon(Icons.person_rounded, size: 44, color: textSecondary),
                    ),
                    if (_isUploading)
                      const Positioned.fill(child: CircularProgressIndicator()),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.brandPrimary, AppColors.brandAccent],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
                        ),
                        child: const Icon(Icons.edit_rounded, size: 11, color: Colors.black),
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Name / email
              if (isGuest)
                FutureBuilder<Map<String, String?>>(
                  future: StorageService().getGuestProfile(),
                  builder: (context, snapshot) {
                    final name = snapshot.data?['name'] ?? l10n.guestNameDefault;
                    return Column(
                      children: [
                        Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              l10n.guestModeLabel,
                              style: TextStyle(fontSize: 12, color: textSecondary),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () => _showEditGuestProfileDialog(context),
                              child: Icon(Icons.edit_outlined, size: 13, color: textSecondary),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                )
              else
                Column(
                  children: [
                    Text(
                      user?.email ?? 'No Email',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          user?.providerData.any((p) => p.providerId == 'google.com') == true ? Icons.g_mobiledata :
                          user?.providerData.any((p) => p.providerId == 'apple.com') == true ? Icons.apple : Icons.email_outlined,
                          size: 16,
                          color: textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          user?.providerData.any((p) => p.providerId == 'google.com') == true ? 'Google' :
                          user?.providerData.any((p) => p.providerId == 'apple.com') == true ? 'Apple' : 'Email',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),

              const SizedBox(height: 16),

              // Pass status badge — Pro / Trial / Free
              _buildPassBadge(context, provider, l10n),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPassBadge(BuildContext context, AppProvider provider, AppLocalizations l10n) {
    if (provider.isPro) {
      final expiry = provider.proExpirationDate;
      final daysLeft = expiry == null ? 0 : expiry.difference(DateTime.now()).inDays;
      final subtitle = provider.subscriptionType == 'lifetime'
          ? l10n.lifetimeAccessDesc
          : (daysLeft >= 0 ? '$daysLeft days left' : l10n.trialEndedHint);
      return _passBadge(
        gradient: const [AppColors.brandPrimary, AppColors.brandAccent],
        icon: Icons.stars_rounded,
        title: l10n.paywallTitle,
        subtitle: subtitle,
        textColor: Colors.black,
      );
    }
    if (provider.isInTrial) {
      return _passBadge(
        gradient: [AppColors.brandPrimary.withValues(alpha: 0.85), AppColors.brandAccent.withValues(alpha: 0.7)],
        icon: Icons.card_giftcard_rounded,
        title: l10n.trialActiveBadge(provider.trialDaysRemaining.clamp(1, 999)),
        subtitle: l10n.featureUnlimitedSubtitle,
        textColor: Colors.black,
      );
    }
    // Free
    final remaining = (provider.dailyLimit - provider.dailyUsage).clamp(0, 999);
    return _passBadge(
      gradient: [Colors.white.withValues(alpha: 0.06), Colors.white.withValues(alpha: 0.02)],
      icon: Icons.bolt_rounded,
      title: '${l10n.free} · $remaining / ${provider.dailyLimit}',
      subtitle: l10n.trialEndedHint,
      textColor: Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
      borderColor: Colors.white.withValues(alpha: 0.12),
    );
  }

  Widget _passBadge({
    required List<Color> gradient,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color textColor,
    Color? borderColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient),
        borderRadius: BorderRadius.circular(14),
        border: borderColor == null ? null : Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
