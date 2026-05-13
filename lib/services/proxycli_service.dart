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
      inputTokens: (json['input_tokens'] as num?)?.toInt() ?? 0,
      outputTokens: (json['output_tokens'] as num?)?.toInt() ?? 0,
      latencyMs: (json['latency_ms'] as num?)?.toInt() ?? 0,
      actualProvider: json['actual_provider'] as String? ?? '',
      actualModel: json['actual_model'] as String? ?? '',
      error: json['error'] as String?,
    );
  }
}

// 圖片掃描 provider 輪換：Gemini → OpenAI → Claude
// Gemini 掛掉自動切 OpenAI，再掛再切 Claude，全部掛才拋錯。
//
// 注意：gemini-2.5-flash 預設啟用 thinking mode，會吃掉 ~7000 output token
// budget 做內部推理，導致可見 JSON 被截斷在 ~161 tokens。改用 flash-lite
// 沒有 thinking，全部 budget 都用來寫可見輸出。
const _scanModels = [
  (provider: 'gemini', model: 'gemini-2.5-flash-lite',     timeoutSec: 90),
  (provider: 'openai', model: 'gpt-4o-mini',               timeoutSec: 90),
  (provider: 'claude', model: 'claude-haiku-4-5-20251001', timeoutSec: 90),
];

class ProxyCLIService {
  static const String _proxyUrl = 'https://clip.twloop.com/api/chat';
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
        debugPrint('[AI] OK: ${result.actualProvider}/${result.actualModel} '
            '${result.latencyMs}ms in=${result.inputTokens} out=${result.outputTokens}tk');
        return (items: items, result: result);
      } on _AuthError catch (e) {
        // Token 無效：全部 proxy 路徑都會失敗，直接放棄
        debugPrint('[AI] Auth 失敗，停止輪換: $e');
        throw Exception('ProxyCLI token 無效，請檢查設定');
      } catch (e) {
        debugPrint('[AI] ${cfg.provider}/${cfg.model} 失敗，切換下一個: $e');
      }
    }

    throw Exception('所有 AI provider (Gemini/OpenAI/Claude) 均無法使用，請稍後再試');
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
        maxTokens: 512,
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
    int maxTokens = 4096,
  }) async {
    final token = _token;
    if (token.isEmpty) throw _AuthError('ProxyCLI token 未設定');

    final body = <String, dynamic>{
      'prompt': prompt,
      'project': _project,
      'group': group,
      // Override ProxyCLI server default (which was cutting menu scans off
      // around 164 output tokens, leaving the JSON truncated). A full menu of
      // 20–30 items needs ~2–3k output tokens, so we ask for 4096 to be safe.
      'max_tokens': maxTokens,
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
  // 工具函式
  // ─────────────────────────────────────────────

  static List<MenuItem> _parseMenuItems(String text) {
    final jsonStr = _extractJson(text);

    // 1. 正常解析
    try {
      final list = jsonDecode(jsonStr) as List<dynamic>;
      if (list.isEmpty) throw Exception('NOT_A_MENU');
      return _mapItems(list);
    } on FormatException {
      // 2. JSON 截斷救援：找最後一個完整的 {} 物件
      debugPrint('[AI] JSON 截斷，嘗試救援部分項目...');
      final recovered = _recoverTruncated(jsonStr);
      if (recovered.isEmpty) throw Exception('IMAGE_UNCLEAR');
      debugPrint('[AI] 救援成功，取得 ${recovered.length} 個項目');
      return recovered;
    }
  }

  static List<MenuItem> _mapItems(List<dynamic> list) {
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
        tags: (item['tags'] as List<dynamic>?)?.map((t) => t.toString()).toList() ?? [],
      );
    }).toList();
  }

  /// 從截斷的 JSON 字串中取出所有完整的 {...} 物件
  static List<MenuItem> _recoverTruncated(String text) {
    final start = text.indexOf('[');
    if (start == -1) return [];
    final fragment = text.substring(start);

    // 掃描找最後一個完整物件的結尾位置
    int depth = 0;
    bool inString = false;
    bool escape = false;
    int arrayDepth = 0;
    int lastCompleteObjEnd = -1;

    for (int i = 0; i < fragment.length; i++) {
      final c = fragment[i];
      if (escape) { escape = false; continue; }
      if (c == '\\') { escape = true; continue; }
      if (c == '"') { inString = !inString; continue; }
      if (inString) continue;

      if (c == '[') arrayDepth++;
      else if (c == ']') arrayDepth--;
      else if (c == '{') depth++;
      else if (c == '}') {
        depth--;
        // depth==0 且 arrayDepth==1 表示一個頂層物件結束
        if (depth == 0 && arrayDepth == 1) lastCompleteObjEnd = i;
      }
    }

    if (lastCompleteObjEnd == -1) return [];

    // 補上 ] 讓 JSON 合法
    final repaired = fragment.substring(0, lastCompleteObjEnd + 1) + ']';
    try {
      final list = jsonDecode(repaired) as List<dynamic>;
      return _mapItems(list);
    } catch (_) {
      return [];
    }
  }

  static String _extractJson(String text) {
    text = text.trim();
    // 優先匹配 ```json ... ``` 程式碼區塊
    final block = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
    if (block != null) return block.group(1)!.trim();
    // 找第一個 [ 到最後一個 ]（正確的整個 array）
    final s = text.indexOf('[');
    if (s == -1) return text;
    // 從 [ 往後找配對的 ]，不用 lastIndexOf 避免誤抓內層 ]
    int depth = 0;
    bool inString = false;
    bool escape = false;
    for (int i = s; i < text.length; i++) {
      final c = text[i];
      if (escape) { escape = false; continue; }
      if (c == '\\') { escape = true; continue; }
      if (c == '"') { inString = !inString; continue; }
      if (inString) continue;
      if (c == '[') depth++;
      else if (c == ']') {
        depth--;
        if (depth == 0) return text.substring(s, i + 1);
      }
    }
    // 找不到配對的 ] → 返回從 [ 開始的截斷內容（讓 recover 處理）
    return text.substring(s);
  }

  static String _buildMenuPrompt(String targetLanguage) => '''
Menu OCR + translator. Extract ALL items from image(s) into JSON array.
translatedName target: $targetLanguage

PRICING: Scan headers first ("ALL 130円","均一価","各120円"); items inherit if no own price; null if unknown; NEVER 0 unless menu says "Free".
ORDER: Row by row TOP→BOTTOM; within each row RIGHT→LEFT (Japanese menus).
TAGS: Add applicable tags from: "vegetarian","vegan","seafood","meat","spicy","dairy","gluten","nuts","egg". Empty array if unsure.

Return ONLY valid JSON array, no markdown, no extra text:
[{"originalName":"","translatedName":"","price":130,"currency":"JPY","category":"","tags":[]}]''';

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
