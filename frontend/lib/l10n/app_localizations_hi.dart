// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get language => 'भाषा';

  @override
  String get appLanguage => 'ऐप की भाषा';

  @override
  String get appLanguageHeading => 'अपनी भाषा में बात करें';

  @override
  String get appLanguageSubtitle =>
      'Amour अंग्रेज़ी, तमिल, मलयालम और हिन्दी में उपलब्ध है।';

  @override
  String get deviceLanguage => 'फ़ोन की भाषा';

  @override
  String get deviceLanguageSubtitle => 'अपने फ़ोन की सेटिंग के अनुसार';

  @override
  String switchLanguageTitle(String language) {
    return 'भाषा $language में बदलें?';
  }

  @override
  String get switchToDeviceLanguageTitle => 'फ़ोन की भाषा इस्तेमाल करें?';

  @override
  String get switchLanguageMessage =>
      'मेन्यू, बटन और संदेश तुरंत बदल जाएँगे। आप कभी भी वापस बदल सकते हैं।';

  @override
  String get switchLanguage => 'बदलें';

  @override
  String addedSpokenLanguage(String language) {
    return '$language को ‘मेरी भाषाएँ’ में जोड़ा गया';
  }

  @override
  String get languagesISpeak => 'मेरी भाषाएँ';

  @override
  String get languagesEditTitle => 'आप कौन-कौन सी भाषाएँ बोलते हैं?';

  @override
  String get languagesEditSubtitle =>
      'हम आपको ऐसे और लोग दिखाएँगे जिनसे आप दिल खोलकर बात कर सकें।';

  @override
  String speaks(String languages) {
    return 'भाषाएँ: $languages';
  }

  @override
  String selectedCount(int count) {
    return '$count चुनी गईं';
  }

  @override
  String get appTagline => 'सार्थक रिश्ते, सोच-समझकर बनाए गए।';

  @override
  String get welcomeTitle => 'अपना हमसफ़र खोजें';

  @override
  String get welcomeSubtitle =>
      'उस समुदाय से जुड़ें जो इरादे के साथ डेट करता है।';

  @override
  String get createAccount => 'खाता बनाएँ';

  @override
  String get signIn => 'साइन इन करें';

  @override
  String get termsNotice =>
      'आगे बढ़कर आप हमारी शर्तों और गोपनीयता नीति से सहमत होते हैं।';

  @override
  String get signInTitle => 'फिर से स्वागत है';

  @override
  String get signInSubtitle => 'जारी रखने के लिए अपने ईमेल से साइन इन करें।';

  @override
  String get email => 'ईमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get passwordHint => 'कम से कम 8 अक्षर';

  @override
  String get errEmail => 'सही ईमेल पता दर्ज करें';

  @override
  String get errPassword => 'पासवर्ड कम से कम 8 अक्षरों का होना चाहिए';

  @override
  String get forgotPassword => 'पासवर्ड भूल गए?';

  @override
  String get resetComingSoon => 'पासवर्ड रीसेट जल्द आ रहा है';

  @override
  String get newToAmour => 'Amour पर नए हैं?';

  @override
  String get createTitle => 'अपना खाता बनाएँ';

  @override
  String get createSubtitle => 'बस कुछ जानकारी और आप तैयार हैं।';

  @override
  String get fullName => 'पूरा नाम';

  @override
  String get nameHint => 'आपका नाम';

  @override
  String get confirmPassword => 'पासवर्ड की पुष्टि करें';

  @override
  String get confirmPasswordHint => 'पासवर्ड दोबारा दर्ज करें';

  @override
  String get errName => 'अपना नाम दर्ज करें';

  @override
  String get errPasswordMismatch => 'पासवर्ड मेल नहीं खाते';

  @override
  String get errNetwork =>
      'अभी Amour से कनेक्ट नहीं हो पा रहा है। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get errServer => 'कुछ गलत हो गया। कृपया फिर से कोशिश करें।';

  @override
  String get maintenanceTitle => 'हम जल्द वापस आएँगे';

  @override
  String get maintenanceBody =>
      'Amour का एक छोटा-सा अपग्रेड हो रहा है। आपके मैच और मैसेज सुरक्षित हैं — कुछ मिनट में फिर देखें।';

  @override
  String maintenanceUntil(String time) {
    return 'लगभग $time तक वापस';
  }

  @override
  String get checkAgain => 'फिर से जाँचें';

  @override
  String get stillMaintenance => 'अभी भी काम चल रहा है — हम जल्दी करेंगे';

  @override
  String get updateTitle => 'अपडेट करने का समय';

  @override
  String get updateBody =>
      'Amour का यह वर्ज़न अब सपोर्ट नहीं होता। मैच करते रहने के लिए अपडेट करें — बस एक मिनट लगेगा।';

  @override
  String get updateNow => 'अभी अपडेट करें';

  @override
  String versionInfo(String current, String latest) {
    return 'आपके पास $current · नया $latest';
  }

  @override
  String get updateOpenFailed =>
      'स्टोर नहीं खुल सका — अपने ऐप स्टोर में Amour खोजें';

  @override
  String get softUpdateTitle => 'Amour का नया वर्ज़न आ गया है';

  @override
  String get softUpdateBody => 'नए फ़ीचर और सुधारों के लिए अपडेट करें।';

  @override
  String gameInviteTitle(String name) {
    return '$name Truth or Dare खेलना चाहते हैं';
  }

  @override
  String get gameInviteBody =>
      'अभी जुड़ें और बारी-बारी खेलें — आप दोनों अपने-अपने फ़ोन पर खेलेंगे।';

  @override
  String get join => 'जुड़ें';

  @override
  String gameInviteDeclined(String name) {
    return 'हम $name को बता देंगे कि आप अभी नहीं खेल सकते';
  }

  @override
  String get offlineTitle => 'आप ऑफ़लाइन हैं';

  @override
  String get offlineBody =>
      'अपना Wi-Fi या मोबाइल डेटा जाँचें। ऑनलाइन आते ही Amour वहीं से शुरू करेगा जहाँ आपने छोड़ा था।';

  @override
  String get offlineTipData => 'Wi-Fi या मोबाइल डेटा चालू करें';

  @override
  String get offlineTipAirplane => 'पक्का करें कि एयरप्लेन मोड बंद है';

  @override
  String get serverErrorTitle => 'Amour तक नहीं पहुँच पा रहे';

  @override
  String get serverErrorBody =>
      'हमारे सर्वर थोड़ा आराम कर रहे हैं। आपके मैच और मैसेज सुरक्षित हैं — थोड़ी देर में फिर कोशिश करें।';

  @override
  String get tryAgain => 'फिर कोशिश करें';

  @override
  String get stillOffline => 'अभी भी ऑफ़लाइन — अपना कनेक्शन जाँचें';

  @override
  String get stillServerDown =>
      'अभी भी कनेक्ट नहीं हो पा रहा — थोड़ी देर में कोशिश करें';

  @override
  String get backOnline => 'आप फिर से ऑनलाइन हैं';

  @override
  String get verifyEmailTitle => 'अपना ईमेल देखें';

  @override
  String verifyEmailSubtitle(String email) {
    return 'हमने $email पर 6 अंकों का कोड भेजा है। यह आप ही हैं, इसकी पुष्टि के लिए उसे नीचे डालें।';
  }

  @override
  String get verifyEmailButton => 'ईमेल वेरिफ़ाई करें';

  @override
  String get resendCode => 'कोड दोबारा भेजें';

  @override
  String resendCodeIn(int seconds) {
    return '$seconds सेकंड में दोबारा भेजें';
  }

  @override
  String codeResent(String email) {
    return '$email पर नया कोड भेजा गया';
  }

  @override
  String get errCode => '6 अंकों का कोड डालें';

  @override
  String get emailVerifiedToast => 'ईमेल वेरिफ़ाई हो गया';

  @override
  String get checkSpam => 'नहीं मिला? अपना स्पैम या प्रमोशन फ़ोल्डर देखें।';

  @override
  String get forgotTitle => 'पासवर्ड भूल गए?';

  @override
  String get forgotSubtitle =>
      'जिस ईमेल से आपने साइन अप किया था, उसे डालें — हम रीसेट करने का लिंक भेजेंगे।';

  @override
  String get sendResetLink => 'रीसेट लिंक भेजें';

  @override
  String get resetSentTitle => 'अपना इनबॉक्स देखें';

  @override
  String resetSentSubtitle(String email) {
    return 'अगर $email का अकाउंट है, तो हमने पासवर्ड रीसेट करने का लिंक भेज दिया है। यह 1 घंटे तक मान्य है।';
  }

  @override
  String get resendLink => 'लिंक दोबारा भेजें';

  @override
  String get resetLinkResent => 'रीसेट लिंक दोबारा भेजा गया';

  @override
  String get backToSignIn => 'साइन इन पर वापस जाएँ';

  @override
  String get rememberedPassword => 'याद आ गया?';

  @override
  String get resetTitle => 'नया पासवर्ड चुनें';

  @override
  String get resetSubtitle =>
      'कम से कम 8 अक्षर, बड़े और छोटे अक्षर और एक अंक के साथ।';

  @override
  String get newPassword => 'नया पासवर्ड';

  @override
  String get updatePassword => 'पासवर्ड अपडेट करें';

  @override
  String get passwordUpdatedToast =>
      'पासवर्ड अपडेट हो गया — नए पासवर्ड से साइन इन करें';

  @override
  String get linkExpired => 'लिंक की समय-सीमा खत्म?';

  @override
  String get requestNewLink => 'नया लिंक माँगें';

  @override
  String get location => 'लोकेशन';

  @override
  String get locationOn => 'चालू';

  @override
  String get locationOff => 'बंद';

  @override
  String get locationTitle => 'आस-पास के लोगों को खोजें';

  @override
  String get locationBody =>
      'Amour आपकी लोकेशन से आपको आस-पास के लोग और उनकी दूरी दिखाता है।';

  @override
  String get locationTipApprox =>
      'सिर्फ़ आपका अनुमानित इलाका — कभी भी आपका सटीक पता नहीं';

  @override
  String get locationTipHidden =>
      'दूसरों को सिर्फ़ “3 किमी दूर” जैसी दूरी दिखती है';

  @override
  String get locationTipInUse => 'सिर्फ़ तब, जब आप Amour इस्तेमाल कर रहे हों';

  @override
  String get locationAllow => 'लोकेशन की अनुमति दें';

  @override
  String get locationBlockedTitle => 'लोकेशन एक्सेस बंद है';

  @override
  String get locationBlockedBody =>
      'आस-पास के लोगों को देखने के लिए डिवाइस सेटिंग्स में Amour के लिए लोकेशन चालू करें। हम वहीं से शुरू करेंगे जहाँ आपने छोड़ा था।';

  @override
  String get locationServiceOffTitle => 'लोकेशन बंद है';

  @override
  String get locationServiceOffBody =>
      'आपके डिवाइस की लोकेशन सेवाएँ बंद हैं। आस-पास के लोगों को देखने के लिए इन्हें चालू करें।';

  @override
  String get locationStepOpen => 'सेटिंग्स › Amour खोलें';

  @override
  String get locationStepAllow => '“ऐप इस्तेमाल करते समय” लोकेशन की अनुमति दें';

  @override
  String get locationStepServices => 'लोकेशन सेवाएँ चालू करें';

  @override
  String get locationStepReturn => 'जारी रखने के लिए यहाँ वापस आएँ';

  @override
  String get locationOnTitle => 'लोकेशन चालू है';

  @override
  String get locationOnBody =>
      'Amour आस-पास के लोगों को दिखाने के लिए आपके अनुमानित इलाके का इस्तेमाल करता है। आप इसे कभी भी डिवाइस सेटिंग्स में बदल सकते हैं।';

  @override
  String get locationBanner =>
      'आस-पास के लोगों को देखने के लिए लोकेशन चालू करें';

  @override
  String get turnOn => 'चालू करें';

  @override
  String get locationDeniedToast =>
      'आस-पास के लोगों को दिखाने के लिए लोकेशन ज़रूरी है।';

  @override
  String get locationEnabledToast => 'लोकेशन चालू — आस-पास के लोग दिखा रहे हैं';

  @override
  String get done => 'हो गया';

  @override
  String get deleteWhyTitle => 'आप क्यों जा रहे हैं?';

  @override
  String get deleteWhySubtitle =>
      'आपका जवाब Amour को बेहतर बनाने में मदद करता है। यह वैकल्पिक है।';

  @override
  String get deleteReasonMetSomeone => 'मुझे कोई मिल गया';

  @override
  String get deleteReasonBreak => 'मुझे ब्रेक चाहिए';

  @override
  String get deleteReasonNoMatches => 'पर्याप्त मैच नहीं मिल रहे';

  @override
  String get deleteReasonBadExperience => 'मेरा अनुभव बुरा रहा';

  @override
  String get deleteReasonPrivacy => 'प्राइवेसी की चिंता';

  @override
  String get deleteReasonOther => 'कुछ और';

  @override
  String get deleteDetailsLabel => 'कुछ और? (वैकल्पिक)';

  @override
  String get deleteDetailsHint => 'हमें और बताएँ';

  @override
  String get continueLabel => 'जारी रखें';

  @override
  String get deleteConfirmTitle => 'अपना अकाउंट डिलीट करें?';

  @override
  String get deleteConfirmSubtitle =>
      'यह स्थायी है और वापस नहीं हो सकता। आप खो देंगे:';

  @override
  String get deleteLoseMatches => 'आपके मैच और बातचीत';

  @override
  String get deleteLoseProfile => 'आपकी प्रोफ़ाइल, फ़ोटो और वॉइस प्रॉम्प्ट';

  @override
  String get deleteLosePerks => 'बचे हुए SuperCrush और Boost';

  @override
  String get deletePasswordHint => 'पुष्टि के लिए अपना पासवर्ड डालें';

  @override
  String get deleteForever => 'मेरा अकाउंट डिलीट करें';

  @override
  String get accountDeletedToast => 'आपका अकाउंट डिलीट कर दिया गया';

  @override
  String get errPasswordIncorrect => 'यह पासवर्ड सही नहीं है';

  @override
  String get viewProfile => 'प्रोफ़ाइल देखें';

  @override
  String unmatchName(String name) {
    return '$name को अनमैच करें';
  }

  @override
  String unmatchTitle(String name) {
    return '$name को अनमैच करें?';
  }

  @override
  String get unmatchMessage =>
      'आप दोनों एक-दूसरे के मैच से हट जाएँगे और यह चैट मिट जाएगी। इसे वापस नहीं किया जा सकता।';

  @override
  String get unmatch => 'अनमैच';

  @override
  String unmatchedToast(String name) {
    return 'आपने $name को अनमैच किया';
  }

  @override
  String alsoBlockTitle(String name) {
    return '$name को ब्लॉक भी करें?';
  }

  @override
  String get alsoBlockMessage =>
      'रिपोर्ट करने के लिए धन्यवाद। ब्लॉक करने पर वे आपकी प्रोफ़ाइल नहीं देख पाएँगे और आपको दोबारा मैसेज नहीं कर पाएँगे।';

  @override
  String get notNow => 'अभी नहीं';

  @override
  String get notifications => 'सूचनाएँ';

  @override
  String get notificationsSpecial => 'ख़ास';

  @override
  String get notificationsActivity => 'गतिविधि';

  @override
  String get markAllRead => 'सभी को पढ़ा हुआ मार्क करें';

  @override
  String get notificationsEmptyTitle => 'आपने सब देख लिया';

  @override
  String get notificationsEmptyMessage => 'नए लाइक, मैच और मैसेज यहाँ दिखेंगे।';

  @override
  String agreeTerms(String terms, String privacy) {
    return 'मैं $terms और $privacy से सहमत हूँ';
  }

  @override
  String get terms => 'शर्तों';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get accountCreated => 'खाता बन गया — चलिए आपकी प्रोफ़ाइल सेट करें';

  @override
  String get haveAccount => 'पहले से खाता है?';

  @override
  String get tabDiscover => 'खोजें';

  @override
  String get tabMatches => 'मैच';

  @override
  String get tabChats => 'चैट';

  @override
  String get tabProfile => 'प्रोफ़ाइल';

  @override
  String get saved => 'सेव किए गए';

  @override
  String get preferences => 'पसंद';

  @override
  String get caughtUpTitle => 'अभी के लिए बस इतना ही';

  @override
  String get caughtUpMessage =>
      'आस-पास के नए लोगों के लिए जल्द फिर देखें, या अपनी पसंद का दायरा बढ़ाएँ।';

  @override
  String get editPreferences => 'पसंद बदलें';

  @override
  String superCrushSent(String name, int count) {
    return '$name को SuperCrush भेजा गया · $count बचे';
  }

  @override
  String get rewind => 'वापस लें';

  @override
  String get pass => 'छोड़ें';

  @override
  String get like => 'पसंद';

  @override
  String kmAway(int km) {
    return '$km कि.मी. दूर';
  }

  @override
  String get stampLike => 'पसंद';

  @override
  String get stampNope => 'नहीं';

  @override
  String percentMatch(int percent) {
    return '$percent% मैच';
  }

  @override
  String get ringMatch => 'मैच';

  @override
  String get verify => 'सत्यापित करें';

  @override
  String get whyYouMatch => 'आपका मैच क्यों है';

  @override
  String matchLabelWith(String label, String name) {
    return '$name के साथ $label';
  }

  @override
  String get matchExceptional => 'बेहतरीन मैच';

  @override
  String get matchGreat => 'शानदार मैच';

  @override
  String get matchGood => 'अच्छा मैच';

  @override
  String get matchWorthALook => 'एक नज़र डालें';

  @override
  String get matchNoReasons =>
      'बेहतर सुझावों के लिए अपनी प्रोफ़ाइल में रुचियाँ, भाषाएँ, रिश्ते के लक्ष्य और जीवनशैली जोड़ें।';

  @override
  String get picksGetSmarter =>
      'आप जितना पसंद करेंगे, छोड़ेंगे और सेव करेंगे, सुझाव उतने बेहतर होंगे।';

  @override
  String youAndName(String name) {
    return 'आप और $name';
  }

  @override
  String get saveProfile => 'प्रोफ़ाइल सेव करें';

  @override
  String get removeFromSaved => 'सेव से हटाएँ';

  @override
  String savedToast(String name) {
    return '$name को सेव किया · आपको ऐसे और लोग दिखेंगे';
  }

  @override
  String removedToast(String name) {
    return '$name को सेव से हटाया गया';
  }

  @override
  String listAnd(String first, String last) {
    return '$first और $last';
  }

  @override
  String reasonInterestsFew(String list) {
    return 'आप दोनों को $list पसंद है';
  }

  @override
  String get reasonInterestsFewDetail => 'पहली बातचीत शुरू करने का आसान तरीका।';

  @override
  String reasonInterestsMany(int count) {
    return '$count रुचियाँ एक जैसी';
  }

  @override
  String reasonInterestsManyDetail(String list) {
    return '$list आप दोनों की प्रोफ़ाइल पर हैं।';
  }

  @override
  String get reasonGoalsSame => 'रिश्ते के लक्ष्य एक जैसे';

  @override
  String reasonGoalsSameDetail(String goal) {
    return 'आप दोनों ढूँढ रहे हैं: $goal।';
  }

  @override
  String get reasonGoalsSimilar => 'मिलते-जुलते रिश्ते के लक्ष्य';

  @override
  String reasonGoalsSimilarDetail(String mine, String name, String theirs) {
    return 'आप: $mine · $name: $theirs।';
  }

  @override
  String reasonLanguages(String languages) {
    return 'आप दोनों $languages बोलते हैं';
  }

  @override
  String get reasonLanguagesDetail =>
      'उस भाषा में बात करें जिसमें आप सबसे सहज हैं।';

  @override
  String get reasonLifestyle => 'मिलती-जुलती जीवनशैली';

  @override
  String reasonLifestyleDetail(String topics) {
    return '$topics पर एक जैसे जवाब।';
  }

  @override
  String get reasonPreferences => 'आपकी पसंद के अनुसार';

  @override
  String reasonPreferencesDetail(String topics) {
    return '$topics के लिए आपकी पसंद से मेल खाता है।';
  }

  @override
  String reasonSameCity(String city) {
    return '$city में ही';
  }

  @override
  String reasonSameCityDetail(int km) {
    return '$km कि.मी. दूर — मिलना आसान।';
  }

  @override
  String get reasonNearby => 'पास में रहते हैं';

  @override
  String reasonNearbyDetail(int km, String city) {
    return '$city में, $km कि.मी. दूर।';
  }

  @override
  String get reasonTaste => 'आपके टाइप के';

  @override
  String reasonTasteDetail(String list) {
    return 'उन लोगों जैसे जिन्हें आपने पसंद किया और जिन्हें $list पसंद है।';
  }

  @override
  String get reasonVerified => 'सत्यापित प्रोफ़ाइल';

  @override
  String get reasonVerifiedDetail =>
      'फ़ोटो सत्यापित है — वे वही हैं जो वे कहते हैं।';

  @override
  String get topicKids => 'बच्चे';

  @override
  String get topicSmoking => 'धूम्रपान';

  @override
  String get topicSport => 'खेल';

  @override
  String get topicDrinking => 'शराब';

  @override
  String get topicFood => 'खान-पान';

  @override
  String get itsAMatch => 'मैच हो गया!';

  @override
  String likeEachOther(String name) {
    return 'आप और $name एक-दूसरे को पसंद करते हैं।';
  }

  @override
  String get sendMessage => 'मैसेज भेजें';

  @override
  String get keepDiscovering => 'खोजते रहें';

  @override
  String get newMatches => 'नए मैच';

  @override
  String get conversations => 'बातचीत';

  @override
  String get online => 'ऑनलाइन';

  @override
  String get recentlyActive => 'हाल ही में सक्रिय';

  @override
  String get message => 'मैसेज';

  @override
  String get betterThanHey => '“हाय” से बेहतर कुछ कहें';

  @override
  String get send => 'भेजें';

  @override
  String matchedWith(String name) {
    return '$name के साथ आपका मैच हुआ';
  }

  @override
  String get icebreakers => 'बातचीत शुरू करें';

  @override
  String get icebreakersSubtitle =>
      'जो आपमें एक जैसा है, वहीं से शुरू करें। भेजने से पहले बदलने के लिए किसी पर टैप करें।';

  @override
  String get moreIdeas => 'और सुझाव';

  @override
  String useIcebreaker(String text) {
    return 'यह इस्तेमाल करें: $text';
  }

  @override
  String icebreakerTaste(String name, String interest) {
    return '$name को $interest पसंद है';
  }

  @override
  String icebreakerTheirInterest(String name, String interest) {
    return '$name को $interest बहुत पसंद है';
  }

  @override
  String icebreakerJob(String name, String job) {
    return '$name $job हैं';
  }

  @override
  String icebreakerJobLine(String job) {
    return '$job होने में सबसे अच्छी बात क्या है?';
  }

  @override
  String icebreakerInterestFallback1(String interest) {
    return '$interest में आपकी दिलचस्पी कैसे हुई?';
  }

  @override
  String icebreakerInterestFallback2(String interest) {
    return '$interest में आपको सबसे ज़्यादा क्या पसंद है?';
  }

  @override
  String get resetPicksTitle => 'सुझाव रीसेट करें?';

  @override
  String get resetPicksMessage =>
      'Amour आपकी पसंद, छोड़े गए लोग और SuperCrush भूल जाएगा। सेव की गई प्रोफ़ाइल बनी रहेंगी।';

  @override
  String get reset => 'रीसेट करें';

  @override
  String get picksReset => 'आपके सुझाव रीसेट हो गए';

  @override
  String get savedProfiles => 'सेव की गई प्रोफ़ाइल';

  @override
  String get nothingSaved => 'अभी कुछ सेव नहीं किया';

  @override
  String get nothingSavedMessage =>
      'किसी प्रोफ़ाइल को यहाँ रखने के लिए बुकमार्क पर टैप करें। सेव करने से Amour को पता चलता है कि आपको किस तरह के लोग ज़्यादा दिखाने हैं।';

  @override
  String get yourPicks => 'आपके सुझाव';

  @override
  String get yourPicksBody =>
      'खोजें पेज आपकी प्रोफ़ाइल, आपकी पसंद और आप किसे पसंद करते, छोड़ते और सेव करते हैं, इसके आधार पर क्रम में लगता है।';

  @override
  String get liked => 'पसंद किए';

  @override
  String get skipped => 'छोड़े';

  @override
  String get drawnTo => 'आपको ये पसंद आते हैं';

  @override
  String get resetPicks => 'सुझाव रीसेट करें';

  @override
  String get settings => 'सेटिंग';

  @override
  String get sectionAccount => 'खाता';

  @override
  String get sectionDiscovery => 'खोज';

  @override
  String get sectionPrivacy => 'गोपनीयता और सुरक्षा';

  @override
  String get sectionNotifications => 'सूचनाएँ';

  @override
  String get sectionGeneral => 'सामान्य';

  @override
  String get hapticFeedback => 'हैप्टिक फ़ीडबैक';

  @override
  String get sectionSupport => 'सहायता';

  @override
  String get personalDetails => 'निजी जानकारी';

  @override
  String get emailAndPhone => 'ईमेल और फ़ोन';

  @override
  String get blockedProfiles => 'ब्लॉक की गई प्रोफ़ाइल';

  @override
  String blockedCount(int count) {
    return '$count ब्लॉक';
  }

  @override
  String get safetyCentre => 'सुरक्षा केंद्र';

  @override
  String get help => 'मदद';

  @override
  String get termsAndPrivacy => 'शर्तें और गोपनीयता';

  @override
  String get showMeInDiscover => 'खोजें में मुझे दिखाएँ';

  @override
  String get showOnlineStatus => 'ऑनलाइन स्टेटस दिखाएँ';

  @override
  String get messages => 'मैसेज';

  @override
  String get signOut => 'साइन आउट करें';

  @override
  String get signOutTitle => 'साइन आउट करें?';

  @override
  String get signOutMessage => 'आप कभी भी फिर से साइन इन कर सकते हैं।';

  @override
  String get deleteAccount => 'खाता हटाएँ';

  @override
  String version(String version) {
    return 'वर्ज़न $version';
  }

  @override
  String get cancel => 'रद्द करें';

  @override
  String get back => 'वापस';

  @override
  String get more => 'और';

  @override
  String get add => 'जोड़ें';

  @override
  String get edit => 'बदलें';

  @override
  String get profileStrength => 'प्रोफ़ाइल की मज़बूती';

  @override
  String get myPhotos => 'मेरी फ़ोटो';

  @override
  String get manage => 'प्रबंधित करें';

  @override
  String get managePhotos => 'फ़ोटो प्रबंधित करें';

  @override
  String get aboutMe => 'मेरे बारे में';

  @override
  String get addBioHint => 'अपने बारे में बताने के लिए एक छोटा परिचय जोड़ें।';

  @override
  String get editProfile => 'प्रोफ़ाइल बदलें';

  @override
  String get editPhotos => 'फ़ोटो बदलें';

  @override
  String get about => 'परिचय';

  @override
  String get interests => 'रुचियाँ';

  @override
  String lookingFor(String goal) {
    return 'तलाश: $goal';
  }

  @override
  String reportName(String name) {
    return '$name की शिकायत करें';
  }

  @override
  String blockName(String name) {
    return '$name को ब्लॉक करें';
  }

  @override
  String blockTitle(String name) {
    return '$name को ब्लॉक करें?';
  }

  @override
  String get blockMessage =>
      'वे आपकी प्रोफ़ाइल नहीं देख पाएँगे और न ही आपको मैसेज कर पाएँगे।';

  @override
  String get block => 'ब्लॉक करें';

  @override
  String blockedToast(String name) {
    return '$name को ब्लॉक कर दिया गया';
  }

  @override
  String get voicePromptTitle => 'अपनी आवाज़ में जवाब दें';

  @override
  String voicePromptSubtitle(int seconds) {
    return 'ज़्यादा से ज़्यादा $seconds सेकंड। आपकी आवाज़ सुनना आपको जानने का सबसे तेज़ तरीका है।';
  }

  @override
  String get tapToRecord => 'रिकॉर्ड करने के लिए टैप करें';

  @override
  String get recordingNow => 'रिकॉर्ड हो रहा है…';

  @override
  String get stopRecording => 'रिकॉर्डिंग रोकें';

  @override
  String get reRecord => 'फिर से रिकॉर्ड करें';

  @override
  String get deleteVoice => 'वॉइस नोट हटाएँ';

  @override
  String get voiceTooShort => 'बहुत छोटा है — थोड़ा और बोलिए';

  @override
  String get micNeeded =>
      'वॉइस प्रॉम्प्ट रिकॉर्ड करने के लिए माइक्रोफ़ोन की अनुमति चाहिए।';

  @override
  String get micBlockedTitle => 'माइक्रोफ़ोन की अनुमति बंद है';

  @override
  String get micBlockedMessage =>
      'वॉइस प्रॉम्प्ट रिकॉर्ड करने के लिए सेटिंग में Amour को माइक्रोफ़ोन की अनुमति दें।';

  @override
  String get openSettings => 'सेटिंग खोलें';

  @override
  String get recordFailed => 'रिकॉर्ड नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get playVoice => 'वॉइस प्रॉम्प्ट चलाएँ';

  @override
  String get pauseVoice => 'वॉइस प्रॉम्प्ट रोकें';

  @override
  String get playFailed => 'यह वॉइस नोट नहीं चल सका।';

  @override
  String get voiceBadge => 'आवाज़';

  @override
  String get teaserSubtitle => 'छोटा, सच्चा और थोड़ा मज़ेदार रखें।';

  @override
  String get yourAnswer => 'आपका जवाब';

  @override
  String get captionHint => 'लिखित जवाब (वैकल्पिक)';

  @override
  String get save => 'सेव करें';

  @override
  String get changePrompt => 'सवाल बदलें';

  @override
  String get teaserSaved => 'सेव हो गया';

  @override
  String get reasonVoice => 'वॉइस प्रॉम्प्ट रिकॉर्ड किया है';

  @override
  String get reasonVoiceDetail =>
      'मैच करने से पहले उनकी आवाज़ सुनें — फ़ोटो के मुकाबले आवाज़ की नकल करना कहीं मुश्किल है।';

  @override
  String icebreakerVoice(String name) {
    return '$name का वॉइस प्रॉम्प्ट';
  }

  @override
  String get superCrushSentTitle => 'SuperCrush भेजा गया!';

  @override
  String superCrushSentBody(String name) {
    return '$name आपको अपनी लाइक्स में सबसे ऊपर, हाइलाइट करके देखेंगे।';
  }

  @override
  String superCrushesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SuperCrush बचे',
      one: '1 SuperCrush बचा',
      zero: 'कोई SuperCrush नहीं बचा',
    );
    return '$_temp0';
  }

  @override
  String get likesTitle => 'लाइक्स';

  @override
  String likesYouCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लोग आपको पसंद करते हैं',
      one: '1 व्यक्ति आपको पसंद करता है',
    );
    return '$_temp0';
  }

  @override
  String superCrushesWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SuperCrush इंतज़ार में',
      one: '1 SuperCrush इंतज़ार में',
    );
    return '$_temp0';
  }

  @override
  String get likesHint => 'तुरंत मैच के लिए उन्हें वापस लाइक करें।';

  @override
  String get superCrushesSection => 'SuperCrush';

  @override
  String get superCrushedYou => 'आपको SuperCrush भेजा';

  @override
  String get likedYou => 'आपको पसंद किया';

  @override
  String get likeBack => 'वापस लाइक करें';

  @override
  String get noLikesTitle => 'अभी कोई लाइक नहीं';

  @override
  String get noLikesMessage =>
      'खोजते रहिए — जब कोई आपको पसंद करेगा, वे यहाँ दिखेंगे।';

  @override
  String superCrushMatchByThem(String name) {
    return '$name ने आपको SuperCrush भेजा';
  }

  @override
  String get superCrushMatchByYou => 'आपका SuperCrush काम कर गया';
}
