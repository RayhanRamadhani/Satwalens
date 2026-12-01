import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);
  final ValueNotifier<({int start, int end})?> speechRange =
      ValueNotifier<({int start, int end})?>(null);
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.05);

      _tts.setStartHandler(() {
        isSpeaking.value = true;
      });
      _tts.setProgressHandler((text, start, end, word) {
        speechRange.value = (start: start, end: end);
      });
      _tts.setCompletionHandler(() {
        isSpeaking.value = false;
        speechRange.value = null;
      });
      _tts.setCancelHandler(() {
        isSpeaking.value = false;
        speechRange.value = null;
      });
      _tts.setErrorHandler((msg) {
        isSpeaking.value = false;
        speechRange.value = null;
        debugPrint('[SatwaLens] TTS error: $msg');
      });
    } catch (e) {
      debugPrint('[SatwaLens] TTS init failed: $e');
    }
  }

  Future<void> speak(String text) async {
    await init();
    // Bersihkan tanda kutip agar pembacaan lebih natural.
    final clean = text.replaceAll('“', '').replaceAll('”', '').trim();
    if (clean.isEmpty) return;
    await _tts.stop();
    speechRange.value = null;
    isSpeaking.value = true;
    await _tts.speak(clean);
  }

  Future<void> stop() async {
    isSpeaking.value = false;
    speechRange.value = null;
    await _tts.stop();
  }
}
