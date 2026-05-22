import 'dart:typed_data';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_item.dart';
import 'proxycli_service.dart';

/// GeminiService 現已委託 ProxyCLIService 處理 AI 邏輯。
/// 保留此類別名稱以維持 AppProvider 的介面相容性。
class GeminiService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final ProxyCLIService _proxy = ProxyCLIService();

  // 保留 init() 介面，但 ProxyCLI 不需要初始化
  Future<void> init({bool useTextModel = false}) async {}

  /// 分析菜單圖片（委託給 ProxyCLI）
  Future<List<MenuItem>> processMenuImages(
    List<Uint8List> imageBytesList, {
    String targetLanguage = 'Traditional Chinese (繁體中文)',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid ?? 'anonymous';
    final startTime = DateTime.now();

    final response = await _proxy.processMenuImages(
      imageBytesList,
      targetLanguage: targetLanguage,
    );

    final duration = DateTime.now().difference(startTime).inMilliseconds;

    await _logUsage(
      userId: userId,
      actualProvider: response.result.actualProvider,
      actualModel: response.result.actualModel,
      type: 'image_analysis',
      duration: duration,
      inputTokens: response.result.inputTokens,
      outputTokens: response.result.outputTokens,
    );

    return response.items;
  }

  /// 翻譯文字（委託給 ProxyCLI）
  Future<String?> translateText(String inputText, String targetLanguage) async {
    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid ?? 'anonymous';
    final startTime = DateTime.now();

    final response = await _proxy.translateText(inputText, targetLanguage);

    if (response.result != null) {
      final duration = DateTime.now().difference(startTime).inMilliseconds;
      await _logUsage(
        userId: userId,
        actualProvider: response.result!.actualProvider,
        actualModel: response.result!.actualModel,
        type: 'text_translation',
        duration: duration,
        inputTokens: response.result!.inputTokens,
        outputTokens: response.result!.outputTokens,
      );
    }

    return response.text;
  }

  /// 回傳目前使用的 AI 模型識別字串（供 cloud backup 記錄用）
  Future<String> getConfiguredModel() async => 'proxycli/gemini-2.5-flash';

  // ──────────────────────────────────────────────
  // Firebase 用量與成本記錄
  // ──────────────────────────────────────────────

  Future<void> _logUsage({
    required String userId,
    required String actualProvider,
    required String actualModel,
    required String type,
    required int duration,
    required int inputTokens,
    required int outputTokens,
  }) async {
    if (inputTokens == 0 && outputTokens == 0) {
      print('⚠️ [Cost] proxy returned 0 tokens — usage record may be inaccurate');
    }

    final costUsd = _estimateCostUsd(actualModel, inputTokens, outputTokens);

    print('💰 [Cost] provider=$actualProvider model=$actualModel '
        'input=$inputTokens output=$outputTokens cost=\$${costUsd.toStringAsFixed(6)}');

    // Firebase Analytics
    await _analytics.logEvent(
      name: 'ai_usage_record',
      parameters: {
        'user_id': userId,
        'model_used': actualModel,
        'provider': actualProvider,
        'task_type': type,
        'duration_ms': duration,
        'input_tokens': inputTokens,
        'output_tokens': outputTokens,
        'cost_usd': double.parse(costUsd.toStringAsFixed(6)),
      },
    );

    // Firestore 月度累加（訪客不記錄）
    if (userId == 'anonymous') return;
    try {
      final monthKey = DateTime.now().toIso8601String().substring(0, 7);
      final ref = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('usage')
          .doc(monthKey);

      await ref.set({
        'scan_count': FieldValue.increment(1),
        'input_tokens': FieldValue.increment(inputTokens),
        'output_tokens': FieldValue.increment(outputTokens),
        'cost_usd': FieldValue.increment(costUsd),
        'last_scan': FieldValue.serverTimestamp(),
        'model': actualModel,
        'provider': actualProvider,
        'month': monthKey,
        'user_id': userId,
      }, SetOptions(merge: true));

      print('✅ [Firestore] 成本已寫入: users/$userId/usage/$monthKey');

      // 全局彙總：讓開發者可以在單一文件看所有用戶的月度總用量
      final summaryRef = FirebaseFirestore.instance
          .collection('_usage_summary')
          .doc(monthKey);
      summaryRef.set({
        'total_scan_count': FieldValue.increment(1),
        'total_input_tokens': FieldValue.increment(inputTokens),
        'total_output_tokens': FieldValue.increment(outputTokens),
        'total_cost_usd': FieldValue.increment(costUsd),
        'last_updated': FieldValue.serverTimestamp(),
        'month': monthKey,
      }, SetOptions(merge: true)).catchError(
        (e) => print('⚠️ [Firestore] 全局彙總寫入失敗: $e'),
      );
    } catch (e) {
      print('⚠️ [Firestore] 成本寫入失敗（不影響主要功能）: $e');
    }
  }

  // 依 model 名稱估算成本（USD/token）
  static double _estimateCostUsd(String model, int inputTokens, int outputTokens) {
    double inputRate, outputRate;
    final m = model.toLowerCase();

    if (m.contains('gemini-2.5-flash')) {
      inputRate = 0.075 / 1e6;
      outputRate = 0.30 / 1e6;
    } else if (m.contains('gemini-2.5-pro')) {
      inputRate = 1.25 / 1e6;
      outputRate = 10.0 / 1e6;
    } else if (m.contains('gemini-2.0-flash') || m.contains('gemini-1.5-flash')) {
      inputRate = 0.075 / 1e6;
      outputRate = 0.30 / 1e6;
    } else if (m.contains('claude-haiku')) {
      inputRate = 0.80 / 1e6;
      outputRate = 4.0 / 1e6;
    } else if (m.contains('claude-sonnet')) {
      inputRate = 3.0 / 1e6;
      outputRate = 15.0 / 1e6;
    } else if (m.contains('deepseek')) {
      inputRate = 0.14 / 1e6;
      outputRate = 0.28 / 1e6;
    } else if (m.contains('gpt-4o-mini')) {
      inputRate = 0.15 / 1e6;
      outputRate = 0.60 / 1e6;
    } else {
      // fallback 保守估算
      inputRate = 0.10 / 1e6;
      outputRate = 0.40 / 1e6;
    }

    return inputTokens * inputRate + outputTokens * outputRate;
  }
}
