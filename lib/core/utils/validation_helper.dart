// ============================================================================
// FILE: validation_helper.dart
// PURPOSE: Centralized validation logic for form fields. Instead of scattering
//          regex patterns and error messages across 5 different screens, we
//          define them once here. Makes it easy to tighten rules later
//          (e.g. "passwords must have uppercase" → change one function).
// ============================================================================

class ValidationHelper {
  // Email — proper check, used for real login/password-reset since
  // Firebase Auth needs a genuine deliverable email address (password
  // reset links are sent to it).
  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    final regex = RegExp(r'^[\w.+-]+@[\w-]+\.[a-zA-Z]{2,}$');
    return regex.hasMatch(trimmed);
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'इमेल ठेगाना आवश्यक छ';
    if (!isValidEmail(value)) return 'मान्य इमेल ठेगाना हाल्नुहोस् (जस्तै: name@example.com)';
    return null;
  }

  // Bug 2: email is now optional wherever phone-or-email is acceptable
  // (registration, staff-entered child's parent contact) — only checks
  // format if the person actually typed something.
  static String? validateEmailOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!isValidEmail(value)) return 'मान्य इमेल ठेगाना हाल्नुहोस् (जस्तै: name@example.com)';
    return null;
  }

  // Phone number — Nepal mobile numbers only: exactly 10 digits, starting
  // with 97 or 98 (NTC/Ncell ranges like 984, 985, 986, 974, 975, 980,
  // 981, 982). Strips spaces/dashes/+977 country code before checking.
  static bool isValidPhone(String phone) {
    var cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanPhone.length == 13 && cleanPhone.startsWith('977')) {
      cleanPhone = cleanPhone.substring(3);
    } else if (cleanPhone.length == 12 && cleanPhone.startsWith('0977')) {
      cleanPhone = cleanPhone.substring(4);
    }
    return RegExp(r'^(97|98)\d{8}$').hasMatch(cleanPhone);
  }

  static String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) return 'फोन नम्बर आवश्यक छ';
    if (!isValidPhone(value)) {
      return 'मान्य नेपाली मोबाइल नम्बर हाल्नुहोस् (97 वा 98 बाट सुरु हुने 10 अंक)';
    }
    return null;
  }

  // Same check but the field itself is optional (used where either phone
  // OR email is required, not both) — only validates format if typed.
  static String? validatePhoneNumberOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!isValidPhone(value)) {
      return 'मान्य नेपाली मोबाइल नम्बर हाल्नुहोस् (97 वा 98 बाट सुरु हुने 10 अंक)';
    }
    return null;
  }

  // Password — at least 6 chars. (Kept intentionally simple for the MVP;
  // tighten with uppercase/digit/symbol checks later if required.)
  static bool isValidPassword(String password) => password.length >= 6;

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'पासवर्ड आवश्यक छ';
    if (value.length < 6) return 'कम्तिमा 6 अक्षरको पासवर्ड चाहिन्छ';
    return null;
  }

  // Confirm password — must exactly match the first password
  static String? validateConfirmPassword(String? value, String? originalPassword) {
    if (value == null || value.isEmpty) return 'पासवर्ड पुष्टि आवश्यक छ';
    if (value != originalPassword) return 'पासवर्ड मिलेन';
    return null;
  }

  // Name — at least 2 chars, no special symbols (allow spaces for names like "Ram Kumar")
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) return 'नाम आवश्यक छ';
    final trimmed = value.trim();
    if (trimmed.length < 2) return 'कम्तिमा 2 अक्षर चाहिन्छ';
    // Allow letters, spaces, hyphens (for compound names)
    if (!RegExp(r"^[a-zA-Z\s\-']+$").hasMatch(trimmed)) {
      return 'नाममा केवल अक्षर र खाली स्थान राख्नुहोस्';
    }
    return null;
  }

  // Child UID — optional field, but if filled should be alphanumeric
  static String? validateUID(String? value) {
    if (value == null || value.isEmpty) return null; // optional
    if (value.length < 3) return 'कम्तिमा 3 अक्षर चाहिन्छ';
    if (!RegExp(r'^[a-zA-Z0-9\-_]+$').hasMatch(value)) {
      return 'UID मा केवल अक्षर, संख्या, - र _ राख्नुहोस्';
    }
    return null;
  }

  // Address — just check it's not empty and has minimal length
  static String? validateAddress(String? value) {
    if (value == null || value.isEmpty) return 'ठेगाना आवश्यक छ';
    if (value.trim().length < 3) return 'कम्तिमा 3 अक्षर चाहिन्छ';
    return null;
  }
}
