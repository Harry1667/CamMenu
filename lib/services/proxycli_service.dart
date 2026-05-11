import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/menu_item.dart';
import 'config_service.dart';

class ProxyCLIResult {
  final bool ok;
  final String content;
  final int inputTokens;
  final int outputTokens;
  final int latencyMs;
  final String actualProvider;
  final String actualModel;
  final String? error;

  const ProxyCLIResult({
    required this.ok,
    required this.content,
    required this.inputTokens,
    required this.outputTokens,
    required this.latencyMs,
    required this.actualProvider,
    required this.actualModel,
    this.error,
  });

  factory ProxyCLIResult.fromJson(Map<String, dynamic> json) {
    return ProxyCLIResult(
      ok: json['ok'] as bool? ?? false,
      content: json['content'] as String? ?? '',
      inputTokens: json['input_tokens'] as int? ?? 0,
      outputTokens: json['output_tokens'] as int? ?? 0,
      latencyMs: json['latency_ms'] as int? ?? 0,
      actualProvider: json['actual_provider'] as String? ?? '',
      actualModel: json['actual_model'] as String? ?? '',
      error: json['error'] as String?,
    );
  }
}

// 圖片掃描：flash 走 Gemini CLI OAuth 免費路徑（~2.5s），失敗再交給 auto-route。
// 移除 gemini-2.5-pro：menu OCR 不需要 pro，多一輪只是浪費時間和成本。
const _scanModels = [
  (provider: 'gemini', model: 'gemini-2.5-flash', timeoutSec: 90),
  (provider: '',       model: '',                  timeoutSec: 90), // auto-route
];

class ProxyCLIService {
  static const String _proxyUrl = 'https://clip.twloop.com/api/chat';
  static const String _geminiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';
  static const String _project = 'harry-cammenu';

  String get _token => ConfigService().proxycliToken;

  // ─────────────────────────────────────────────
  // 對外 API
  // ─────────────────────────────────────────────

  Future<({List<MenuItem> items, ProxyCLIResult result})> processMenuImages(
    List<Uint8List> imageBytesList, {
    String targetLanguage = 'Traditional Chinese (繁體中文)',
  }) async {
    if (imageBytesList.isEmpty) throw Exception('沒有提供圖片');

    final prompt = _buildMenuPrompt(targetLanguage);
    final images = imageBytesList
        .map((b) => {'mime_type': 'image/jpeg', 'data': base64Encode(b)})
        .toList();

    for (final cfg in _scanModels) {
      try {
        final result = await _proxyChat(
          prompt: prompt,
          provider: cfg.provider,
          model: cfg.model,
          images: images,
          group: 'menu-scan',
          timeoutSec: cfg.timeoutSec,
        );
        final items = _parseMenuItems(result.content);
        debugPrint('[AI] ProxyCLI OK: ${result.actualProvider}/${result.actualModel} '
            '${result.latencyMs}ms ${result.inputTokens}+${result.outputTokens}tk');
        return (items: items, result: result);
      } on _AuthError {
        // Token 無效：proxycli 全路徑都會失敗，直接跳 Gemini API fallback
        debugPrint('[AI] ProxyCLI auth 失敗，直接切換 Gemini API 備用');
        break;
      } catch (e) {
        debugPrint('[AI] ProxyCLI ${cfg.model.isEmpty ? "auto-route" : cfg.model} 失敗: $e');
      }
    }

    // Gemini direct API fallback（proxy 全部掛掉才用）
    debugPrint('[AI] ProxyCLI 全部失敗，切換 Gemini API 備用...');
    return await _geminiApiFallback(imageBytesList, prompt: prompt);
  }

  /// 翻譯：單次 auto-route（server 依 prompt 長度自動選最便宜的 basic tier）
  /// 失敗不阻擋主流程，回傳 null。
  Future<({String? text, ProxyCLIResult? result})> translateText(
    String inputText,
    String targetLanguage,
  ) async {
    final prompt = _buildTranslatePrompt(inputText, targetLanguage);

    try {
      final result = await _proxyChat(
        prompt: prompt,
        group: 'translation',
        timeoutSec: 25,
      );
      return (text: result.content.trim(), result: result);
    } catch (e) {
      debugPrint('[AI] translateText 失敗（不影響主流程）: $e');
      return (text: null, result: null);
    }
  }

  // ─────────────────────────────────────────────
  // ProxyCLI HTTP
  // ─────────────────────────────────────────────

  Future<ProxyCLIResult> _proxyChat({
    required String prompt,
    String provider = '',
    String model = '',
    List<Map<String, dynamic>>? images,
    String group = 'menu-scan',
    int timeoutSec = 90,
  }) async {
    final token = _token;
    if (token.isEmpty) throw _AuthError('ProxyCLI token 未設定');

    final body = <String, dynamic>{
      'prompt': prompt,
      'project': _project,
      'group': group,
    };
    if (provider.isNotEmpty) body['provider'] = provider;
    if (model.isNotEmpty) body['model'] = model;
    if (images != null && images.isNotEmpty) body['images'] = images;

    final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(_proxyUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(Duration(seconds: timeoutSec));
    } on Exception {
      rethrow; // timeout / network → 讓外層 catch 處理，繼續試下一個 model
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw _AuthError('HTTP ${response.statusCode}');
    }
    if (response.statusCode != 200) {
      final preview = response.body.length > 300
          ? response.body.substring(0, 300)
          : response.body;
      throw Exception('HTTP ${response.statusCode}: $preview');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final result = ProxyCLIResult.fromJson(data);
    if (!result.ok) throw Exception(result.error ?? 'ok=false');

    return result;
  }

  // ─────────────────────────────────────────────
  // Gemini API 備用（純 REST，不需 SDK）
  // ─────────────────────────────────────────────

  Future<({List<MenuItem> items, ProxyCLIResult result})> _geminiApiFallback(
    List<Uint8List> imageBytesList, {
    required String prompt,
  }) async {
    final apiKey = ConfigService().getRandomApiKey();
    if (apiKey.isEmpty) {
      throw Exception('ProxyCLI 全部失敗，且 Gemini API key 未設定');
    }

    final parts = <Map<String, dynamic>>[
      {'text': prompt},
      ...imageBytesList.map((b) => {
        'inlineData': {'mimeType': 'image/jpeg', 'data': base64Encode(b)},
      }),
    ];

    final startMs = DateTime.now().millisecondsSinceEpoch;

    final response = await http.post(
      Uri.parse('$_geminiUrl?key=$apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {'parts': parts}
        ],
        'generationConfig': {
          'temperature': 0.1,
          'responseMimeType': 'application/json',
        },
      }),
    ).timeout(const Duration(seconds: 120));

    if (response.statusCode != 200) {
      throw Exception(
          'Gemini API 備用失敗 HTTP ${response.statusCode}: ${response.body.substring(0, 200)}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final text =
        (data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '') as String;
    final usage = data['usageMetadata'] as Map<String, dynamic>? ?? {};

    final items = _parseMenuItems(text);

    final fakeResult = ProxyCLIResult(
      ok: true,
      content: text,
      inputTokens: usage['promptTokenCount'] as int? ?? 0,
      outputTokens: usage['candidatesTokenCount'] as int? ?? 0,
      latencyMs: DateTime.now().millisecondsSinceEpoch - startMs,
      actualProvider: 'gemini-api-fallback',
      actualModel: 'gemini-2.5-flash',
    );

    debugPrint('[AI] Gemini API 備用成功，items=${items.length}');
    return (items: items, result: fakeResult);
  }

  // ─────────────────────────────────────────────
  // 工具函式
  // ─────────────────────────────────────────────

  static List<MenuItem> _parseMenuItems(String text) {
    final json = _extractJson(text);
    final List<dynamic> list = jsonDecode(json);
    if (list.isEmpty) throw Exception('AI 未辨識到菜單項目');

    return list.asMap().entries.map((e) {
      final item = e.value as Map<String, dynamic>;
      return MenuItem(
        id: 'item-${DateTime.now().microsecondsSinceEpoch}-${e.key}',
        category: item['category']?.toString() ?? '其他',
        originalName: item['originalName']?.toString() ?? '',
        translatedName: item['translatedName']?.toString() ?? '',
        price: (item['price'] is num) ? (item['price'] as num).toDouble() : 0.0,
        currency: item['currency']?.toString() ?? '\$',
        quantity: 0,
      );
    }).toList();
  }

  static String _extractJson(String text) {
    text = text.trim();
    final block = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
    if (block != null) return block.group(1)!.trim();
    final s = text.indexOf('['), e = text.lastIndexOf(']');
    if (s != -1 && e > s) return text.substring(s, e + 1);
    return text;
  }

  // 精簡版 prompt — 保留所有精準度規則，移除冗贅的 Role/Task 標題文字
  // 省下約 50–70 input tokens/次
  static String _buildMenuPrompt(String targetLanguage) => '''
Menu OCR + translator. Extract ALL items from image(s) into JSON array.
translatedName target: $targetLanguage

PRICING: Scan headers first ("ALL 130円","均一価","各120円"); items inherit if no own price; null if unknown; NEVER 0 unless menu says "Free".
ORDER: Row by row TOP→BOTTOM; within each row RIGHT→LEFT (Japanese menus).

Return ONLY valid JSON array, no markdown, no extra text:
[{"originalName":"","translatedName":"","price":130,"currency":"JPY","category":""}]''';

  static String _buildTranslatePrompt(String text, String targetLanguage) =>
      'Translate to $targetLanguage. Reply with translation only:\n$text';
}

// auth 錯誤不重試其他 proxycli model，但仍可走 Gemini API fallback
class _AuthError implements Exception {
  final String message;
  const _AuthError(this.message);
  @override
  String toString() => '_AuthError: $message';
}
