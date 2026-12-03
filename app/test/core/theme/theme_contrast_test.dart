import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dukonpro/core/theme/app_theme.dart';
import 'package:dukonpro/core/theme/contrast_utils.dart';
import 'package:dukonpro/core/theme/theme_extensions.dart';

const double _aa = 4.5;
const double _aaLarge = 3.0;

Widget _wrap(ThemeData theme, Widget child) => MaterialApp(
      home: Theme(
        data: theme,
        child: Scaffold(body: Builder(builder: (_) => child)),
      ),
    );

Future<Color> _read(
  WidgetTester tester,
  ThemeData theme,
  Color Function(BuildContext) read,
) async {
  late Color result;
  await tester.pumpWidget(_wrap(
    theme,
    Builder(builder: (ctx) {
      result = read(ctx);
      return const SizedBox();
    }),
  ));
  return result;
}


/// Semantic accents painted AS FOREGROUND on a page surface.
///
/// This is the reading the suite was missing. The `onX on X` cases below check
/// each accent used as a *fill* with text on top. Nothing in the app does
/// that — `onSuccess`/`onDanger`/`onWarning`/`onInfo` have no call sites at
/// all — while all 63 uses of `warning`, and the same shape for the other
/// three, paint the accent itself as an icon or a label on `bg`/`surface`.
///
/// Because only the unused reading was checked, `warning` shipped as amber-500
/// at 2.15:1 on white: less than half of AA, on a till used in daylight. It is
/// amber-700 now, and this table is here so the gap cannot reopen quietly.
///
/// Pairs that do not meet AA yet are listed in [_knownBelowAa] with the ratio
/// measured when it was written, rather than omitted. A new shortfall fails;
/// an existing one cannot get worse; and the debt stays countable instead of
/// invisible. Raising the dark palette is a deliberate change of its own —
/// it moves every dark golden — so it is not folded in here.
const _knownBelowAa = <String, double>{
  // Light: the two accents that clear AA on white but not on the slightly
  // tinted page background behind the cards.
  'light danger on bg': 4.30,
  'light warning on bg': 4.47,
  // Dark: three of the four accents sit near 4 against both dark surfaces.
  'dark success on bg': 4.24,
  'dark success on surface': 3.96,
  'dark danger on bg': 4.03,
  'dark danger on surface': 3.77,
  'dark info on bg': 3.77,
  'dark info on surface': 3.52,
};

void main() {
  for (final entry in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    final themeName = entry.key;
    final theme = entry.value;

    group('ThemeColors WCAG AA contrast ($themeName)', () {
      testWidgets('textPrimary on bg ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.textPrimary);
        final bg = await _read(t, theme, (c) => c.bg);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('textPrimary on surface ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.textPrimary);
        final bg = await _read(t, theme, (c) => c.surface);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('textSecondary on bg ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.textSecondary);
        final bg = await _read(t, theme, (c) => c.bg);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('textSecondary on surface ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.textSecondary);
        final bg = await _read(t, theme, (c) => c.surface);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('textMuted on surface ≥ AA-large (captions only)', (t) async {
        final fg = await _read(t, theme, (c) => c.textMuted);
        final bg = await _read(t, theme, (c) => c.surface);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aaLarge));
      });

      testWidgets('onPrimary on primary ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.onPrimary);
        final bg = await _read(t, theme, (c) => c.primary);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('onSuccess on success ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.onSuccess);
        final bg = await _read(t, theme, (c) => c.success);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('onDanger on danger ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.onDanger);
        final bg = await _read(t, theme, (c) => c.danger);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('onWarning on warning ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.onWarning);
        final bg = await _read(t, theme, (c) => c.warning);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      testWidgets('onInfo on info ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.onInfo);
        final bg = await _read(t, theme, (c) => c.info);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });

      // Accents as foreground — see the note on _knownBelowAa.
      for (final accent in <String, Color Function(BuildContext)>{
        'success': (c) => c.success,
        'danger': (c) => c.danger,
        'warning': (c) => c.warning,
        'info': (c) => c.info,
      }.entries) {
        for (final surface in <String, Color Function(BuildContext)>{
          'bg': (c) => c.bg,
          'surface': (c) => c.surface,
        }.entries) {
          final key = '$themeName ${accent.key} on ${surface.key}';
          testWidgets('$key (as foreground)', (t) async {
            final fg = await _read(t, theme, accent.value);
            final bg = await _read(t, theme, surface.value);
            final ratio = contrastRatio(fg, bg);
            final known = _knownBelowAa[key];
            if (known == null) {
              expect(ratio, greaterThanOrEqualTo(_aa),
                  reason: '$key dropped below AA. If this is deliberate, add '
                      'it to _knownBelowAa with its measured ratio.');
            } else {
              // Ratchet: a listed pair may improve, never regress. Drop its
              // entry once it clears AA.
              expect(ratio, greaterThanOrEqualTo(known - 0.01),
                  reason: '$key got worse than the ${known.toStringAsFixed(2)}:1 '
                      'recorded in _knownBelowAa.');
              expect(ratio, lessThan(_aa),
                  reason: '$key now meets AA — remove it from _knownBelowAa.');
            }
          });
        }
      }

      testWidgets('textPrimary on surfaceMuted ≥ AA', (t) async {
        final fg = await _read(t, theme, (c) => c.textPrimary);
        final bg = await _read(t, theme, (c) => c.surfaceMuted);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(_aa));
      });
    });
  }
}
