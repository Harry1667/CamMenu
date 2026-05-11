import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    
    // Configure TTS
    await _flutterTts.setLanguage("en-US"); // Default
    await _flutterTts.setSpeechRate(0.5);   // Normal speed
    await _flutterTts.setVolume(1.0);       // Max volume
    await _flutterTts.setPitch(1.0);        // Normal pitch

    // iOS specific config to ensure audio plays even if silent switch is on?
    // Usually handled by OS, but good to be aware.
    await _flutterTts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          IosTextToSpeechAudioCategoryOptions.mixWithOthers
        ],
        IosTextToSpeechAudioMode.defaultMode
    );

    _isInitialized = true;
    print("[TtsService] Initialized");
  }

  Future<void> speak(String text, String languageCode) async {
    if (!_isInitialized) await init();

    print("[TtsService] Speaking in $languageCode: $text");
    
    // Check if language is available (optional but good practice)
    final isAvailable = await _flutterTts.isLanguageAvailable(languageCode);
    if (isAvailable == true) {
      await _flutterTts.setLanguage(languageCode);
      await _flutterTts.speak(text);
    } else {
      print("[TtsService] Language $languageCode not available, falling back to en-US");
      await _flutterTts.setLanguage("en-US"); // Fallback
      await _flutterTts.speak(text);
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }
}
