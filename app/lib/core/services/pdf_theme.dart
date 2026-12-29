import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

/// Letters for every PDF the app makes. The fonts built into the pdf package
/// have no Cyrillic and print an empty box for each letter.
Future<pw.ThemeData> loadPdfTheme() async => pw.ThemeData.withFont(
      base: pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf')),
      bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf')),
    );
