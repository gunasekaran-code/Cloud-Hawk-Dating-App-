// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get language => 'ഭാഷ';

  @override
  String get appLanguage => 'ആപ്പ് ഭാഷ';

  @override
  String get appLanguageHeading => 'നിങ്ങളുടെ ഭാഷയിൽ സംസാരിക്കൂ';

  @override
  String get appLanguageSubtitle =>
      'Amour ഇംഗ്ലീഷ്, തമിഴ്, മലയാളം, ഹിന്ദി എന്നീ ഭാഷകളിൽ ലഭ്യമാണ്.';

  @override
  String get deviceLanguage => 'ഫോണിന്റെ ഭാഷ';

  @override
  String get deviceLanguageSubtitle => 'ഫോണിന്റെ ക്രമീകരണം പിന്തുടരുക';

  @override
  String switchLanguageTitle(String language) {
    return 'ഭാഷ $language ആക്കണോ?';
  }

  @override
  String get switchToDeviceLanguageTitle => 'ഫോണിന്റെ ഭാഷ ഉപയോഗിക്കണോ?';

  @override
  String get switchLanguageMessage =>
      'മെനുകളും ബട്ടണുകളും സന്ദേശങ്ങളും ഉടൻ മാറും. എപ്പോൾ വേണമെങ്കിലും തിരികെ മാറ്റാം.';

  @override
  String get switchLanguage => 'മാറ്റുക';

  @override
  String addedSpokenLanguage(String language) {
    return 'ഞാൻ സംസാരിക്കുന്ന ഭാഷകളിൽ $language ചേർത്തു';
  }

  @override
  String get languagesISpeak => 'ഞാൻ സംസാരിക്കുന്ന ഭാഷകൾ';

  @override
  String get languagesEditTitle => 'നിങ്ങൾ ഏതൊക്കെ ഭാഷകൾ സംസാരിക്കും?';

  @override
  String get languagesEditSubtitle =>
      'നിങ്ങൾക്ക് മനസ്സുതുറന്ന് സംസാരിക്കാൻ കഴിയുന്നവരെ കൂടുതൽ കാണിക്കാം.';

  @override
  String speaks(String languages) {
    return 'ഭാഷകൾ: $languages';
  }

  @override
  String selectedCount(int count) {
    return '$count തിരഞ്ഞെടുത്തു';
  }

  @override
  String get appTagline => 'അർത്ഥവത്തായ ബന്ധങ്ങൾ, കരുതലോടെ ഒരുക്കിയത്.';

  @override
  String get welcomeTitle => 'നിങ്ങളുടെ പങ്കാളിയെ കണ്ടെത്തൂ';

  @override
  String get welcomeSubtitle =>
      'ലക്ഷ്യബോധത്തോടെ ഡേറ്റ് ചെയ്യുന്ന ഒരു കൂട്ടായ്മയിൽ ചേരൂ.';

  @override
  String get createAccount => 'അക്കൗണ്ട് സൃഷ്ടിക്കുക';

  @override
  String get signIn => 'സൈൻ ഇൻ ചെയ്യുക';

  @override
  String get termsNotice =>
      'തുടരുന്നതിലൂടെ ഞങ്ങളുടെ നിബന്ധനകളും സ്വകാര്യതാ നയവും നിങ്ങൾ അംഗീകരിക്കുന്നു.';

  @override
  String get signInTitle => 'വീണ്ടും സ്വാഗതം';

  @override
  String get signInSubtitle =>
      'തുടരാൻ നിങ്ങളുടെ ഇമെയിൽ ഉപയോഗിച്ച് സൈൻ ഇൻ ചെയ്യുക.';

  @override
  String get email => 'ഇമെയിൽ';

  @override
  String get password => 'പാസ്‌വേഡ്';

  @override
  String get passwordHint => 'കുറഞ്ഞത് 8 അക്ഷരങ്ങൾ';

  @override
  String get errEmail => 'സാധുവായ ഒരു ഇമെയിൽ വിലാസം നൽകുക';

  @override
  String get errPassword => 'പാസ്‌വേഡിന് കുറഞ്ഞത് 8 അക്ഷരങ്ങൾ വേണം';

  @override
  String get forgotPassword => 'പാസ്‌വേഡ് മറന്നോ?';

  @override
  String get resetComingSoon => 'പാസ്‌വേഡ് റീസെറ്റ് ഉടൻ വരുന്നു';

  @override
  String get newToAmour => 'Amour-ൽ പുതിയതാണോ?';

  @override
  String get createTitle => 'നിങ്ങളുടെ അക്കൗണ്ട് സൃഷ്ടിക്കൂ';

  @override
  String get createSubtitle => 'കുറച്ച് വിവരങ്ങൾ മതി, നിങ്ങൾ റെഡി.';

  @override
  String get fullName => 'മുഴുവൻ പേര്';

  @override
  String get nameHint => 'നിങ്ങളുടെ പേര്';

  @override
  String get confirmPassword => 'പാസ്‌വേഡ് സ്ഥിരീകരിക്കുക';

  @override
  String get confirmPasswordHint => 'പാസ്‌വേഡ് വീണ്ടും നൽകുക';

  @override
  String get errName => 'നിങ്ങളുടെ പേര് നൽകുക';

  @override
  String get errPasswordMismatch => 'പാസ്‌വേഡുകൾ ഒത്തുപോകുന്നില്ല';

  @override
  String get errNetwork =>
      'ഇപ്പോൾ Amour-ലേക്ക് കണക്റ്റ് ചെയ്യാനാകുന്നില്ല. നിങ്ങളുടെ കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get errServer => 'എന്തോ പിശക് സംഭവിച്ചു. വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get maintenanceTitle => 'ഞങ്ങൾ ഉടൻ തിരിച്ചെത്തും';

  @override
  String get maintenanceBody =>
      'Amour ഒരു ചെറിയ അപ്‌ഗ്രേഡിലാണ്. നിങ്ങളുടെ മാച്ചുകളും മെസേജുകളും സുരക്ഷിതമാണ് — കുറച്ച് മിനിറ്റിനുള്ളിൽ വീണ്ടും നോക്കൂ.';

  @override
  String maintenanceUntil(String time) {
    return 'ഏകദേശം $time-ഓടെ തിരിച്ചെത്തും';
  }

  @override
  String get checkAgain => 'വീണ്ടും പരിശോധിക്കുക';

  @override
  String get stillMaintenance => 'ഇപ്പോഴും പണി നടക്കുന്നു — വേഗം തീർക്കാം';

  @override
  String get updateTitle => 'അപ്‌ഡേറ്റ് ചെയ്യാൻ സമയമായി';

  @override
  String get updateBody =>
      'Amour-ന്റെ ഈ പതിപ്പ് ഇനി പിന്തുണയ്ക്കില്ല. മാച്ചിംഗ് തുടരാൻ അപ്‌ഡേറ്റ് ചെയ്യുക — ഒരു മിനിറ്റ് മതി.';

  @override
  String get updateNow => 'ഇപ്പോൾ അപ്‌ഡേറ്റ് ചെയ്യുക';

  @override
  String versionInfo(String current, String latest) {
    return 'നിങ്ങളുടേത് $current · പുതിയത് $latest';
  }

  @override
  String get updateOpenFailed =>
      'സ്റ്റോർ തുറക്കാനായില്ല — ആപ്പ് സ്റ്റോറിൽ Amour തിരയുക';

  @override
  String get softUpdateTitle => 'Amour-ന്റെ പുതിയ പതിപ്പ് എത്തി';

  @override
  String get softUpdateBody =>
      'പുതിയ ഫീച്ചറുകൾക്കും തിരുത്തലുകൾക്കുമായി അപ്‌ഡേറ്റ് ചെയ്യുക.';

  @override
  String gameInviteTitle(String name) {
    return '$name Truth or Dare കളിക്കാൻ ആഗ്രഹിക്കുന്നു';
  }

  @override
  String get gameInviteBody =>
      'ഇപ്പോൾ ചേർന്ന് മാറിമാറി കളിക്കൂ — ഓരോരുത്തരും സ്വന്തം ഫോണിൽ കളിക്കാം.';

  @override
  String get join => 'ചേരുക';

  @override
  String gameInviteDeclined(String name) {
    return 'ഇപ്പോൾ കളിക്കാനാകില്ലെന്ന് $name-നെ അറിയിക്കാം';
  }

  @override
  String get offlineTitle => 'നിങ്ങൾ ഓഫ്‌ലൈനാണ്';

  @override
  String get offlineBody =>
      'Wi-Fi അല്ലെങ്കിൽ മൊബൈൽ ഡാറ്റ പരിശോധിക്കുക. വീണ്ടും ഓൺലൈനായാൽ നിർത്തിയിടത്തുനിന്ന് തന്നെ Amour തുടരും.';

  @override
  String get offlineTipData => 'Wi-Fi അല്ലെങ്കിൽ മൊബൈൽ ഡാറ്റ ഓണാക്കുക';

  @override
  String get offlineTipAirplane => 'എയർപ്ലെയിൻ മോഡ് ഓഫാണെന്ന് ഉറപ്പാക്കുക';

  @override
  String get serverErrorTitle => 'Amour-ലേക്ക് എത്താനാകുന്നില്ല';

  @override
  String get serverErrorBody =>
      'ഞങ്ങളുടെ സെർവറുകൾ അൽപ്പം വിശ്രമിക്കുകയാണ്. നിങ്ങളുടെ മാച്ചുകളും മെസേജുകളും സുരക്ഷിതമാണ് — അൽപ്പസമയത്തിനകം വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get tryAgain => 'വീണ്ടും ശ്രമിക്കുക';

  @override
  String get stillOffline => 'ഇപ്പോഴും ഓഫ്‌ലൈനാണ് — കണക്ഷൻ പരിശോധിക്കുക';

  @override
  String get stillServerDown =>
      'ഇപ്പോഴും കണക്റ്റ് ചെയ്യാനാകുന്നില്ല — അൽപ്പസമയത്തിനകം ശ്രമിക്കുക';

  @override
  String get backOnline => 'നിങ്ങൾ വീണ്ടും ഓൺലൈനായി';

  @override
  String get verifyEmailTitle => 'നിങ്ങളുടെ ഇമെയിൽ പരിശോധിക്കുക';

  @override
  String verifyEmailSubtitle(String email) {
    return '$email-ലേക്ക് 6 അക്ക കോഡ് അയച്ചിട്ടുണ്ട്. നിങ്ങളാണെന്ന് സ്ഥിരീകരിക്കാൻ അത് താഴെ നൽകുക.';
  }

  @override
  String get verifyEmailButton => 'ഇമെയിൽ സ്ഥിരീകരിക്കുക';

  @override
  String get resendCode => 'കോഡ് വീണ്ടും അയയ്ക്കുക';

  @override
  String resendCodeIn(int seconds) {
    return '$seconds സെക്കൻഡിൽ വീണ്ടും അയയ്ക്കാം';
  }

  @override
  String codeResent(String email) {
    return '$email-ലേക്ക് പുതിയ കോഡ് അയച്ചു';
  }

  @override
  String get errCode => '6 അക്ക കോഡ് നൽകുക';

  @override
  String get emailVerifiedToast => 'ഇമെയിൽ സ്ഥിരീകരിച്ചു';

  @override
  String get checkSpam =>
      'കാണുന്നില്ലേ? സ്പാം അല്ലെങ്കിൽ പ്രൊമോഷൻസ് ഫോൾഡർ നോക്കുക.';

  @override
  String get forgotTitle => 'പാസ്‌വേഡ് മറന്നോ?';

  @override
  String get forgotSubtitle =>
      'സൈൻ അപ്പ് ചെയ്ത ഇമെയിൽ നൽകുക, റീസെറ്റ് ചെയ്യാനുള്ള ലിങ്ക് ഞങ്ങൾ അയയ്ക്കാം.';

  @override
  String get sendResetLink => 'റീസെറ്റ് ലിങ്ക് അയയ്ക്കുക';

  @override
  String get resetSentTitle => 'ഇൻബോക്സ് പരിശോധിക്കുക';

  @override
  String resetSentSubtitle(String email) {
    return '$email-ന് അക്കൗണ്ട് ഉണ്ടെങ്കിൽ, പാസ്‌വേഡ് റീസെറ്റ് ചെയ്യാനുള്ള ലിങ്ക് അയച്ചിട്ടുണ്ട്. ഇത് 1 മണിക്കൂർ സാധുവാണ്.';
  }

  @override
  String get resendLink => 'ലിങ്ക് വീണ്ടും അയയ്ക്കുക';

  @override
  String get resetLinkResent => 'റീസെറ്റ് ലിങ്ക് വീണ്ടും അയച്ചു';

  @override
  String get backToSignIn => 'സൈൻ ഇന്നിലേക്ക് മടങ്ങുക';

  @override
  String get rememberedPassword => 'ഓർമ്മ വന്നോ?';

  @override
  String get resetTitle => 'പുതിയ പാസ്‌വേഡ് തിരഞ്ഞെടുക്കുക';

  @override
  String get resetSubtitle =>
      'കുറഞ്ഞത് 8 അക്ഷരങ്ങൾ, വലിയക്ഷരവും ചെറിയക്ഷരവും ഒരു അക്കവും ഉൾപ്പെടെ.';

  @override
  String get newPassword => 'പുതിയ പാസ്‌വേഡ്';

  @override
  String get updatePassword => 'പാസ്‌വേഡ് അപ്‌ഡേറ്റ് ചെയ്യുക';

  @override
  String get passwordUpdatedToast =>
      'പാസ്‌വേഡ് അപ്‌ഡേറ്റ് ചെയ്തു — പുതിയ പാസ്‌വേഡ് ഉപയോഗിച്ച് സൈൻ ഇൻ ചെയ്യുക';

  @override
  String get linkExpired => 'ലിങ്ക് കാലഹരണപ്പെട്ടോ?';

  @override
  String get requestNewLink => 'പുതിയ ലിങ്ക് ആവശ്യപ്പെടുക';

  @override
  String get location => 'ലൊക്കേഷൻ';

  @override
  String get locationOn => 'ഓൺ';

  @override
  String get locationOff => 'ഓഫ്';

  @override
  String get locationTitle => 'അടുത്തുള്ളവരെ കണ്ടെത്തൂ';

  @override
  String get locationBody =>
      'അടുത്തുള്ളവരെയും അവർ എത്ര ദൂരത്താണെന്നും കാണിക്കാൻ Amour നിങ്ങളുടെ ലൊക്കേഷൻ ഉപയോഗിക്കുന്നു.';

  @override
  String get locationTipApprox =>
      'നിങ്ങളുടെ ഏകദേശ പ്രദേശം മാത്രം — കൃത്യമായ വിലാസം ഒരിക്കലുമില്ല';

  @override
  String get locationTipHidden =>
      'മറ്റുള്ളവർ “3 കി.മീ അകലെ” പോലുള്ള ദൂരം മാത്രമേ കാണൂ';

  @override
  String get locationTipInUse => 'നിങ്ങൾ Amour ഉപയോഗിക്കുമ്പോൾ മാത്രം';

  @override
  String get locationAllow => 'ലൊക്കേഷൻ അനുവദിക്കുക';

  @override
  String get locationBlockedTitle => 'ലൊക്കേഷൻ ആക്സസ് ഓഫാണ്';

  @override
  String get locationBlockedBody =>
      'അടുത്തുള്ളവരെ കാണാൻ ഉപകരണ സെറ്റിംഗ്സിൽ Amour-ന് ലൊക്കേഷൻ ഓണാക്കുക. നിർത്തിയിടത്തുനിന്ന് തന്നെ തുടരാം.';

  @override
  String get locationServiceOffTitle => 'ലൊക്കേഷൻ ഓഫാണ്';

  @override
  String get locationServiceOffBody =>
      'നിങ്ങളുടെ ഉപകരണത്തിലെ ലൊക്കേഷൻ സേവനങ്ങൾ ഓഫാണ്. അടുത്തുള്ളവരെ കാണാൻ അവ ഓണാക്കുക.';

  @override
  String get locationStepOpen => 'സെറ്റിംഗ്സ് › Amour തുറക്കുക';

  @override
  String get locationStepAllow =>
      '“ആപ്പ് ഉപയോഗിക്കുമ്പോൾ” ലൊക്കേഷൻ അനുവദിക്കുക';

  @override
  String get locationStepServices => 'ലൊക്കേഷൻ സേവനങ്ങൾ ഓണാക്കുക';

  @override
  String get locationStepReturn => 'തുടരാൻ ഇവിടേക്ക് തിരികെ വരൂ';

  @override
  String get locationOnTitle => 'ലൊക്കേഷൻ ഓണാണ്';

  @override
  String get locationOnBody =>
      'അടുത്തുള്ളവരെ കാണിക്കാൻ Amour നിങ്ങളുടെ ഏകദേശ പ്രദേശം ഉപയോഗിക്കുന്നു. ഉപകരണ സെറ്റിംഗ്സിൽ എപ്പോൾ വേണമെങ്കിലും മാറ്റാം.';

  @override
  String get locationBanner => 'അടുത്തുള്ളവരെ കാണാൻ ലൊക്കേഷൻ ഓണാക്കുക';

  @override
  String get turnOn => 'ഓണാക്കുക';

  @override
  String get locationDeniedToast =>
      'അടുത്തുള്ളവരെ കാണിക്കാൻ ലൊക്കേഷൻ ആവശ്യമാണ്.';

  @override
  String get locationEnabledToast =>
      'ലൊക്കേഷൻ ഓണായി — അടുത്തുള്ളവരെ കാണിക്കുന്നു';

  @override
  String get done => 'പൂർത്തിയായി';

  @override
  String get deleteWhyTitle => 'എന്തുകൊണ്ടാണ് പോകുന്നത്?';

  @override
  String get deleteWhySubtitle =>
      'നിങ്ങളുടെ ഉത്തരം Amour മെച്ചപ്പെടുത്താൻ സഹായിക്കും. ഇത് ഓപ്ഷണലാണ്.';

  @override
  String get deleteReasonMetSomeone => 'ഞാൻ ഒരാളെ കണ്ടുമുട്ടി';

  @override
  String get deleteReasonBreak => 'എനിക്കൊരു ഇടവേള വേണം';

  @override
  String get deleteReasonNoMatches => 'ആവശ്യത്തിന് മാച്ചുകൾ ലഭിക്കുന്നില്ല';

  @override
  String get deleteReasonBadExperience => 'മോശം അനുഭവമുണ്ടായി';

  @override
  String get deleteReasonPrivacy => 'സ്വകാര്യതയെക്കുറിച്ചുള്ള ആശങ്കകൾ';

  @override
  String get deleteReasonOther => 'മറ്റെന്തെങ്കിലും';

  @override
  String get deleteDetailsLabel => 'മറ്റെന്തെങ്കിലും? (ഓപ്ഷണൽ)';

  @override
  String get deleteDetailsHint => 'കൂടുതൽ പറയൂ';

  @override
  String get continueLabel => 'തുടരുക';

  @override
  String get deleteConfirmTitle => 'നിങ്ങളുടെ അക്കൗണ്ട് ഇല്ലാതാക്കണോ?';

  @override
  String get deleteConfirmSubtitle =>
      'ഇത് സ്ഥിരമാണ്, പഴയപടിയാക്കാനാവില്ല. നിങ്ങൾക്ക് നഷ്ടപ്പെടുന്നവ:';

  @override
  String get deleteLoseMatches => 'നിങ്ങളുടെ മാച്ചുകളും സംഭാഷണങ്ങളും';

  @override
  String get deleteLoseProfile =>
      'നിങ്ങളുടെ പ്രൊഫൈൽ, ഫോട്ടോകൾ, വോയ്സ് പ്രോംപ്റ്റ്';

  @override
  String get deleteLosePerks => 'ബാക്കിയുള്ള SuperCrush-ഉം Boost-ഉം';

  @override
  String get deletePasswordHint => 'സ്ഥിരീകരിക്കാൻ പാസ്‌വേഡ് നൽകുക';

  @override
  String get deleteForever => 'എന്റെ അക്കൗണ്ട് ഇല്ലാതാക്കുക';

  @override
  String get accountDeletedToast => 'നിങ്ങളുടെ അക്കൗണ്ട് ഇല്ലാതാക്കി';

  @override
  String get errPasswordIncorrect => 'പാസ്‌വേഡ് ശരിയല്ല';

  @override
  String get viewProfile => 'പ്രൊഫൈൽ കാണുക';

  @override
  String unmatchName(String name) {
    return '$name-നെ അൺമാച്ച് ചെയ്യുക';
  }

  @override
  String unmatchTitle(String name) {
    return '$name-നെ അൺമാച്ച് ചെയ്യണോ?';
  }

  @override
  String get unmatchMessage =>
      'നിങ്ങൾ പരസ്പരം മാച്ചുകളിൽ നിന്ന് അപ്രത്യക്ഷമാകും, ഈ ചാറ്റ് ഇല്ലാതാക്കപ്പെടും. ഇത് പഴയപടിയാക്കാനാവില്ല.';

  @override
  String get unmatch => 'അൺമാച്ച്';

  @override
  String unmatchedToast(String name) {
    return 'നിങ്ങൾ $name-നെ അൺമാച്ച് ചെയ്തു';
  }

  @override
  String alsoBlockTitle(String name) {
    return '$name-നെയും ബ്ലോക്ക് ചെയ്യണോ?';
  }

  @override
  String get alsoBlockMessage =>
      'റിപ്പോർട്ട് ചെയ്തതിന് നന്ദി. ബ്ലോക്ക് ചെയ്താൽ അവർക്ക് നിങ്ങളുടെ പ്രൊഫൈൽ കാണാനോ വീണ്ടും മെസേജ് അയയ്ക്കാനോ കഴിയില്ല.';

  @override
  String get notNow => 'ഇപ്പോൾ വേണ്ട';

  @override
  String get notifications => 'അറിയിപ്പുകൾ';

  @override
  String get notificationsSpecial => 'പ്രത്യേകം';

  @override
  String get notificationsActivity => 'പ്രവർത്തനം';

  @override
  String get markAllRead => 'എല്ലാം വായിച്ചതായി അടയാളപ്പെടുത്തുക';

  @override
  String get notificationsEmptyTitle => 'എല്ലാം കണ്ടുകഴിഞ്ഞു';

  @override
  String get notificationsEmptyMessage =>
      'പുതിയ ലൈക്കുകളും മാച്ചുകളും മെസേജുകളും ഇവിടെ കാണാം.';

  @override
  String agreeTerms(String terms, String privacy) {
    return '$terms, $privacy എന്നിവ ഞാൻ അംഗീകരിക്കുന്നു';
  }

  @override
  String get terms => 'നിബന്ധനകൾ';

  @override
  String get privacyPolicy => 'സ്വകാര്യതാ നയം';

  @override
  String get accountCreated =>
      'അക്കൗണ്ട് സൃഷ്ടിച്ചു — നമുക്ക് പ്രൊഫൈൽ ഒരുക്കാം';

  @override
  String get haveAccount => 'ഇതിനകം അക്കൗണ്ട് ഉണ്ടോ?';

  @override
  String get tabDiscover => 'കണ്ടെത്തുക';

  @override
  String get tabMatches => 'മാച്ചുകൾ';

  @override
  String get tabChats => 'ചാറ്റുകൾ';

  @override
  String get tabProfile => 'പ്രൊഫൈൽ';

  @override
  String get saved => 'സേവ് ചെയ്തവ';

  @override
  String get preferences => 'മുൻഗണനകൾ';

  @override
  String get caughtUpTitle => 'ഇപ്പോഴത്തേക്ക് ഇത്രമാത്രം';

  @override
  String get caughtUpMessage =>
      'സമീപത്തുള്ള പുതിയ ആളുകൾക്കായി ഉടൻ വീണ്ടും നോക്കൂ, അല്ലെങ്കിൽ നിങ്ങളുടെ മുൻഗണനകൾ വിപുലമാക്കൂ.';

  @override
  String get editPreferences => 'മുൻഗണനകൾ മാറ്റുക';

  @override
  String superCrushSent(String name, int count) {
    return '$name-ന് SuperCrush അയച്ചു · $count ബാക്കി';
  }

  @override
  String get rewind => 'തിരികെ';

  @override
  String get pass => 'ഒഴിവാക്കുക';

  @override
  String get like => 'ഇഷ്ടം';

  @override
  String kmAway(int km) {
    return '$km കി.മീ. അകലെ';
  }

  @override
  String get stampLike => 'ഇഷ്ടം';

  @override
  String get stampNope => 'വേണ്ട';

  @override
  String percentMatch(int percent) {
    return '$percent% മാച്ച്';
  }

  @override
  String get ringMatch => 'മാച്ച്';

  @override
  String get verify => 'പരിശോധിക്കുക';

  @override
  String get whyYouMatch => 'നിങ്ങൾ എന്തുകൊണ്ട് ചേരുന്നു';

  @override
  String matchLabelWith(String label, String name) {
    return '$name-മായി $label';
  }

  @override
  String get matchExceptional => 'അസാധാരണ മാച്ച്';

  @override
  String get matchGreat => 'മികച്ച മാച്ച്';

  @override
  String get matchGood => 'നല്ല മാച്ച്';

  @override
  String get matchWorthALook => 'ഒന്ന് നോക്കാവുന്നത്';

  @override
  String get matchNoReasons =>
      'മികച്ച നിർദ്ദേശങ്ങൾക്കായി പ്രൊഫൈലിൽ താൽപ്പര്യങ്ങൾ, ഭാഷകൾ, ബന്ധ ലക്ഷ്യങ്ങൾ, ജീവിതശൈലി എന്നിവ ചേർക്കുക.';

  @override
  String get picksGetSmarter =>
      'നിങ്ങൾ ഇഷ്ടപ്പെടുകയും ഒഴിവാക്കുകയും സേവ് ചെയ്യുകയും ചെയ്യുന്തോറും നിർദ്ദേശങ്ങൾ മെച്ചപ്പെടും.';

  @override
  String youAndName(String name) {
    return 'നിങ്ങളും $name-ഉം';
  }

  @override
  String get saveProfile => 'പ്രൊഫൈൽ സേവ് ചെയ്യുക';

  @override
  String get removeFromSaved => 'സേവ് ചെയ്തവയിൽ നിന്ന് നീക്കുക';

  @override
  String savedToast(String name) {
    return '$name-നെ സേവ് ചെയ്തു · ഇതുപോലുള്ളവരെ കൂടുതൽ കാണാം';
  }

  @override
  String removedToast(String name) {
    return '$name-നെ സേവ് ചെയ്തവയിൽ നിന്ന് നീക്കി';
  }

  @override
  String listAnd(String first, String last) {
    return '$first, $last';
  }

  @override
  String reasonInterestsFew(String list) {
    return 'നിങ്ങൾ രണ്ടുപേർക്കും $list ഇഷ്ടമാണ്';
  }

  @override
  String get reasonInterestsFewDetail => 'ആദ്യ സംഭാഷണം തുടങ്ങാൻ എളുപ്പവഴി.';

  @override
  String reasonInterestsMany(int count) {
    return '$count പൊതു താൽപ്പര്യങ്ങൾ';
  }

  @override
  String reasonInterestsManyDetail(String list) {
    return '$list — ഇവ രണ്ടുപേരുടെയും പ്രൊഫൈലിലുണ്ട്.';
  }

  @override
  String get reasonGoalsSame => 'ഒരേ ബന്ധ ലക്ഷ്യങ്ങൾ';

  @override
  String reasonGoalsSameDetail(String goal) {
    return 'നിങ്ങൾ രണ്ടുപേരും തേടുന്നത്: $goal.';
  }

  @override
  String get reasonGoalsSimilar => 'സമാനമായ ബന്ധ ലക്ഷ്യങ്ങൾ';

  @override
  String reasonGoalsSimilarDetail(String mine, String name, String theirs) {
    return 'നിങ്ങൾ: $mine · $name: $theirs.';
  }

  @override
  String reasonLanguages(String languages) {
    return 'നിങ്ങൾ രണ്ടുപേരും $languages സംസാരിക്കും';
  }

  @override
  String get reasonLanguagesDetail =>
      'നിങ്ങൾക്ക് ഏറ്റവും സൗകര്യമുള്ള ഭാഷയിൽ ചാറ്റ് ചെയ്യൂ.';

  @override
  String get reasonLifestyle => 'സമാനമായ ജീവിതശൈലി';

  @override
  String reasonLifestyleDetail(String topics) {
    return '$topics എന്നിവയിൽ ഒരേ ഉത്തരങ്ങൾ.';
  }

  @override
  String get reasonPreferences => 'നിങ്ങളുടെ മുൻഗണനകൾക്ക് ചേരുന്നു';

  @override
  String reasonPreferencesDetail(String topics) {
    return '$topics എന്നിവയ്ക്ക് നിങ്ങൾ തിരഞ്ഞെടുത്തതുമായി ചേരുന്നു.';
  }

  @override
  String reasonSameCity(String city) {
    return 'ഇവരും $city-ൽ';
  }

  @override
  String reasonSameCityDetail(int km) {
    return '$km കി.മീ. അകലെ — കണ്ടുമുട്ടാൻ എളുപ്പം.';
  }

  @override
  String get reasonNearby => 'സമീപത്ത് താമസിക്കുന്നു';

  @override
  String reasonNearbyDetail(int km, String city) {
    return '$city-ൽ, $km കി.മീ. അകലെ.';
  }

  @override
  String get reasonTaste => 'നിങ്ങളുടെ ടൈപ്പ്';

  @override
  String reasonTasteDetail(String list) {
    return '$list ഇഷ്ടപ്പെടുന്ന, നിങ്ങൾ ലൈക്ക് ചെയ്തവരെപ്പോലെ.';
  }

  @override
  String get reasonVerified => 'പരിശോധിച്ച പ്രൊഫൈൽ';

  @override
  String get reasonVerifiedDetail =>
      'ഫോട്ടോ പരിശോധിച്ചതാണ് — പറയുന്ന ആൾ തന്നെ.';

  @override
  String get topicKids => 'കുട്ടികൾ';

  @override
  String get topicSmoking => 'പുകവലി';

  @override
  String get topicSport => 'കായികം';

  @override
  String get topicDrinking => 'മദ്യപാനം';

  @override
  String get topicFood => 'ഭക്ഷണശീലം';

  @override
  String get itsAMatch => 'മാച്ചായി!';

  @override
  String likeEachOther(String name) {
    return 'നിങ്ങളും $name-ഉം പരസ്പരം ഇഷ്ടപ്പെടുന്നു.';
  }

  @override
  String get sendMessage => 'മെസേജ് അയയ്ക്കുക';

  @override
  String get keepDiscovering => 'കണ്ടെത്തൽ തുടരുക';

  @override
  String get newMatches => 'പുതിയ മാച്ചുകൾ';

  @override
  String get conversations => 'സംഭാഷണങ്ങൾ';

  @override
  String get online => 'ഓൺലൈനിൽ';

  @override
  String get recentlyActive => 'അടുത്തിടെ സജീവം';

  @override
  String get message => 'മെസേജ്';

  @override
  String get betterThanHey => '“ഹായ്”-നേക്കാൾ നല്ലതെന്തെങ്കിലും പറയൂ';

  @override
  String get send => 'അയയ്ക്കുക';

  @override
  String matchedWith(String name) {
    return '$name-മായി മാച്ചായി';
  }

  @override
  String get icebreakers => 'സംസാരം തുടങ്ങാൻ';

  @override
  String get icebreakersSubtitle =>
      'പൊതുവായ കാര്യത്തിൽ നിന്ന് തുടങ്ങൂ. അയയ്ക്കും മുൻപ് മാറ്റാൻ ഒന്നിൽ ടാപ്പ് ചെയ്യൂ.';

  @override
  String get moreIdeas => 'കൂടുതൽ ആശയങ്ങൾ';

  @override
  String useIcebreaker(String text) {
    return 'ഇത് ഉപയോഗിക്കുക: $text';
  }

  @override
  String icebreakerTaste(String name, String interest) {
    return '$name-ന് $interest ഇഷ്ടമാണ്';
  }

  @override
  String icebreakerTheirInterest(String name, String interest) {
    return '$name-ന് $interest വളരെ ഇഷ്ടമാണ്';
  }

  @override
  String icebreakerJob(String name, String job) {
    return '$name ഒരു $job ആണ്';
  }

  @override
  String icebreakerJobLine(String job) {
    return 'ഒരു $job ആയിരിക്കുന്നതിൽ ഏറ്റവും ഇഷ്ടം എന്താണ്?';
  }

  @override
  String icebreakerInterestFallback1(String interest) {
    return '$interest-ൽ താൽപ്പര്യം എങ്ങനെ വന്നു?';
  }

  @override
  String icebreakerInterestFallback2(String interest) {
    return '$interest-ൽ ഏറ്റവും ഇഷ്ടം എന്താണ്?';
  }

  @override
  String get resetPicksTitle => 'നിർദ്ദേശങ്ങൾ റീസെറ്റ് ചെയ്യണോ?';

  @override
  String get resetPicksMessage =>
      'നിങ്ങളുടെ ലൈക്കുകളും ഒഴിവാക്കലുകളും SuperCrush-കളും Amour മറക്കും. സേവ് ചെയ്ത പ്രൊഫൈലുകൾ നിലനിൽക്കും.';

  @override
  String get reset => 'റീസെറ്റ്';

  @override
  String get picksReset => 'നിങ്ങളുടെ നിർദ്ദേശങ്ങൾ റീസെറ്റ് ചെയ്തു';

  @override
  String get savedProfiles => 'സേവ് ചെയ്ത പ്രൊഫൈലുകൾ';

  @override
  String get nothingSaved => 'ഇതുവരെ ഒന്നും സേവ് ചെയ്തിട്ടില്ല';

  @override
  String get nothingSavedMessage =>
      'ഒരു പ്രൊഫൈൽ ഇവിടെ സൂക്ഷിക്കാൻ ബുക്ക്മാർക്കിൽ ടാപ്പ് ചെയ്യൂ. ആരെയാണ് കൂടുതൽ കാണിക്കേണ്ടതെന്ന് ഇത് Amour-നെ അറിയിക്കും.';

  @override
  String get yourPicks => 'നിങ്ങൾക്കുള്ള നിർദ്ദേശങ്ങൾ';

  @override
  String get yourPicksBody =>
      'നിങ്ങളുടെ പ്രൊഫൈൽ, മുൻഗണനകൾ, നിങ്ങൾ ലൈക്ക് ചെയ്യുന്നവർ, ഒഴിവാക്കുന്നവർ, സേവ് ചെയ്യുന്നവർ എന്നിവ അനുസരിച്ചാണ് കണ്ടെത്തുക ക്രമീകരിക്കുന്നത്.';

  @override
  String get liked => 'ഇഷ്ടപ്പെട്ടവ';

  @override
  String get skipped => 'ഒഴിവാക്കിയവ';

  @override
  String get drawnTo => 'നിങ്ങളെ ആകർഷിക്കുന്നത്';

  @override
  String get resetPicks => 'നിർദ്ദേശങ്ങൾ റീസെറ്റ് ചെയ്യുക';

  @override
  String get settings => 'ക്രമീകരണങ്ങൾ';

  @override
  String get sectionAccount => 'അക്കൗണ്ട്';

  @override
  String get sectionDiscovery => 'കണ്ടെത്തൽ';

  @override
  String get sectionPrivacy => 'സ്വകാര്യതയും സുരക്ഷയും';

  @override
  String get sectionNotifications => 'അറിയിപ്പുകൾ';

  @override
  String get sectionGeneral => 'പൊതുവായവ';

  @override
  String get hapticFeedback => 'ഹാപ്റ്റിക് ഫീഡ്ബാക്ക്';

  @override
  String get sectionSupport => 'പിന്തുണ';

  @override
  String get personalDetails => 'വ്യക്തിഗത വിവരങ്ങൾ';

  @override
  String get emailAndPhone => 'ഇമെയിലും ഫോണും';

  @override
  String get blockedProfiles => 'ബ്ലോക്ക് ചെയ്ത പ്രൊഫൈലുകൾ';

  @override
  String blockedCount(int count) {
    return '$count ബ്ലോക്ക് ചെയ്തു';
  }

  @override
  String get safetyCentre => 'സുരക്ഷാ കേന്ദ്രം';

  @override
  String get help => 'സഹായം';

  @override
  String get termsAndPrivacy => 'നിബന്ധനകളും സ്വകാര്യതയും';

  @override
  String get showMeInDiscover => 'കണ്ടെത്തുകയിൽ എന്നെ കാണിക്കുക';

  @override
  String get showOnlineStatus => 'ഓൺലൈൻ സ്റ്റാറ്റസ് കാണിക്കുക';

  @override
  String get messages => 'മെസേജുകൾ';

  @override
  String get signOut => 'സൈൻ ഔട്ട് ചെയ്യുക';

  @override
  String get signOutTitle => 'സൈൻ ഔട്ട് ചെയ്യണോ?';

  @override
  String get signOutMessage => 'എപ്പോൾ വേണമെങ്കിലും വീണ്ടും സൈൻ ഇൻ ചെയ്യാം.';

  @override
  String get deleteAccount => 'അക്കൗണ്ട് ഇല്ലാതാക്കുക';

  @override
  String version(String version) {
    return 'പതിപ്പ് $version';
  }

  @override
  String get cancel => 'റദ്ദാക്കുക';

  @override
  String get back => 'തിരികെ';

  @override
  String get more => 'കൂടുതൽ';

  @override
  String get add => 'ചേർക്കുക';

  @override
  String get edit => 'മാറ്റുക';

  @override
  String get profileStrength => 'പ്രൊഫൈൽ കരുത്ത്';

  @override
  String get myPhotos => 'എന്റെ ഫോട്ടോകൾ';

  @override
  String get manage => 'നിയന്ത്രിക്കുക';

  @override
  String get managePhotos => 'ഫോട്ടോകൾ നിയന്ത്രിക്കുക';

  @override
  String get aboutMe => 'എന്നെക്കുറിച്ച്';

  @override
  String get addBioHint => 'നിങ്ങളെക്കുറിച്ച് പറയാൻ ഒരു ചെറിയ ബയോ ചേർക്കൂ.';

  @override
  String get editProfile => 'പ്രൊഫൈൽ മാറ്റുക';

  @override
  String get editPhotos => 'ഫോട്ടോകൾ മാറ്റുക';

  @override
  String get about => 'ആമുഖം';

  @override
  String get interests => 'താൽപ്പര്യങ്ങൾ';

  @override
  String lookingFor(String goal) {
    return 'തേടുന്നത്: $goal';
  }

  @override
  String reportName(String name) {
    return '$name-നെ റിപ്പോർട്ട് ചെയ്യുക';
  }

  @override
  String blockName(String name) {
    return '$name-നെ ബ്ലോക്ക് ചെയ്യുക';
  }

  @override
  String blockTitle(String name) {
    return '$name-നെ ബ്ലോക്ക് ചെയ്യണോ?';
  }

  @override
  String get blockMessage =>
      'അവർക്ക് നിങ്ങളുടെ പ്രൊഫൈൽ കാണാനോ മെസേജ് അയയ്ക്കാനോ കഴിയില്ല.';

  @override
  String get block => 'ബ്ലോക്ക് ചെയ്യുക';

  @override
  String blockedToast(String name) {
    return '$name-നെ ബ്ലോക്ക് ചെയ്തു';
  }

  @override
  String get voicePromptTitle => 'നിങ്ങളുടെ ശബ്ദത്തിൽ മറുപടി നൽകൂ';

  @override
  String voicePromptSubtitle(int seconds) {
    return 'പരമാവധി $seconds സെക്കൻഡ്. നിങ്ങളുടെ ശബ്ദം കേൾക്കുന്നതാണ് നിങ്ങളെ അറിയാനുള്ള എളുപ്പവഴി.';
  }

  @override
  String get tapToRecord => 'റെക്കോർഡ് ചെയ്യാൻ ടാപ്പ് ചെയ്യൂ';

  @override
  String get recordingNow => 'റെക്കോർഡ് ചെയ്യുന്നു…';

  @override
  String get stopRecording => 'റെക്കോർഡിംഗ് നിർത്തുക';

  @override
  String get reRecord => 'വീണ്ടും റെക്കോർഡ് ചെയ്യുക';

  @override
  String get deleteVoice => 'വോയ്സ് നോട്ട് ഇല്ലാതാക്കുക';

  @override
  String get voiceTooShort => 'വളരെ ചെറുതാണ് — കുറച്ചുകൂടി പറയൂ';

  @override
  String get micNeeded =>
      'വോയ്സ് പ്രോംപ്റ്റ് റെക്കോർഡ് ചെയ്യാൻ മൈക്രോഫോൺ അനുമതി വേണം.';

  @override
  String get micBlockedTitle => 'മൈക്രോഫോൺ അനുമതി ഓഫാണ്';

  @override
  String get micBlockedMessage =>
      'വോയ്സ് പ്രോംപ്റ്റുകൾ റെക്കോർഡ് ചെയ്യാൻ ക്രമീകരണങ്ങളിൽ Amour-ന് മൈക്രോഫോൺ അനുമതി ഓണാക്കൂ.';

  @override
  String get openSettings => 'ക്രമീകരണങ്ങൾ തുറക്കുക';

  @override
  String get recordFailed => 'റെക്കോർഡ് ചെയ്യാനായില്ല. വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get playVoice => 'വോയ്സ് പ്രോംപ്റ്റ് പ്ലേ ചെയ്യുക';

  @override
  String get pauseVoice => 'വോയ്സ് പ്രോംപ്റ്റ് നിർത്തുക';

  @override
  String get playFailed => 'ഈ വോയ്സ് നോട്ട് പ്ലേ ചെയ്യാനായില്ല.';

  @override
  String get voiceBadge => 'ശബ്ദം';

  @override
  String get teaserSubtitle => 'ചുരുക്കി, സത്യസന്ധമായി, അൽപ്പം രസകരമായി.';

  @override
  String get yourAnswer => 'നിങ്ങളുടെ മറുപടി';

  @override
  String get captionHint => 'എഴുതിയ മറുപടി (ഓപ്ഷണൽ)';

  @override
  String get save => 'സേവ് ചെയ്യുക';

  @override
  String get changePrompt => 'ചോദ്യം മാറ്റുക';

  @override
  String get teaserSaved => 'സേവ് ചെയ്തു';

  @override
  String get reasonVoice => 'വോയ്സ് പ്രോംപ്റ്റ് ഉണ്ട്';

  @override
  String get reasonVoiceDetail =>
      'മാച്ച് ചെയ്യും മുൻപ് ശബ്ദം കേൾക്കൂ — ഫോട്ടോയേക്കാൾ ശബ്ദം വ്യാജമാക്കാൻ പ്രയാസമാണ്.';

  @override
  String icebreakerVoice(String name) {
    return '$name-ന്റെ വോയ്സ് പ്രോംപ്റ്റ്';
  }

  @override
  String get superCrushSentTitle => 'SuperCrush അയച്ചു!';

  @override
  String superCrushSentBody(String name) {
    return '$name അവരുടെ ലൈക്കുകളിൽ നിങ്ങളെ ആദ്യം, ഹൈലൈറ്റ് ചെയ്ത് കാണും.';
  }

  @override
  String superCrushesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SuperCrush ബാക്കി',
      one: '1 SuperCrush ബാക്കി',
      zero: 'SuperCrush ഒന്നും ബാക്കിയില്ല',
    );
    return '$_temp0';
  }

  @override
  String get likesTitle => 'ലൈക്കുകൾ';

  @override
  String likesYouCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count പേർ നിങ്ങളെ ഇഷ്ടപ്പെടുന്നു',
      one: '1 പേർ നിങ്ങളെ ഇഷ്ടപ്പെടുന്നു',
    );
    return '$_temp0';
  }

  @override
  String superCrushesWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SuperCrush-കൾ കാത്തിരിക്കുന്നു',
      one: '1 SuperCrush കാത്തിരിക്കുന്നു',
    );
    return '$_temp0';
  }

  @override
  String get likesHint => 'ഉടൻ മാച്ച് ആകാൻ തിരികെ ലൈക്ക് ചെയ്യൂ.';

  @override
  String get superCrushesSection => 'SuperCrush-കൾ';

  @override
  String get superCrushedYou => 'നിങ്ങൾക്ക് SuperCrush അയച്ചു';

  @override
  String get likedYou => 'നിങ്ങളെ ഇഷ്ടപ്പെട്ടു';

  @override
  String get likeBack => 'തിരികെ ലൈക്ക് ചെയ്യൂ';

  @override
  String get noLikesTitle => 'ഇതുവരെ ലൈക്കുകളില്ല';

  @override
  String get noLikesMessage =>
      'തിരയുന്നത് തുടരൂ — ആരെങ്കിലും നിങ്ങളെ ഇഷ്ടപ്പെട്ടാൽ ഇവിടെ കാണാം.';

  @override
  String superCrushMatchByThem(String name) {
    return '$name നിങ്ങൾക്ക് SuperCrush അയച്ചു';
  }

  @override
  String get superCrushMatchByYou => 'നിങ്ങളുടെ SuperCrush ഫലിച്ചു';
}
