import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/config/app_config.dart';

void main() {
  group('AppConfig.fromName', () {
    test('prod maps to prod', () {
      expect(AppConfig.fromName('prod'), same(AppConfig.prod));
    });

    test('is case-insensitive and trimmed', () {
      expect(AppConfig.fromName('PROD '), same(AppConfig.prod));
    });

    test('dev maps to dev', () {
      expect(AppConfig.fromName('dev'), same(AppConfig.dev));
    });

    test('empty and unknown fall back to dev', () {
      expect(AppConfig.fromName(''), same(AppConfig.dev));
      expect(AppConfig.fromName('junk'), same(AppConfig.dev));
    });
  });

  group('AppConfig values', () {
    test('logging is on only in dev', () {
      expect(AppConfig.dev.enableLogging, isTrue);
      expect(AppConfig.prod.enableLogging, isFalse);
    });

    test('both use the Open Trivia DB base URL', () {
      expect(AppConfig.dev.apiBaseUrl, 'https://opentdb.com');
      expect(AppConfig.prod.apiBaseUrl, 'https://opentdb.com');
    });

    test('requests are spaced 5 seconds apart in both environments', () {
      expect(AppConfig.dev.minRequestInterval, const Duration(seconds: 5));
      expect(AppConfig.prod.minRequestInterval, const Duration(seconds: 5));
    });

    test('isDev and isProd', () {
      expect(AppConfig.dev.isDev, isTrue);
      expect(AppConfig.dev.isProd, isFalse);
      expect(AppConfig.prod.isProd, isTrue);
      expect(AppConfig.prod.isDev, isFalse);
    });

    test('current follows the ENV define (dev when not set)', () {
      const env = String.fromEnvironment('ENV', defaultValue: 'dev');
      expect(AppConfig.current, same(AppConfig.fromName(env)));
    });
  });
}
