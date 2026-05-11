import 'dart:convert';
import 'dart:typed_data';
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

// ProxyCLI 輪換清單：依序嘗試，任一成功即停止
const _proxyModels = [
  (provider: 'gemini', model: 'gemini-2.5-flash'),
  (provider: 'gemini', model: 'gemini-2.5-pro'),
  (provider: '',       model: ''), // 空值 = proxycli auto-route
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

    // ── 1. ProxyCLI 三模型輪換 ──
    for (final cfg in _proxyModels) {
      try {
        final result = await _proxyChat(
          prompt: prompt,
          provider: cfg.provider,
          model: cfg.model,
          images: images,
          group: 'menu-scan',
        );
        final items = _parseMenuItems(result.content);
        debugPrint('[AI] ProxyCLI 成功 provider=${result.actualProvider} model=${result.actualModel}');
        return (items: items, result: result);
      } catch (e) {
        debugPrint('[AI] ProxyCLI ${cfg.model.isEmpty ? "auto-route" : cfg.model} 失敗: $e');
      }
    }

    // ── 2. Gemini API 備用 ──
    debugPrint('[AI] 全部 ProxyCLI 嘗試失敗，切換 Gemini API 備用路徑...');
    return await _geminiApiFallback(imageBytesList, prompt: prompt);
  }

  Future<({String? text, ProxyCLIResult? result})> translateText(
    String inputText,
    String targetLanguage,
  ) async {
    final prompt = _buildTranslatePrompt(inputText, targetLanguage);

    for (final cfg in _proxyModels) {
      try {
        final result = await _proxyChat(
          prompt: prompt,
          provider: cfg.provider,
          model: cfg.model,
          group: 'translation',
        );
        return (text: result.content.trim(), result: result);
      } catch (e) {
        debugPrint('[AI] translateText ${cfg.model.isEmpty ? "auto-route" : cfg.model} 失敗: $e');
      }
    }

    // 翻譯失敗不擋主流程，回傳 null
    return (text: null, result: null);
  }

  // ─────────────────────────────────────────────
  // ProxyCLI HTTP
  // ─────────────────────────────────────────────

  Future<ProxyCLIResult> _proxyChat({
    required String prompt,
    String provider = 'gemini',
    String model = 'gemini-2.5-flash',
    List<Map<String, dynamic>>? images,
    String group = 'menu-scan',
  }) async {
    final token = _token;
    if (token.isEmpty) throw Exception('ProxyCLI token 未設定');

    final body = <String, dynamic>{
      'prompt': prompt,
      'project': _project,
      'group': group,
    };
    // 空字串表示 auto-route，不傳 provider/model
    if (provider.isNotEmpty) body['provider'] = provider;
    if (model.isNotEmpty) body['model'] = model;
    if (images != null && images.isNotEmpty) body['images'] = images;

    final response = await http.post(
      Uri.parse(_proxyUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 120));

    if (response.statusCode != 200) {
      final preview = response.body.length > 300
          ? response.body.substring(0, 300)
          : response.body;
      throw Exception('HTTP ${response.statusCode}: $preview');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final result = ProxyCLIResult.fromJson(data);
    if (!result.ok) throw Exception(result.error ?? 'ok=false');

    debugPrint('[ProxyCLI] ${result.actualProvider}/${result.actualModel} '
        '${result.latencyMs}ms ${result.inputTokens}+${result.outputTokens}tk');
    return result;
  }

  // ─────────────────────────────────────────────
  // Gemini API 備用（純 REST，不需 SDK package）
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
          'temperature': 0.2,
          'responseMimeType': 'application/json',
        },
      }),
    ).timeout(const Duration(seconds: 120));

    if (response.statusCode != 200) {
      throw Exception('Gemini API 備用失敗 HTTP ${response.statusCode}: ${response.body.substring(0, 200)}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final text = (data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '') as String;
    final usage = data['usageMetadata'] as Map<String, dynamic>? ?? {};

    final items = _parseMenuItems(text);

    // 組一個假的 ProxyCLIResult 讓 logging 統一處理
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

  static String _buildMenuPrompt(String targetLanguage) => '''
Role: You are an expert menu OCR engine and translator.
Task: Extract ALL menu items from the image(s) into a JSON array.
Target Language for translatedName: $targetLanguage

【CRITICAL PRICING RULES】
1. Scan for global/section prices first: "ALL 130円", "均一價", "各120円", red circles.
2. Price Inheritance: Items without their own price INHERIT from the section header.
3. NEVER use 0 unless menu explicitly shows "Free" or "0円". Use null if unknown.

【Reading Order】
Row by Row TOP→BOTTOM. Within each row: RIGHT→LEFT (important for Japanese menus).

【Output】
Return ONLY a valid JSON array. No markdown, no code blocks, no extra text.
[{"originalName":"...","translatedName":"...","price":130,"currency":"JPY","category":"..."}]''';

  static String _buildTranslatePrompt(String text, String targetLanguage) =>
      'Translate to $targetLanguage. Reply with translation only:\n$text';
}
