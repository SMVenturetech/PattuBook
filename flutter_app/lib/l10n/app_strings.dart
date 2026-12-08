enum AppLang {
  en('en', 'EN', 'English', 'English'),
  ml('ml', 'മല', 'മലയാളം', 'Malayalam'),
  ta('ta', 'தமி', 'தமிழ்', 'Tamil'),
  hi('hi', 'हिं', 'हिन्दी', 'Hindi');

  final String code;
  final String shortCode;
  final String nativeName;
  final String englishName;

  const AppLang(this.code, this.shortCode, this.nativeName, this.englishName);

  static AppLang fromCode(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final v in AppLang.values) {
      if (v.code == normalized) return v;
    }
    return AppLang.en;
  }
}

class AppStrings {
  final AppLang lang;

  const AppStrings(this.lang);

  factory AppStrings.of(AppLang lang) => AppStrings(lang);

  String _pick(String en, String ml, String ta, String hi) {
    switch (lang) {
      case AppLang.ml:
        return ml;
      case AppLang.ta:
        return ta;
      case AppLang.hi:
        return hi;
      case AppLang.en:
        return en;
    }
  }

  // Branding & Auth
  String get appName => 'PattuBook';
  String get authTagline => _pick(
        'Sign in with Password or 4-Digit PIN to manage your store ledger.',
        'നിങ്ങളുടെ കടയുടെ കണക്കുകൾക്കായി പാസ്‌വേഡ് അല്ലെങ്കിൽ 4-അക്ക പിൻ ഉപയോഗിച്ച് ലോഗിൻ ചെയ്യുക.',
        'உங்கள் கடை கணக்குகளை நிர்வகிக்க கடவுச்சொல் அல்லது 4-இலக்க பின் மூலம் உள்நுழையவும்.',
        'अपनी दुकान के खाते देखने के लिए पासवर्ड या 4-अंकों के पिन से साइन इन करें।',
      );
  String get signIn => _pick('Sign In', 'സൈൻ ഇൻ', 'உள்நுழை', 'साइन इन');
  String get signUp => _pick('Sign Up', 'സൈൻ അപ്പ്', 'பதிவு செய்', 'साइन अप');
  String get reset => _pick('Reset', 'റീസെറ്റ്', 'மீட்டமை', 'रीसेट');
  String get emailPlusPassword => _pick(
        'Email + Password',
        'ഇമെയിൽ + പാസ്‌വേഡ്',
        'மின்னஞ்சல் + கடவுச்சொல்',
        'ईमेल + पासवर्ड',
      );
  String get emailPlusPin => _pick(
        'Email + 4-Digit PIN',
        'ഇമെയിൽ + 4-അക്ക പിൻ',
        'மின்னஞ்சல் + 4-இலக்க பின்',
        'ईमेल + 4-अंक पिन',
      );
  String get merchantNameReq => _pick(
        'Merchant Name *',
        'വ്യാപാരിയുടെ പേര് *',
        'வணிகர் பெயர் *',
        'व्यापारी का नाम *',
      );
  String get shopNameReq => _pick(
        'Shop Name *',
        'കടയുടെ പേര് *',
        'கடை பெயர் *',
        'दुकान का नाम *',
      );
  String get phoneReq => _pick(
        'Phone Number *',
        'ഫോൺ നമ്പർ *',
        'தொலைபேசி எண் *',
        'फ़ोन नंबर *',
      );
  String get upiOptional => _pick(
        'Merchant UPI ID (Optional)',
        'UPI ഐഡി (ഐച്ഛികം)',
        'UPI ஐடி (விருப்பம்)',
        'UPI आईडी (वैकल्पिक)',
      );
  String get emailReq => _pick(
        'Email Address *',
        'ഇമെയിൽ വിലാസം *',
        'மின்னஞ்சல் முகவரி *',
        'ईमेल पता *',
      );
  String get sendOtp => _pick('Send OTP', 'OTP അയയ്ക്കുക', 'OTP அனுப்பு', 'OTP भेजें');
  String get resendOtp => _pick('Resend OTP', 'വീണ്ടും അയയ്ക്കുക', 'மீண்டும் அனுப்பு', 'फिर भेजें');
  String get otp6Req => _pick(
        '6-Digit Email OTP *',
        '6-അക്ക ഇമെയിൽ OTP *',
        '6-இலக்க மின்னஞ்சல் OTP *',
        '6-अंकों का ईमेल OTP *',
      );
  String get passwordReq => _pick(
        'Password (6+ chars) *',
        'പാസ്‌വേഡ് (6+ അക്ഷരങ്ങൾ) *',
        'கடவுச்சொல் (6+ எழுத்துகள்) *',
        'पासवर्ड (6+ अक्षर) *',
      );
  String get newPasswordReq => _pick(
        'New Password (6+ chars) *',
        'പുതിയ പാസ്‌വേഡ് (6+ അക്ഷരങ്ങൾ) *',
        'புதிய கடவுச்சொல் (6+ எழுத்துகள்) *',
        'नया पासवर्ड (6+ अक्षर) *',
      );
  String get pinSignupReq => _pick(
        '4-Digit Quick Login PIN *',
        '4-അക്ക ലോഗിൻ പിൻ *',
        '4-இலக்க உள்நுழைவு பின் *',
        '4-अंकों का लॉगिन पिन *',
      );
  String get pinLoginReq => _pick(
        '4-Digit PIN *',
        '4-അക്ക പിൻ *',
        '4-இலக்க பின் *',
        '4-अंक पिन *',
      );
  String get random => _pick('Random', 'റാൻഡം', 'சீரற்ற', 'रैंडम');
  String get pleaseWait => _pick(
        'Please wait...',
        'കാത്തിരിക്കുക...',
        'காத்திருக்கவும்...',
        'कृपया प्रतीक्षा करें...',
      );
  String get signInWithPin => _pick(
        'Sign In with 4-Digit PIN',
        '4-അക്ക പിൻ ഉപയോഗിച്ച് ലോഗിൻ',
        '4-இலக்க பின் மூலம் உள்நுழை',
        '4-अंक पिन से साइन इन करें',
      );
  String get signInWithPassword => _pick(
        'Sign In with Password',
        'പാസ്‌വേഡ് ഉപയോഗിച്ച് ലോഗിൻ',
        'கடவுச்சொல் மூலம் உள்நுழை',
        'पासवर्ड से साइन इन करें',
      );
  String get sendSignupOtpBtn => _pick(
        'Send 6-Digit Email OTP',
        '6-അക്ക ഇമെയിൽ OTP അയയ്ക്കുക',
        '6-இலக்க மின்னஞ்சல் OTP அனுப்பு',
        '6-अंकों का ईमेल OTP भेजें',
      );
  String get verifyCreateAccount => _pick(
        'Verify OTP & Create Account',
        'OTP സ്ഥിരീകരിച്ച് അക്കൗണ്ട് തുറക്കുക',
        'OTP சரிபார்த்து கணக்கைத் தொடங்கு',
        'OTP सत्यापित करें और खाता बनाएं',
      );
  String get updatePassword => _pick(
        'Update Password',
        'പാസ്‌വേഡ് മാറ്റുക',
        'கடவுச்சொல்லை புதுப்பி',
        'पासवर्ड बदलें',
      );
  String get sendResetOtp => _pick(
        'Send Reset OTP',
        'റീസെറ്റ് OTP അയയ്ക്കുക',
        'மீட்டமை OTP அனுப்பு',
        'रीसेट OTP भेजें',
      );
  String get forgotPassword => _pick(
        'Forgot Password?',
        'പാസ്‌വേഡ് മറന്നോ?',
        'கடவுச்சொல் மறந்ததா?',
        'पासवर्ड भूल गए?',
      );

  // Language onboarding screen
  String get chooseDefaultLanguage => _pick(
        'Choose Your Default Language',
        'നിങ്ങളുടെ ഭാഷ തിരഞ്ഞെടുക്കുക',
        'உங்கள் இயல்புநிலை மொழியைத் தேர்ந்தெடுக்கவும்',
        'अपनी मुख्य भाषा चुनें',
      );
  String get chooseLanguageSub => _pick(
        'You can switch between English and local languages anytime from the top corner.',
        'മുകളിലെ ബട്ടണിൽ നിന്ന് എപ്പോൾ വേണമെങ്കിലും ഭാഷ മാറ്റാം.',
        'மேலே உள்ள பட்டனிலிருந்து எப்போது வேண்டுமானாலும் மொழியை மாற்றலாம்.',
        'आप ऊपर दिए गए बटन से कभी भी भाषा बदल सकते हैं।',
      );
  String get continueText => _pick('Continue', 'തുടരുക', 'தொடரவும்', 'आगे बढ़ें');
  String get languageLabel => _pick('Language', 'ഭാഷ', 'மொழி', 'भाषा');

  // Bottom nav tabs
  String get tabLedger => _pick('Ledger', 'കണക്ക്', 'கணக்கு', 'खाता');
  String get tabInvoices => _pick('Invoices', 'ബില്ലുകൾ', 'பில்கள்', 'बिल');
  String get tabActivity => _pick('Activity', 'ഇടപാടുകൾ', 'நடவடிக்கை', 'लेनदेन');
  String get tabSettings => _pick('Settings', 'സെറ്റിംഗ്സ്', 'அமைப்புகள்', 'सेटिंग्स');

  // Home Dashboard
  String get receivableCustomers => _pick(
        'RECEIVABLE (CUSTOMERS)',
        'ലഭിക്കാനുള്ളത് (ഉപഭോക്താക്കൾ)',
        'வரவேண்டியது (வாடிக்கையாளர்கள்)',
        'लेना बाकी (ग्राहक)',
      );
  String get payableVendors => _pick(
        'PAYABLE (VENDORS)',
        'കൊടുക്കാനുള്ളത് (വിതരണക്കാർ)',
        'செலுத்தவேண்டியது (விற்பனையாளர்கள்)',
        'देना बाकी (विक्रेता)',
      );
  String get weekly => _pick('Weekly', 'ആഴ്ച', 'வாரம்', 'साप्ताहिक');
  String get monthly => _pick('Monthly', 'മാസം', 'மாதம்', 'मासिक');
  String get allTime => _pick('All Time', 'ആകെ', 'முழுவதும்', 'कुल');
  String get allTimePrefix => _pick('All-Time', 'ആകെ', 'மொத்தம்', 'कुल');
  String get stockBillsCaps => _pick(
        'STOCK BILLS',
        'സ്റ്റോക്ക് ബില്ലുകൾ',
        'சரக்கு பில்கள்',
        'स्टॉक बिल',
      );
  String get creditGivenCaps => _pick(
        'CREDIT GIVEN',
        'നൽകിയ ക്രെഡിറ്റ്',
        'வழங்கிய கடன்',
        'दिया गया उधार',
      );
  String get paidVendorCaps => _pick(
        'PAID VENDOR',
        'നൽകിയ തുക',
        'விற்பனையாளருக்கு செலுத்தியது',
        'विक्रेता को दिया',
      );
  String get collectedCaps => _pick(
        'COLLECTED',
        'ലഭിച്ച തുക',
        'வசூலித்தது',
        'प्राप्त हुआ',
      );
  String get balanceChangeCaps => _pick(
        'BALANCE CHANGE',
        'ബാലൻസ് മാറ്റം',
        'நிலுவை மாற்றம்',
        'बैलेंस बदलाव',
      );
  String get dirAdded => _pick('↑ Added', '↑ കൂടി', '↑ கூடியது', '↑ बढ़ा');
  String get dirCleared => _pick('↓ Cleared', '↓ കുറഞ്ഞു', '↓ குறைந்தது', '↓ घटा');
  String get dirNoChange => _pick('No change', 'മാറ്റമില്ല', 'மாற்றமில்லை', 'कोई बदलाव नहीं');
  String get openHistoricalMatrix => _pick(
        'Open Historical Matrix →',
        'ചരിത്ര കണക്ക് പട്ടിക →',
        'வரலாற்று அட்டவணை →',
        'ऐतिहासिक तालिका खोलें →',
      );
  String get historicalMatrix => _pick(
        'Historical Matrix',
        'കണക്ക് പട്ടിക',
        'கணக்கு அட்டவணை',
        'हिसाब तालिका',
      );
  String customersCount(int n) => _pick(
        'Customers ($n)',
        'ഉപഭോക്താക്കൾ ($n)',
        'வாடிக்கையாளர்கள் ($n)',
        'ग्राहक ($n)',
      );
  String vendorsCount(int n) => _pick(
        'Vendors ($n)',
        'വിതരണക്കാർ ($n)',
        'விற்பனையாளர்கள் ($n)',
        'विक्रेता ($n)',
      );
  String get filterAll => _pick('All', 'എല്ലാം', 'அனைத்தும்', 'सभी');
  String get filterDue => _pick('Due', 'ബാക്കി', 'பாக்கி', 'बाकी');
  String get filterToPay => _pick('To Pay', 'നൽകാനുള്ളത്', 'செலுத்த', 'देना है');
  String get filterSettled => _pick('Settled', 'തീർന്നു', 'முடிந்தது', 'चुक्ता');
  String get addVendorShort => _pick('+ Vendor', '+ വിതരണക്കാർ', '+ விற்பனையாளர்', '+ विक्रेता');
  String get addCustomerShort => _pick('+ Customer', '+ ഉപഭോക്താവ്', '+ வாடிக்கையாளர்', '+ ग्राहक');
  String searchHint(bool vend) => vend
      ? _pick(
          'Search vendor name or phone...',
          'വിതരണക്കാരന്റെ പേര് അല്ലെങ്കിൽ ഫോൺ...',
          'விற்பனையாளர் பெயர் அல்லது எண்...',
          'विक्रेता का नाम या फ़ोन खोजें...',
        )
      : _pick(
          'Search customer name or phone...',
          'ഉപഭോക്താവിന്റെ പേര് അല്ലെങ്കിൽ ഫോൺ...',
          'வாடிக்கையாளர் பெயர் அல்லது எண்...',
          'ग्राहक का नाम या फ़ोन खोजें...',
        );
  String noMatchingParties(bool vend) => vend
      ? _pick(
          'No matching vendors',
          'വിതരണക്കാരെ കണ്ടെത്തിയില്ല',
          'விற்பனையாளர்கள் இல்லை',
          'कोई विक्रेता नहीं मिला',
        )
      : _pick(
          'No matching customers',
          'ഉപഭോക്താക്കളെ കണ്ടെത്തിയില്ല',
          'வாடிக்கையாளர்கள் இல்லை',
          'कोई ग्राहक नहीं मिला',
        );
  String tapToAdd(bool vend) => vend
      ? _pick(
          'Tap + Vendor to add one.',
          'ചേർക്കാൻ + വിതരണക്കാർ അമർത്തുക.',
          'சேர்க்க + விற்பனையாளர் அழுத்தவும்.',
          'जोड़ने के लिए + विक्रेता दबाएं।',
        )
      : _pick(
          'Tap + Customer to add one.',
          'ചേർക്കാൻ + ഉപഭോക്താവ് അമർത്തുക.',
          'சேர்க்க + வாடிக்கையாளர் அழுத்தவும்.',
          'जोड़ने के लिए + ग्राहक दबाएं।',
        );
  String get badgeToPay => _pick('To Pay', 'നൽകാൻ', 'செலுத்த', 'देना है');
  String get badgeAdvancePaid => _pick('Advance Paid', 'മുൻകൂർ', 'முன்பணம்', 'अग्रिम दिया');
  String get badgeToReceive => _pick('To Receive', 'ലഭിക്കാൻ', 'பெற', 'लेना है');
  String get badgeAdvance => _pick('Advance', 'മുൻകൂർ', 'முன்பணம்', 'अग्रिम');
  String get badgeSettled => _pick('Settled', 'തീർന്നു', 'முடிந்தது', 'चुक्ता');
  String get noEntriesYet => _pick(
        'No entries yet',
        'ഇടപാടുകൾ ഒന്നുമില്ല',
        'பதிவுகள் இல்லை',
        'अभी कोई प्रविष्टि नहीं',
      );
  String get billTag => _pick('Bill', 'ബിൽ', 'பில்', 'बिल');
  String get paidTag => _pick('Paid', 'നൽകി', 'செலுத்தியது', 'भुगतान');
  String get creditTag => _pick('Credit', 'ക്രെഡിറ്റ്', 'கடன்', 'क्रेडिट');
  String get creditGivenTag => _pick('Credit Given', 'നൽകിയ ക്രെഡിറ്റ്', 'வழங்கிய கடன்', 'दिया क्रेडिट');
  String get paymentTag => _pick('Payment', 'പേയ്മെന്റ്', 'பணம்', 'भुगतान');
  String get stockBillTag => _pick('Stock Bill', 'സ്റ്റോക്ക് ബിൽ', 'சரக்கு பில்', 'स्टॉक बिल');
  String get paidVendorTag => _pick('Paid Vendor', 'നൽകിയ തുക', 'விற்பனையாளருக்கு செலுத்தியது', 'विक्रेता भुगतान');
  String get paymentReceivedTag => _pick('Payment Received', 'ലഭിച്ച തുക', 'பெற்ற பணம்', 'प्राप्त भुगतान');

  // Notifications Sheet
  String dueAlertsTitle(int n) => _pick(
        'Due & Salary-Day Alerts ($n)',
        'അറിയിപ്പുകൾ ($n)',
        'நிலுவை அறிவிப்புகள் ($n)',
        'बकाया अलर्ट ($n)',
      );
  String get allDueOnTrack => _pick(
        'All due schedules are on track',
        'എല്ലാ കണക്കുകളും കൃത്യമാണ്',
        'அனைத்து நிலுவைகளும் சரியாக உள்ளன',
        'सभी बकाया समय पर हैं',
      );
  String get openLedger => _pick('Open Ledger', 'കണക്ക് തുറക്കുക', 'கணக்கைத் திற', 'खाता खोलें');
  String get remindFree => _pick('Remind (₹0)', 'ഓർമ്മിപ്പിക്കുക (₹0)', 'நினைவூட்டு (₹0)', 'रिमाइंडर (₹0)');
  String get shareText => _pick('Share', 'പങ്കിടുക', 'பகிர்', 'शेयर');

  // Activity Tab
  String get shopActivity => _pick('Shop Activity', 'കടയിലെ ഇടപാടുകൾ', 'கடை செயல்பாடு', 'दुकान गतिविधि');
  String get allParties => _pick('All Parties', 'എല്ലാവരും', 'அனைவரும்', 'सभी');
  String get customersOnly => _pick('Customers', 'ഉപഭോക്താക്കள்', 'வாடிக்கையாளர்கள்', 'ग्राहक');
  String get vendorsOnly => _pick('Vendors', 'വിതരണക്കാർ', 'விற்பனையாளர்கள்', 'विक्रेता');
  String get creditBillsCaps => _pick('CREDIT / BILLS', 'ക്രെഡിറ്റ് / ബില്ലുകൾ', 'கடன் / பில்கள்', 'क्रेडिट / बिल');
  String get paymentsCaps => _pick('PAYMENTS', 'പേയ്മെന്റുകൾ', 'பணம்', 'भुगतान');
  String get noMatchingEntries => _pick(
        'No matching entries in this period.',
        'ഈ കാലയളവിൽ ഇടപാടുകളില്ല.',
        'இந்த காலத்தில் பதிவுகள் இல்லை.',
        'इस अवधि में कोई प्रविष्टि नहीं है।',
      );

  // Invoices & UPI
  String get invoiceAndQrTitle => _pick(
        'Invoice & Pay QR',
        'ബിൽ & UPI ക്യുആർ',
        'பில் & UPI QR',
        'बिल और UPI QR',
      );
  String get invoiceSub => _pick(
        'Calendar month, due cycle, or all unpaid (FIFO)',
        'മാസ ബിൽ, ഡ്യൂ സൈക്കിൾ, അല്ലെങ്കിൽ FIFO ബാക്കി',
        'மாத பில், தவணை, அல்லது FIFO பாக்கி',
        'मासिक बिल, ड्यू साइकल या FIFO बकाया',
      );
  String get modeMonth => _pick('Month', 'മാസം', 'மாதம்', 'माह');
  String get modeDueCycle => _pick('Due Cycle', 'ഡ്യൂ സൈക്കിൾ', 'தவணை', 'ड्यू साइकल');
  String get modeFifoUnpaid => _pick('Unpaid (FIFO)', 'ബാക്കി (FIFO)', 'பாக்கி (FIFO)', 'बकाया (FIFO)');
  String get customerOrVendor => _pick('Customer / Vendor', 'ഉപഭോക്താവ് / വിതരണക്കാരൻ', 'வாடிக்கையாளர் / விற்பனையாளர்', 'ग्राहक / विक्रेता');
  String get monthLabel => _pick('Month', 'മാസം', 'மாதம்', 'माह');
  String get cutoffDate => _pick('Cut-off Date', 'അവസാന തീയതി', 'இறுதி தேதி', 'कट-ऑफ तारीख');
  String get supplierVendorCaps => _pick('SUPPLIER / VENDOR', 'വിതരണക്കാരൻ', 'விற்பனையாளர்', 'विक्रेता');
  String get billedToCaps => _pick('BILLED TO', 'ബിൽ ചെയ്തത്', 'பில் பெற்றவர்', 'बिल प्राप्तकर्ता');
  String get openingBalanceCaps => _pick('OPENING BALANCE', 'ആരംഭ ബാക്കി', 'தொடக்க இருப்பு', 'शुरुआती बकाया');
  String get unpaidBillsCaps => _pick('UNPAID BILLS', 'തീർപ്പാക്കാനുള്ള ബിൽ', 'பாக்கி பில்கள்', 'बकाया बिल');
  String get closingPayableCaps => _pick('CLOSING PAYABLE', 'നൽകാനുള്ള ബാക്കി', 'செலுத்த வேண்டியது', 'देना बाकी');
  String get closingDueCaps => _pick('CLOSING DUE', 'ആകെ ബാക്കി', 'மொத்த பாக்கி', 'कुल बकाया');
  String get whatsappBtn => _pick('WhatsApp', 'വാട്സ്ആപ്പ്', 'வாட்ஸ்அப்', 'व्हाट्सऐप');
  String get shareImageBtn => _pick('Share Image', 'ചിത്രം അയയ്ക്കുക', 'படமாக பகிர்', 'इमेज शेयर करें');
  String get copyTextBtn => _pick('Copy Text', 'പകർത്തുക', 'நகலெடு', 'टेक्स्ट कॉपी करें');
  String get openUpiAppBtn => _pick('Open UPI App', 'UPI ആപ്പ് തുറക്കുക', 'UPI செயலி திற', 'UPI ऐप खोलें');
  String get messageLangLabel => _pick('Message Language', 'സന്ദേശ ഭാഷ', 'செய்தி மொழி', 'संदेश भाषा');
  String get localOption => _pick('Local', 'പ്രാദേശികം', 'தமிழ்/உள்ளூர்', 'स्थानीय');
  String get englishOption => 'English';

  // Modals & Customer Ledger
  String get addVendorTitle => _pick('Add Vendor', 'വിതരണക്കാരനെ ചേർക്കുക', 'விற்பனையாளர் சேர்', 'विक्रेता जोड़ें');
  String get addCustomerTitle => _pick('Add Customer', 'ഉപഭോക്താവിനെ ചേർക്കുക', 'வாடிக்கையாளர் சேர்', 'ग्राहक जोड़ें');
  String get saveChanges => _pick('Save Changes', 'മാറ്റങ്ങൾ സേവ് ചെയ്യുക', 'மாற்றங்களை சேமி', 'बदलाव सहेजें');
  String get saveStockBill => _pick('Save Stock Bill', 'സ്റ്റോക്ക് ബിൽ സേവ്', 'சரக்கு பில் சேமி', 'स्टॉक बिल सहेजें');
  String get saveCredit => _pick('Save Credit', 'ക്രെഡിറ്റ് സേവ്', 'கடன் சேமி', 'क्रेडिट सहेजें');
  String get saveVendorPayment => _pick('Save Vendor Payment', 'പേയ്മെന്റ് സേവ്', 'பணம் செலுத்தல் சேமி', 'विक्रेता भुगतान सहेजें');
  String get savePayment => _pick('Save Payment', 'പേയ്മെന്റ് സേവ്', 'பணம் சேமி', 'भुगतान सहेजें');
  String get updateEntry => _pick('Update Entry', 'പുതുക്കുക', 'புதுப்பி', 'अपडेट करें');
  String get deleteEntry => _pick('Delete Entry', 'നീക്കം ചെയ്യുക', 'நீக்கு', 'हटाएं');
  String get savingText => _pick('Saving...', 'സേവ് ചെയ്യുന്നു...', 'சேமிக்கிறது...', 'सहेजा जा रहा है...');
  String get whatsappReminderTitle => _pick('WhatsApp Reminder', 'വാട്സ്ആപ്പ് ഓർമ്മപ്പെടുത്തൽ', 'வாட்ஸ்அப் நினைவூட்டல்', 'व्हाट्सऐप रिमाइंडर');
  String get sendOnWhatsapp => _pick('Send on WhatsApp', 'വാട്സ്ആപ്പിൽ അയയ്ക്കുക', 'வாட்ஸ்அப்பில் அனுப்பு', 'व्हाट्सऐप पर भेजें');
  String get transactions => _pick('Transactions', 'ഇടപാടുകൾ', 'பரிவர்த்தனைகள்', 'लेनदेन');

  // Settings Tab
  String get shopUpiSettings => _pick(
        'Shop & UPI Settings',
        'കട & UPI സെറ്റിംഗ്സ്',
        'கடை & UPI அமைப்புகள்',
        'दुकान और UPI सेटिंग्स',
      );
  String get merchantProfile => _pick('Merchant Profile', 'വ്യാപാര വിവരങ്ങൾ', 'வணிகர் விவரம்', 'व्यापारी प्रोफ़ाइल');
  String get shopBusinessName => _pick('Shop / Business Name', 'കടയുടെ പേര്', 'கடை / வணிக பெயர்', 'दुकान का नाम');
  String get shopPhoneNumber => _pick('Shop Phone Number', 'കടയിലെ ഫോൺ നമ്പർ', 'கடை தொலைபேசி எண்', 'दुकान का फ़ोन नंबर');
  String get merchantUpiVpa => _pick('Merchant UPI ID (VPA)', 'വ്യാപാര UPI ഐഡി', 'வணிகர் UPI ஐடி', 'व्यापारी UPI आईडी');
  String get saveShopSettings => _pick('Save Shop Settings', 'സെറ്റിംഗ്സ് സേവ് ചെയ്യുക', 'அமைப்புகளை சேமி', 'सेटिंग्स सहेजें');
  String get staticShopQr => _pick('Static Shop Payment QR', 'കടയിലെ പേയ്മെന്റ് QR', 'கடை கட்டண QR', 'दुकान पेमेंट QR');
  String get copyUpiId => _pick('Copy UPI ID', 'UPI ഐഡി പകർത്തുക', 'UPI ஐடி நகலெடு', 'UPI आईडी कॉपी करें');
  String get appearance => _pick('Appearance', 'തീം', 'தோற்றம்', 'थीम');
  String get themeSystem => _pick('System', 'സിസ്റ്റം', 'சிஸ்டம்', 'सिस्टम');
  String get themeLight => _pick('Light', 'ലൈറ്റ്', 'ஒளி', 'लाइट');
  String get themeDark => _pick('Dark', 'ഡാർക്ക്', 'இருள்', 'डार्क');
  String get exportDataTitle => _pick('Export Data', 'ഡാറ്റ എക്സ്പോർട്ട്', 'தரவு ஏற்றுமதி', 'डेटा एक्सपोर्ट');
  String get exportDataBtn => _pick('Export Data', 'എക്സ്പോർട്ട്', 'ஏற்றுமதி', 'डेटा एक्सपोर्ट');
  String get accountBtn => _pick('Account', 'അക്കൗണ്ട്', 'கணக்கு', 'अकाउंट');
  String get signOut => _pick('Sign Out', 'സൈൻ ഔട്ട്', 'வெளியேறு', 'साइन आउट');
}
