import 'dart:typed_data';

import 'package:cara_oq/modules/music/data/services/wav_audio_signal_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects an empty-signal WAV as silence', () {
    expect(WavAudioSignalDetector.containsVoice(_wavSamples(0)), isFalse);
  });

  test('detects voiced PCM in a WAV recording', () {
    expect(WavAudioSignalDetector.containsVoice(_wavSamples(4096)), isTrue);
  });

  test('rejects malformed or unsupported WAV data', () {
    expect(
      () => WavAudioSignalDetector.containsVoice(Uint8List(8)),
      throwsFormatException,
    );
    expect(
      () => WavAudioSignalDetector.containsVoice(_wavSamples(4096, format: 3)),
      throwsFormatException,
    );
  });
}

Uint8List _wavSamples(int sampleValue, {int format = 1}) {
  const int sampleCount = 160;
  final Uint8List bytes = Uint8List(44 + sampleCount * 2);
  final ByteData data = ByteData.sublistView(bytes);
  _writeTag(bytes, 0, 'RIFF');
  data.setUint32(4, bytes.length - 8, Endian.little);
  _writeTag(bytes, 8, 'WAVE');
  _writeTag(bytes, 12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, format, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, 16000, Endian.little);
  data.setUint32(28, 32000, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  _writeTag(bytes, 36, 'data');
  data.setUint32(40, sampleCount * 2, Endian.little);
  for (int index = 0; index < sampleCount; index++) {
    data.setInt16(44 + index * 2, sampleValue, Endian.little);
  }
  return bytes;
}

void _writeTag(Uint8List bytes, int offset, String tag) {
  for (int index = 0; index < tag.length; index++) {
    bytes[offset + index] = tag.codeUnitAt(index);
  }
}
