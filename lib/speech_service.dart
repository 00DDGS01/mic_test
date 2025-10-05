import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'audio_capture_service.dart';

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioCaptureService _audioService;

  SpeechService(this._audioService);

  bool _isListening = false;

  Future<void> initialize() async {
    final available = await _speech.initialize(
      onStatus: (status) => print("🗣️ STT 상태: $status"),
      onError: (error) => print("⚠️ STT 오류: $error"),
    );

    if (!available) {
      print("🚫 STT 초기화 실패");
    }
  }

  Future<void> startListening() async {
    if (!_isListening && await _speech.initialize()) {
      _speech.listen(
        onResult: _onSpeechResult,
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
        localeId: "ko_KR",
      );
      _isListening = true;
      print("🎙️ STT 시작됨");
    }
  }

  void _onSpeechResult(result) {
    final transcript = result.recognizedWords;
    print("💬 인식된 텍스트: $transcript");

    if (transcript.contains("잠깐만")) {
      print("🚨 트리거 '잠깐만' 감지됨!");
      _speech.stop(); // 중복 방지
      _isListening = false;
      _audioService.playCaptured(); // 직전 음성 저장
    }
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _isListening = false;
  }
}
