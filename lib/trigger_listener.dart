import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:mic_buffer_new/audio_capture_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class TriggerListener {
  static final TriggerListener _instance = TriggerListener._internal();
  factory TriggerListener() => _instance;

  WebSocketChannel? _channel;
  bool _connected = false;

  TriggerListener._internal();

  /// 서버 연결
  Future<void> connectToServer(BuildContext context, String wsUrl) async {
    if (_connected) return;

    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      log("🌐 서버 연결 성공: $wsUrl");
      _connected = true;

      _channel!.stream.listen((message) async {
        log("📩 서버 메시지: $message");

        if (message == "TRIGGER_DETECTED") {
          log("🚨 트리거 감지됨 (서버 Whisper)");

          // 🔹 Flutter에서 버퍼 저장
          final audioService = AudioCaptureService.instance;
          final filePath = await audioService.saveBufferAsWav(
              filename: "triggered_recording_from_server");
          log("💾 버퍼 저장 완료: $filePath");

          // 🔹 (선택) 녹음 재생
          await audioService.playCaptured();

          // 🔹 (선택) 알림창 표시
          if (context.mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text("🚨 트리거 감지"),
                content: Text("FastAPI 서버에서 트리거 감지!\n\n저장된 파일: $filePath"),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("확인"),
                  ),
                ],
              ),
            );
          }
        }
      }, onError: (e) {
        log("⚠️ WebSocket 오류: $e");
      }, onDone: () {
        log("🔌 서버 연결 종료됨");
        _connected = false;
      });
    } catch (e) {
      log("❌ 서버 연결 실패: $e");
    }
  }

  Future<void> disconnect() async {
    try {
      await _channel?.sink.close();
      _connected = false;
      log("🔌 서버 연결 수동 종료됨");
    } catch (e) {
      log("⚠️ 종료 중 오류: $e");
    }
  }
}
