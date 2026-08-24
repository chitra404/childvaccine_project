// ============================================================================
// FILE: nepali_transliteration.dart
// PURPOSE: Fixes the reported bug: "if there is only nepali then english
//          will not work - i press k it will be 'क' and K it should be 'ख'".
//          This is a best-effort PHONETIC typing helper: type Roman letters
//          into a Nepali name field and see Devanagari appear live, using
//          the shift = aspirated-pair convention you described (k -> क,
//          K -> ख, g -> ग, G -> घ, and so on).
//
// HONEST LIMITATION: this tracks your keystrokes as you type LEFT TO RIGHT
// and rebuilds the Devanagari text from that buffer - it works well for
// normal name typing, but editing/inserting in the MIDDLE of already-typed
// text, or selecting-and-retyping a chunk, is not fully supported (it falls
// back to a reasonable but imperfect guess). For guaranteed-correct Nepali
// input in any situation, the simplest real fix is installing a system
// Nepali Unicode keyboard (e.g. Google Input Tools) on the phone itself -
// that requires no app code at all and is what most production Nepali
// apps rely on. This formatter is a convenience on top of that, not a
// replacement for it.
// ============================================================================

import 'package:flutter/services.dart';

class NepaliTransliterationFormatter extends TextInputFormatter {
  // Roman keystrokes typed so far, kept separately from the Devanagari
  // text that's actually displayed (since Devanagari can't be "un-typed"
  // back into Roman to figure out what was typed).
  String _romanBuffer = '';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final lengthDelta = newValue.text.length - oldValue.text.length;

    if (lengthDelta > 0 && newValue.selection.baseOffset == newValue.text.length) {
      // Simple append at the end - the common case while typing a name.
      final inserted = newValue.text.substring(oldValue.text.length);
      _romanBuffer += inserted;
    } else if (lengthDelta < 0) {
      // Backspace / delete - remove one Roman character too. Not perfectly
      // 1:1 with Devanagari clusters, but good enough for fixing typos.
      if (_romanBuffer.isNotEmpty) {
        _romanBuffer = _romanBuffer.substring(0, _romanBuffer.length - 1);
      }
    } else if (newValue.text.isEmpty) {
      _romanBuffer = '';
    } else if (lengthDelta == 0 && newValue.text != oldValue.text) {
      // A paste/replace that isn't a simple append - we can't recover the
      // original Roman intent, so just fall back to showing whatever was
      // pasted as-is (better than corrupting it further).
      return newValue;
    }

    final transliterated = NepaliTransliteration.transliterate(_romanBuffer);
    return TextEditingValue(
      text: transliterated,
      selection: TextSelection.collapsed(offset: transliterated.length),
    );
  }
}

class NepaliTransliteration {
  NepaliTransliteration._();

  // Longest-match-first list of (roman, devanagari-consonant) pairs.
  // Case matters: the SECOND item of each pair is what you get with the
  // Shift/uppercase version of the same letter, per your requested scheme
  // (k -> क, K -> ख).
  static const Map<String, String> _consonants = {
    // two-letter combos some people also type out of habit
    'kh': 'ख', 'gh': 'घ', 'ch': 'छ', 'jh': 'झ', 'th': 'थ', 'dh': 'ध', 'ph': 'फ', 'bh': 'भ', 'sh': 'श',
    // single-letter base + shift-for-aspirate pairs
    'k': 'क', 'K': 'ख',
    'g': 'ग', 'G': 'घ',
    'c': 'च', 'C': 'छ',
    'j': 'ज', 'J': 'झ',
    't': 'त', 'T': 'थ',
    'd': 'द', 'D': 'ध',
    'p': 'प', 'P': 'फ',
    'b': 'ब', 'B': 'भ',
    'n': 'न', 'N': 'ण',
    'm': 'म', 'M': 'म',
    's': 'स', 'S': 'श',
    'h': 'ह', 'H': 'ह',
    'r': 'र', 'R': 'र',
    'l': 'ल', 'L': 'ल',
    'y': 'य', 'Y': 'य',
    'v': 'व', 'w': 'व', 'V': 'व', 'W': 'व',
    'q': 'क', 'x': 'क्ष', 'z': 'ज',
  };

  // Independent vowel forms - used at the very start of a word, or right
  // after another vowel.
  static const Map<String, String> _independentVowels = {
    'aa': 'आ', 'ee': 'ई', 'oo': 'ऊ', 'ai': 'ऐ', 'au': 'औ',
    'a': 'अ', 'A': 'आ', 'i': 'इ', 'I': 'ई', 'u': 'उ', 'U': 'ऊ', 'e': 'ए', 'o': 'ओ',
  };

  // Dependent vowel signs (matras) - used right after a consonant, since a
  // Devanagari consonant already carries an inherent "a" sound.
  static const Map<String, String> _matras = {
    'aa': 'ा', 'ee': 'ी', 'oo': 'ू', 'ai': 'ै', 'au': 'ौ',
    'a': '', // inherent vowel - no visible matra needed
    'A': 'ा', 'i': 'ि', 'I': 'ी', 'u': 'ु', 'U': 'ू', 'e': 'े', 'o': 'ो',
  };

  static const List<String> _vowelKeysLongestFirst = ['aa', 'ee', 'oo', 'ai', 'au', 'a', 'A', 'i', 'I', 'u', 'U', 'e', 'o'];
  static const List<String> _consonantKeysLongestFirst = [
    'kh', 'gh', 'ch', 'jh', 'th', 'dh', 'ph', 'bh', 'sh',
    'k', 'K', 'g', 'G', 'c', 'C', 'j', 'J', 't', 'T', 'd', 'D', 'p', 'P', 'b', 'B',
    'n', 'N', 'm', 'M', 's', 'S', 'h', 'H', 'r', 'R', 'l', 'L', 'y', 'Y', 'v', 'V', 'w', 'W', 'q', 'x', 'z',
  ];

  /// Converts a Roman string into Devanagari using greedy longest-match
  /// lookups, tracking whether the previous unit was a consonant (to
  /// decide matra vs independent vowel) or whitespace/start (independent
  /// vowel, and consonants reset to their plain form).
  static String transliterate(String roman) {
    final buffer = StringBuffer();
    int i = 0;
    bool afterConsonant = false;

    while (i < roman.length) {
      final remaining = roman.substring(i);

      if (remaining[0] == ' ' || remaining[0] == '\n') {
        buffer.write(remaining[0]);
        i += 1;
        afterConsonant = false;
        continue;
      }

      // Try consonants first (longest match)
      String? matchedConsonant;
      for (final key in _consonantKeysLongestFirst) {
        if (remaining.startsWith(key)) {
          matchedConsonant = key;
          break;
        }
      }
      if (matchedConsonant != null) {
        buffer.write(_consonants[matchedConsonant]);
        i += matchedConsonant.length;
        afterConsonant = true;
        continue;
      }

      // Then vowels (longest match), choosing matra vs independent form
      String? matchedVowel;
      for (final key in _vowelKeysLongestFirst) {
        if (remaining.startsWith(key)) {
          matchedVowel = key;
          break;
        }
      }
      if (matchedVowel != null) {
        buffer.write(afterConsonant ? _matras[matchedVowel] : _independentVowels[matchedVowel]);
        i += matchedVowel.length;
        afterConsonant = false;
        continue;
      }

      // Unknown character (digits, punctuation) - pass through unchanged.
      buffer.write(remaining[0]);
      i += 1;
      afterConsonant = false;
    }

    return buffer.toString();
  }
}
