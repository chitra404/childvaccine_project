// ============================================================================
// FILE: nepal_geography.dart
// PURPOSE: Static Province -> District data for Nepal, used to build the
//          cascading "प्रदेश -> जिल्ला -> नगरपालिका/गाउँपालिका -> वार्ड"
//          address picker (Bug 3). Municipality/VDC name is a free-text
//          field (all 753 local levels is too much to hardcode reliably),
//          and ward is a plain 1-33 number picker - together with district,
//          this is enough to filter/show health posts on the map for that
//          ward without forcing the user to type a full address by hand.
// ============================================================================

class NepalGeography {
  // 7 provinces, in official order.
  static const List<String> provinces = [
    'कोशी प्रदेश',
    'मधेश प्रदेश',
    'बागमती प्रदेश',
    'गण्डकी प्रदेश',
    'लुम्बिनी प्रदेश',
    'कर्णाली प्रदेश',
    'सुदूरपश्चिम प्रदेश',
  ];

  // All 77 districts, grouped under their province (Devanagari names -
  // matches what health post / child address fields display elsewhere
  // in the app).
  static const Map<String, List<String>> districtsByProvince = {
    'कोशी प्रदेश': [
      'भोजपुर', 'धनकुटा', 'इलाम', 'झापा', 'खोटाङ', 'मोरङ', 'ओखलढुंगा',
      'पाँचथर', 'संखुवासभा', 'सोलुखुम्बु', 'सुनसरी', 'ताप्लेजुङ', 'तेह्रथुम', 'उदयपुर',
    ],
    'मधेश प्रदेश': [
      'बारा', 'धनुषा', 'महोत्तरी', 'पर्सा', 'रौतहट', 'सप्तरी', 'सर्लाही', 'सिराहा',
    ],
    'बागमती प्रदेश': [
      'भक्तपुर', 'चितवन', 'धादिङ', 'दोलखा', 'काठमाडौं', 'काभ्रेपलाञ्चोक',
      'ललितपुर', 'मकवानपुर', 'नुवाकोट', 'रामेछाप', 'रसुवा', 'सिन्धुली', 'सिन्धुपाल्चोक',
    ],
    'गण्डकी प्रदेश': [
      'बागलुङ', 'गोरखा', 'कास्की', 'लमजुङ', 'मनाङ', 'मुस्ताङ', 'म्याग्दी',
      'नवलपुर', 'पर्वत', 'स्याङ्जा', 'तनहुँ',
    ],
    'लुम्बिनी प्रदेश': [
      'अर्घाखाँची', 'बाँके', 'बर्दिया', 'दाङ', 'पूर्वी रुकुम', 'गुल्मी',
      'कपिलवस्तु', 'पाल्पा', 'नवलपरासी (पश्चिम)', 'प्युठान', 'रोल्पा', 'रुपन्देही',
    ],
    'कर्णाली प्रदेश': [
      'दैलेख', 'डोल्पा', 'हुम्ला', 'जाजरकोट', 'जुम्ला', 'कालिकोट',
      'मुगु', 'सल्यान', 'सुर्खेत', 'पश्चिमी रुकुम',
    ],
    'सुदूरपश्चिम प्रदेश': [
      'अछाम', 'बैतडी', 'बझाङ', 'बाजुरा', 'दादेलधुरा', 'दार्चुला',
      'कैलाली', 'कञ्चनपुर', 'डोटी',
    ],
  };

  static List<String> districtsFor(String? province) {
    if (province == null) return const [];
    return districtsByProvince[province] ?? const [];
  }

  // Ward numbers - 33 covers every municipality/VDC in Nepal (the largest
  // metros go up to 32); shown as a simple 1..33 dropdown next to the
  // free-text municipality/VDC name field.
  // Note: List.generate() is not a const constructor, so this list can't
  // itself be `const` - it's still only built once (static final), just
  // not at compile time.
  static final List<int> wardNumbers = List<int>.generate(33, (i) => i + 1);
}
