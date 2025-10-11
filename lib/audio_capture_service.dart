import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter_audio_capture/flutter_audio_capture.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:path_provider/path_provider.dart';
import 'wav_util.dart';
import 'package:flutter/foundation.dart';

class AudioCaptureService {
  static final AudioCaptureService instance = AudioCaptureService._internal();

  factory AudioCaptureService() => instance;

  AudioCaptureService._internal();

  final FlutterAudioCapture _audioCapture = FlutterAudioCapture();
  final FlutterSoundPlayer _player = FlutterSoundPlayer();
  final List<Float64List> _buffer = [];

  // FastAPI 서버 WebSocket 채널
  WebSocketChannel? _channel;

  // SampleRate FastAPI 서버와 동일하게 맞게
  final int sampleRate = 16000;
  final int bufferSeconds = 5;

  bool isCapturing = false;

  Future<void> initPlayer() async {
    try {
      await _player.openPlayer();
      debugPrint("🎧 Player initialized successfully");
    } catch (e, s) {
      debugPrint("❌ Player init failed: $e");
      debugPrintStack(stackTrace: s);
    }
  }

  Future<bool?> initCapture() => _audioCapture.init();

  Future<void> startCapture(void Function(Object) onError,
      {String wsUrl = "ws://192.168.0.10:8080/stream"}) async {
    if (isCapturing) return;

    final Initialized = await initCapture();
    if (Initialized != true) {
      throw Exception("🎙️ 마이크 초기화 실패!");
    }

    // WebSocket 연결
    _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
    debugPrint("🌐 Connected to FastAPI server: $wsUrl");

    // 서버 메시지 수신 (트리거 감지 이벤트)
    _channel!.stream.listen((message) {
      debugPrint("📩 Server message: $message");
      if (message == "TRIGGER_DETECTED") {
        debugPrint("🚨 트리거 감지됨 (서버에서)");
      }
    }, onError: (e) {
      debugPrint("⚠️ WebSocket Error: $e");
    }, onDone: () {
      debugPrint("🔌 WebSocket closed");
    });

    await _audioCapture.start(
      _onAudioData,
      onError,
      sampleRate: sampleRate,
      bufferSize: 3000,
    );

    isCapturing = true;
    debugPrint("✅ Audio capture started (streaming to FastAPI)");
  }

  void onError(Object error) {
    print("🎧 오류 발생: $error");
  }

  // PCM 콜백 - Flutter 버퍼 + FastAPI로 전송
  void _onAudioData(dynamic obj) {
    final data = Float64List.fromList(obj.cast<double>());

    // 슬라이딩 버퍼 유지
    _buffer.add(data);
    final maxChunks = (sampleRate * bufferSeconds / data.length).ceil();
    if (_buffer.length > maxChunks) {
      _buffer.removeAt(0);
    }

    // FastAPI 서버로 Base64 PCM 전송
    if (_channel != null) {
      final Int16List int16Data =
          Int16List.fromList(data.map((e) => (e * 32767).toInt()).toList());

      final encoded = base64Encode(Uint8List.view(int16Data.buffer));
      try {
        _channel!.sink.add(encoded);
      } catch (e) {
        debugPrint("⚠️ WebSocket send error: $e");
      }
    }
  }

  // 마이크 중단 + 소켓 종료
  Future<void> stopCapture() async {
    try {
      await _audioCapture.stop();
    } catch (_) {}
    try {
      await _channel?.sink.close();
    } catch (_) {}
    isCapturing = false;
    debugPrint("🛑 Audio capture & streaming stopped");
  }

  // 로컬 버퍼 WAV 저장 (테스트 용도)
  Future<void> playCaptured() async {
    final copiedBuffer = List<Float64List>.from(_buffer);
    final combined = copiedBuffer.expand((chunk) => chunk).toList();
    final Int16List intData =
        Int16List.fromList(combined.map((e) => (e * 32767).toInt()).toList());

    final filePath = '${(await getTemporaryDirectory()).path}/recorded.wav';
    final wavHeader =
        WavUtil.generateWavHeader(intData.length * 2, sampleRate, 1, 16);
    final fileData = BytesBuilder()
      ..add(wavHeader)
      ..add(Uint8List.view(intData.buffer));

    final file = File(filePath);
    await file.writeAsBytes(fileData.toBytes(), flush: true);

    debugPrint("💾 Saved local buffer to $filePath");
    await _player.startPlayer(fromURI: filePath);
  }

  Future<void> dispose() async {
    await _audioCapture.stop();
    await _player.closePlayer();
    await _channel?.sink.close();
  }

  // STT 트리거 직전까지 오디오 버퍼 저장
  Future<String> saveBufferAsWav({String? filename}) async {
    // 현재 슬라이딩 버퍼 복사
    // _buffer -> 최신 5초
    final copiedBuffer = List<Float64List>.from(_buffer);

    // 버퍼 병합
    final combined = copiedBuffer.expand((chunck) => chunck).toList();
    final Int16List intData =
        Int16List.fromList(combined.map((e) => (e * 32767).toInt()).toList());

    final filePath =
        '${(await getTemporaryDirectory()).path}/${filename ?? "captured"}.wav';

    // WAV 헤더 생성 (총 데이터 바이트 수, 샘플레이트, 채널 수, 비트 깊이)
    final wavHeader =
        WavUtil.generateWavHeader(intData.length * 2, sampleRate, 1, 16);

    // WAV 파일 데이터 조립
    final fileData = BytesBuilder()
      ..add(wavHeader)
      ..add(Uint8List.view(intData.buffer));

    // 실제 파일로 저장
    final file = File(filePath);
    await file.writeAsBytes(fileData.toBytes(), flush: true);
    debugPrint("✅ 버퍼 저장 완료: $filePath");

    return filePath;
  }
}
