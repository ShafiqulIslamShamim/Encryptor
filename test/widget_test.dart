// Unit tests for the pure conversion helpers.
//
// These tests intentionally avoid Firebase, platform channels and secure
// storage, so they run on every platform without extra setup.

import 'package:flutter_test/flutter_test.dart';

import 'package:encryptor/services/conversion_manager.dart';
import 'package:encryptor/services/converters/color_converters.dart';
import 'package:encryptor/services/converters/number_converters.dart';
import 'package:encryptor/services/converters/text_converters.dart';

void main() {
  group('ConversionManager', () {
    test('Base64 encodes UTF-8 text', () async {
      final result = await ConversionManager.perform(
        entryValue: '0',
        input: 'Hello, Encryptor!',
        result: '',
        isInputFocused: true,
        useHexFormat: false,
      );

      expect(result.error, isNull);
      expect(result.result, 'SGVsbG8sIEVuY3J5cHRvciE=');
    });

    test('Base64 decoder ignores surrounding whitespace', () async {
      final result = await ConversionManager.perform(
        entryValue: '0',
        input: '',
        result: '  SGVsbG8=  ',
        isInputFocused: false,
        useHexFormat: false,
      );

      expect(result.error, isNull);
      expect(result.input, 'Hello');
    });

    test('decimal conversion produces all four bases', () async {
      final result = await ConversionManager.perform(
        entryValue: '16',
        input: '255',
        result: '',
        isInputFocused: true,
        useHexFormat: false,
      );

      expect(result.error, isNull);
      expect(result.readOnlyResult, isTrue);
      expect(result.result, contains('Decimal: 255'));
      expect(result.result, contains('Binary:  11111111'));
      expect(result.result, contains('Octal:   377'));
      expect(result.result, contains('Hex:     FF'));
    });

    test('invalid input returns a user-facing error instead of throwing',
        () async {
      final result = await ConversionManager.perform(
        entryValue: '0',
        input: '',
        result: 'not base64!!',
        isInputFocused: false,
        useHexFormat: false,
      );

      expect(result.error, isNotNull);
      expect(result.error, isNot(contains('FormatException')));
    });
  });

  group('pure converters', () {
    test('SHA-256 matches the known digest of abc', () {
      expect(
        TextConverters.hash('abc', 'SHA-256'),
        'ba7816bf8f01cfea414140de5dae2223'
        'b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('URL encoding keeps unreserved characters', () {
      expect(TextConverters.urlEncode('a b~c'), 'a%20b~c');
    });

    test('binary calculator handles signed terms', () {
      expect(NumberConverters.calculateBinary('1010 - 10 + 1'), '1001');
    });

    test('color converters round-trip packed ARGB', () {
      const color = 0x80FF8000;
      final hex = ColorConverters.formatArgbHex(color);
      expect(ColorConverters.parseColor(hex), color);
      expect(ColorConverters.alpha(color), 128);
      expect(ColorConverters.red(color), 255);
    });
  });
}
