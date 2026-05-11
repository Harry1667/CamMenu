
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../providers/app_provider.dart';
import '../services/ad_service.dart';
import '../services/config_service.dart';

import 'package:flutter/services.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    // 🎯 廣告在進入 Processing 頁面時觸發，與 AI 分析同步並行
    // 用戶感受是「等 AI 分析」，廣告自然地填補等待空白時間
    _triggerAdIfNeeded();
  }

  /// 若為免費用戶，在 AI 分析等待期間觸發廣告
  /// 使用 addPostFrameCallback 確保頁面渲染完成後再觸發
  Future<void> _triggerAdIfNeeded() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      
      // 1. 先確認後台的廣告總開關 (ads_enabled) 是否為 true
      final adsEnabled = ConfigService().adsEnabled;
      if (!adsEnabled) {
        print('🚫 [Ad] 後台廣告總開關已關閉 (ads_enabled: false) → 不觸發廣告');
        return;
      }

      // 2. 如果總開關有開，再判斷是不是免費用戶
      final isPro = context.read<AppProvider>().isPro;
      if (!isPro) {
        print('📺 [Ad] 免費用戶 Processing 頁面 → 觸發廣告（與 AI 並行）');
        // fire-and-forget：不 await，讓廣告與 AI 分析同步進行
        AdService().showInterstitial();
      } else {
        print('✅ [Ad] Pro 用戶 → 跳過廣告');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Pulse
          Center(
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark 
                  ? AppColors.sun900.withValues(alpha: 0.2)
                  : AppColors.sun50.withValues(alpha: 0.8),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
             .scale(duration: 4.seconds, begin: const Offset(0.8, 0.8), end: const Offset(1.2, 1.2))
             .fadeIn(),
          ),
          
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: CircularProgressIndicator(
                  strokeWidth: 8,
                  backgroundColor: isDark ? AppColors.sun900.withValues(alpha: 0.2) : AppColors.sun100,
                  color: AppColors.citrus500,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                AppLocalizations.of(context)!.analyzingMenu,
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -1,
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeIn(duration: 1.seconds).moveY(begin: 5, end: 0),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)!.analyzingDescription,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).disabledColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
