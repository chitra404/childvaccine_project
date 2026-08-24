// ============================================================================
// FILE: app_strings.dart
// PURPOSE: Holds every piece of Nepali (and a few English) UI text used in
//          the app. Keeping strings here (instead of typing Nepali text
//          directly inside each widget) makes it easy to:
//            1. Fix a typo in one place instead of hunting through screens
//            2. Later swap to multi-language support (Nepali/English toggle)
//            3. Keep widget code clean and readable for defense walkthrough
// ============================================================================

class AppStrings {
  AppStrings._();

  // -------------------- APP --------------------
  static const String appName = 'बाल खोप ट्र्याकर'; // Child Vaccine Tracker
  static const String appTagline = 'तपाईंको बच्चाको खोप, सही समयमा';

  // -------------------- AUTH --------------------
  static const String login = 'लग - इन';
  static const String register = 'दर्ता गर्नुहोस्';
  static const String fullName = 'पूरा नाम';
  static const String phoneNumber = 'फोन नम्बर';
  static const String password = 'पासवर्ड';
  static const String confirmPassword = 'पासवर्ड पुष्टि गर्नुहोस्';
  static const String dontHaveAccount = 'खाता छैन?';
  static const String alreadyHaveAccount = 'पहिले नै खाता छ?';
  static const String createAccount = 'खाता बनाउनुहोस्';
  static const String selectRole = 'तपाईं को रूपमा लग-इन गर्नुहोस्';
  static const String parentUser = 'अभिभावक / प्रयोगकर्ता';
  static const String adminProvider = 'एडमिन / स्वास्थ्यकर्मी';
  static const String healthOfficerRole = 'स्वास्थ्यकर्मी (Health Officer)';
  static const String adminRole = 'एडमिन (Admin)';
  static const String emailAddress = 'इमेल ठेगाना';
  static const String forgotPassword = 'पासवर्ड बिर्सनुभयो?';
  static const String resetPassword = 'पासवर्ड रिसेट गर्नुहोस्';
  static const String sendResetLink = 'रिसेट लिङ्क पठाउनुहोस्';
  static const String checkEmailForReset = 'तपाईंको इमेलमा पासवर्ड रिसेट लिङ्क पठाइएको छ।';
  static const String fullNameEnglish = 'पूरा नाम (अंग्रेजीमा)';
  static const String childNameEnglish = 'बच्चाको नाम (अंग्रेजीमा)';

  // -------------------- PARENT HOME --------------------
  static const String myChildren = 'मेरा बच्चाहरू';
  static const String addChild = 'बच्चा थप्नुहोस्';
  static const String upcomingVaccine = 'आउँदो खोप';
  static const String noUpcoming = 'कुनै आउँदो खोप छैन';
  static const String viewSchedule = 'तालिका हेर्नुहोस्';
  static const String quickActions = 'द्रुत कार्यहरू';
  static const String nearbyHealthPost = 'नजिकको स्वास्थ्य चौकी';
  static const String notifications = 'सूचनाहरू';
  static const String feedback = 'प्रतिक्रिया';

  // -------------------- ADD CHILD --------------------
  static const String childName = "बच्चाको नाम";
  static const String childUID = 'बच्चा परिचय नम्बर (UID)';
  static const String dateOfBirth = 'जन्म मिति';
  static const String gender = 'लिङ्ग';
  static const String male = 'बालक';
  static const String female = 'बालिका';
  static const String saveChild = 'सेव गर्नुहोस्';
  static const String parentContact = 'अभिभावकको सम्पर्क नम्बर';
  static const String address = 'ठेगाना';

  // -------------------- SCHEDULE --------------------
  static const String vaccineSchedule = 'खोप तालिका';
  static const String dose = 'पटक';
  static const String dueOn = 'मिति';
  static const String scheduleTiming = 'खोप लाग्ने समय';
  static const String status = 'स्थिति';
  static const String completed = 'सम्पन्न भयो';
  static const String upcomingStatus = 'आउँदै छ';
  static const String dueSoonStatus = 'छिट्टै आउने';
  static const String overdueStatus = 'म्याद नाघेको';
  static const String markAsTaken = 'खोप लगाइयो भनी पुष्टि गर्नुहोस्';
  static const String protectsAgainst = 'रोगबाट बचाउँछ';
  static const String injectionSite = 'सुई लगाउने स्थान';

  // -------------------- NOTIFICATIONS --------------------
  static const String notif7Days = 'अर्को खोपको लागि ७ दिन बाँकी छ';
  static const String notif3Days = 'अर्को खोपको लागि ३ दिन मात्र बाँकी छ';
  static const String notifToday = 'आज तपाईंको बच्चाको खोप लगाउने दिन हो';
  static const String confirmTaken = 'हो, खोप लगाइयो';
  static const String remindLater = 'पछि सम्झाउनुहोस्';

  // -------------------- FEEDBACK --------------------
  static const String feedbackTitle = 'खोप पछिको प्रतिक्रिया';
  static const String feedbackSubtitle = '(यो फारम भर्नु अनिवार्य छैन)';
  static const String sideEffectQuestion = 'के कुनै साइड इफेक्ट देखियो?';
  static const String selectSymptoms = 'लक्षणहरू छान्नुहोस्';
  static const String fever = 'ज्वरो';
  static const String swelling = 'सुनिने/सुजन';
  static const String rash = 'जोग्ने/दादुरा';
  static const String cryingExcess = 'धेरै रुने';
  static const String noSymptom = 'कुनै लक्षण देखिएन';
  static const String additionalNotes = 'थप टिप्पणी (वैकल्पिक)';
  static const String submitFeedback = 'पेश गर्नुहोस्';
  static const String skipFeedback = 'स्किप गर्नुहोस्';

  // -------------------- MAP --------------------
  static const String mapTitle = 'नजिकको स्वास्थ्य चौकी पत्ता लगाउनुहोस्';
  static const String findRoute = 'बाटो देखाउनुहोस्';
  static const String distanceAway = 'टाढा';

  // -------------------- PROFILE --------------------
  static const String myProfile = 'मेरो प्रोफाइल';
  static const String editProfile = 'सम्पादन गर्नुहोस्';
  static const String language = 'भाषा';
  static const String logout = 'लग-आउट';

  // -------------------- ADMIN --------------------
  static const String adminDashboard = 'एडमिन ड्यासबोर्ड';
  static const String totalChildren = 'कुल बच्चाहरू';
  static const String totalVaccinations = 'कुल खोप दिइयो';
  static const String pendingVaccinations = 'बाँकी खोप';
  static const String manageCenters = 'केन्द्रहरू व्यवस्थापन';
  static const String viewReports = 'रिपोर्ट हेर्नुहोस्';
  static const String recentActivity = 'भर्खरको गतिविधि';
  static const String allChildrenRecords = 'सबै बच्चाहरूको विवरण';

  // -------------------- COMMON --------------------
  static const String cancel = 'रद्द गर्नुहोस्';
  static const String save = 'सेव गर्नुहोस्';
  static const String search = 'खोज्नुहोस्';
  static const String loading = 'लोड हुँदैछ...';
}
