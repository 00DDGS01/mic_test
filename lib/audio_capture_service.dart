import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter_audio_capture/flutter_audio_capture.dart';
import 'package:flutter_sound/flutter_sound.dart';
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

  final int sampleRate = 44100;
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

  Future<void> startCapture(void Function(Object) onError) async {
    if (isCapturing) return;

    final initialized = await initCapture();
    if (initialized != true) {
      throw Exception("🎙️ 초기화 실패!");
    }

    await _audioCapture.start(
      _onAudioData,
      onError,
      sampleRate: 44100,
      bufferSize: 3000,
    );

    isCapturing = true;
  }

  void onError(Object error) {
    print("🎧 오류 발생: $error");
  }

  void _onAudioData(dynamic obj) {
    final data = Float64List.fromList(obj.cast<double>());
    _buffer.add(data);

    final maxChunks = (sampleRate * bufferSeconds / data.length).ceil();
    if (_buffer.length > maxChunks) {
      _buffer.removeAt(0);
    }
  }

  Future<void> stopCapture() async {
    await _audioCapture.stop();
    isCapturing = false;
  }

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

    await _player.startPlayer(fromURI: filePath);
  }

  Future<void> dispose() async {
    await _audioCapture.stop();
    await _player.closePlayer();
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
