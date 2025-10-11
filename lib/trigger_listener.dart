import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:mic_buffer_new/audio_capture_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class TriggerListener {
  static final TriggerListener _instance = TriggerListener._internal();
  factory TriggerListener() => _instance;

  TriggerListener._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isShutDown = false;
  final String trigger = "잠시만";

  Future<void> init(BuildContext context) async {
    // 오디오 캡처 서비스 준비
    await AudioCaptureService.instance.initPlayer();
    await AudioCaptureService.instance.startCapture((error) {
      log("🎧 AudioCapture 오류: $error");
    });

    // STT 초기화
    bool available = await _speech.initialize(
      onStatus: (status) {
        log("📡 STT 상태: $status");

        if (!_isShutDown &&
            (status == 'done' || status == 'notListening') &&
            _isListening) {
          Future.delayed(const Duration(milliseconds: 500),
              () => _startListening(context));
        }
      },
      onError: (error) {
        log("❌ STT 오류: ${error.errorMsg}");
        if (!_isShutDown && _isListening) {
          Future.delayed(
              const Duration(seconds: 1), () => _startListening(context));
        }
      },
    );

    if (!available) {
      log("❌ STT 초기화 실패");
      return;
    }

    log("✅ STT 초기화 완료");
    _startListening(context);
  }

  Future<void> _startListening(BuildContext context) async {
    if (_speech.isListening || _isShutDown) return;

    _speech.listen(
        onResult: (result) async {
          final transcript = result.recognizedWords.trim();
          log("🗣️ 인식된 문장: $transcript");

          if (transcript.contains(trigger)) {
            log("🚨 트리거 단어 감지됨!");
            stop();

            // 녹음 시작 로깅
            log("🎙️ 녹음 시작 (trigger hit)");

            final audioService = AudioCaptureService.instance;
            await audioService.stopCapture();

            // 버퍼 저장
            final filePath = await audioService.saveBufferAsWav(
                filename: "triggered_recording");
            log("📁 저장된 WAV 파일 경로: $filePath");
            await audioService.playCaptured();
          }
        },
        listenFor: const Duration(minutes: 10),
        pauseFor: const Duration(seconds: 10),
        localeId: 'ko_KR',
        listenOptions: stt.SpeechListenOptions(partialResults: true));

    _isListening = true;
  }

  void stop() {
    _speech.stop();
    _isListening = false;
    log("🛑 STT 중단됨");
  }

  void shutdown() {
    _isShutDown = true;
    stop();
    log("🔒 STT 완전 종료됨");
  }
}
