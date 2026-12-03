import 'dart:math' as math;
import 'package:expense_manager/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _linearize(int channel) {
  final c = channel / 255.0;
  return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _linearize((color.r * 255).round());
  final g = _linearize((color.g * 255).round());
  final b = _linearize((color.b * 255).round());
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('WCAG AA Contrast (NFR-09 & Playbook Phase 3)', () {
    void checkPalette(String name, AppColorTokens tokens) {
      test('$name text pairs meet >= 4.5:1 contrast', () {
        expect(_contrastRatio(tokens.text, tokens.background), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(tokens.text, tokens.surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(tokens.mutedText, tokens.background), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(tokens.mutedText, tokens.surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(tokens.accent, tokens.surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(tokens.onAccent, tokens.accent), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(tokens.negative, tokens.surface), greaterThanOrEqualTo(4.5));
      });
    }

    checkPalette('Light', AppColorTokens.light);
    checkPalette('Dark', AppColorTokens.dark);
  });
}

