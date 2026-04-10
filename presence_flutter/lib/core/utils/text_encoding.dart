import 'dart:convert';

/// Répare l’affichage « AÃ¯cha », « systÃ¨me » quand UTF-8 a été lu comme Latin-1.
String fixLikelyMojibake(String input) {
  if (input.isEmpty || !input.contains('Ã')) return input;
  try {
    return utf8.decode(latin1.encode(input));
  } catch (_) {
    return input;
  }
}
