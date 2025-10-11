import 'package:flutter/material.dart';
import 'package:mic_buffer_new/audio_capture_service.dart';
import 'package:mic_buffer_new/permission_service.dart';
import 'package:mic_buffer_new/trigger_listener.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    if (kReleaseMode) exit(1); // 릴리즈에서 앱 종료
  };

  debugPrint("💡 runApp 실행 전 준비 완료");
  runApp(const MaterialApp(home: AudioBufferExample()));
}

class AudioBufferExample extends StatefulWidget {
  const AudioBufferExample({super.key});

  @override
  State<AudioBufferExample> createState() => _AudioBufferExampleState();
}

class _AudioBufferExampleState extends State<AudioBufferExample> {
  final _audioService = AudioCaptureService();
  final _triggerListener = TriggerListener();

  final String _fastApiUrl = "ws://192.168.0.10:8000/stream";

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    await _audioService.initPlayer();
    await PermissionService.requestMicAndStorage(context);

    // 🎙️ 1️⃣ 마이크 스트리밍 시작 (FastAPI로 전송)
    await _audioService.startCapture(
      _audioService.onError,
      wsUrl: _fastApiUrl,
    );

    // 🧠 2️⃣ FastAPI 서버 이벤트 리스너 연결
    await _triggerListener.connectToServer(context, _fastApiUrl);
  }

  @override
  void dispose() {
    _audioService.dispose();
    _triggerListener.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("🎤 FastAPI Trigger Demo")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () async {
                await _audioService.startCapture(
                  _audioService.onError,
                  wsUrl: _fastApiUrl,
                );
                debugPrint("🎙️ 마이크 스트리밍 시작");
              },
              child: const Text("🎙️ Start Mic Stream"),
            ),
            ElevatedButton(
              onPressed: _audioService.stopCapture,
              child: const Text("🛑 Stop Stream"),
            ),
            ElevatedButton(
              onPressed: _audioService.playCaptured,
              child: const Text("▶️ Play Last Buffer"),
            ),
          ],
        ),
      ),
    );
  }
}
