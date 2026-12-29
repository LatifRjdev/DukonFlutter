import 'dart:convert';
import 'dart:typed_data';

/// Whether every letter in the PDF comes from a font that has Cyrillic: the
/// ones built into PDF readers do not, and leave an empty box instead.
bool hasOnlyEmbeddedFonts(Uint8List pdf) {
  final text = latin1.decode(pdf);
  return text.contains('/FontFile2') && !text.contains('/Type1');
}

int pageCount(Uint8List pdf) =>
    RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)).length;
