import 'package:flutter/material.dart';
import 'package:mic_buffer_new/audio_capture_service.dart';
import 'package:mic_buffer_new/permission_service.dart';
import 'package:mic_buffer_new/wav_util.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ❗ Flutter 3.13+ 이상에서 GPU 렌더링 충돌 방지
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

  @override
  void initState() {
    super.initState();
    debugPrint("🛠️ initState 시작");

    _audioService.initPlayer().then((_) {
      debugPrint("✅ Player 초기화 완료");
    }).catchError((e) {
      debugPrint("❌ Player 초기화 실패: $e");
    });

    PermissionService.requestMicAndStorage(context);
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("🎤 Sliding Buffer Demo")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () =>
                  _audioService.startCapture(_audioService.onError),
              child: const Text("🎙️ Start Mic"),
            ),
            ElevatedButton(
              onPressed: _audioService.playCaptured,
              child: const Text("💾 Save & Play"),
            ),
            ElevatedButton(
              onPressed: _audioService.stopCapture,
              child: const Text("🛑 Stop"),
            ),
          ],
        ),
      ),
    );
  }
}
