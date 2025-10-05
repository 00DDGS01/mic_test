import 'dart:typed_data';
import 'dart:convert';

class WavUtil {
  static Uint8List generateWavHeader(
      int dataLength, int sampleRate, int channels, int bitsPerSample) {
    final int byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    final int blockAlign = channels * bitsPerSample ~/ 8;

    final header = BytesBuilder();
    header.add(ascii.encode('RIFF'));
    header.add(_intToBytes(36 + dataLength, 4));
    header.add(ascii.encode('WAVEfmt '));
    header.add(_intToBytes(16, 4)); // Subchunk1Size
    header.add(_intToBytes(1, 2)); // PCM
    header.add(_intToBytes(channels, 2));
    header.add(_intToBytes(sampleRate, 4));
    header.add(_intToBytes(byteRate, 4));
    header.add(_intToBytes(blockAlign, 2));
    header.add(_intToBytes(bitsPerSample, 2));
    header.add(ascii.encode('data'));
    header.add(_intToBytes(dataLength, 4));

    return header.toBytes();
  }

  static Uint8List _intToBytes(int value, int byteCount) {
    final buffer = ByteData(byteCount);
    if (byteCount == 2) {
      buffer.setInt16(0, value, Endian.little);
    } else {
      buffer.setInt32(0, value, Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}
