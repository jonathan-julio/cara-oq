import 'dart:math' as math;
import 'dart:typed_data';

abstract final class WavAudioSignalDetector {
  static bool containsVoice(Uint8List bytes, {double minimumRms = 0.0015}) {
    if (bytes.length < 44 ||
        _readTag(bytes, 0) != 'RIFF' ||
        _readTag(bytes, 8) != 'WAVE') {
      throw const FormatException('Invalid WAV recording.');
    }

    final ByteData data = ByteData.sublistView(bytes);
    int? audioFormat;
    int? bitsPerSample;
    int? audioStart;
    int? audioLength;
    int offset = 12;

    while (offset + 8 <= bytes.length) {
      final String tag = _readTag(bytes, offset);
      final int chunkLength = data.getUint32(offset + 4, Endian.little);
      final int chunkStart = offset + 8;
      final int chunkEnd = chunkStart + chunkLength;
      if (chunkEnd > bytes.length) {
        throw const FormatException('Invalid WAV chunk length.');
      }

      if (tag == 'fmt ' && chunkLength >= 16) {
        audioFormat = data.getUint16(chunkStart, Endian.little);
        bitsPerSample = data.getUint16(chunkStart + 14, Endian.little);
      } else if (tag == 'data') {
        audioStart = chunkStart;
        audioLength = chunkLength;
      }

      offset = chunkEnd + (chunkLength.isOdd ? 1 : 0);
    }

    if (audioFormat != 1 ||
        bitsPerSample != 16 ||
        audioStart == null ||
        audioLength == null ||
        audioLength < 2) {
      throw const FormatException('Unsupported WAV recording format.');
    }

    double sumOfSquares = 0;
    int sampleCount = 0;
    final int audioEnd = audioStart + audioLength;
    for (int position = audioStart; position + 1 < audioEnd; position += 2) {
      final double sample = data.getInt16(position, Endian.little) / 32768.0;
      sumOfSquares += sample * sample;
      sampleCount++;
    }

    if (sampleCount == 0) {
      return false;
    }

    final double rms = math.sqrt(sumOfSquares / sampleCount);
    return rms >= minimumRms;
  }

  static String _readTag(Uint8List bytes, int offset) =>
      String.fromCharCodes(bytes.sublist(offset, offset + 4));
}
