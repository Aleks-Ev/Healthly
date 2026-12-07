import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../state/locale_controller.dart';

/// Тексты интерфейса на английском и турецком — как на сайте (healthly-web/locales/en.ts, tr.ts).
/// Новую строку добавляйте в абстрактный класс S, затем в _En и _Tr — иначе не скомпилируется.
abstract class S {
  const S();

  static S of(BuildContext context) => context.watch<LocaleController>().strings;
  static S read(BuildContext context) => context.read<LocaleController>().strings;

  static S forCode(String code) => code == 'tr' ? const _Tr() : const _En();

  // common
  String get signIn;
  String get logOut;
  String get privacyTagline;
  String get retry;
  String get cancel;
  String get continueLabel;
  String get back;
  String get language;
  String get networkError;
  String get unexpectedError;
  String get comingSoon;
  String get comingSoonText;
  List<String> get monthsShort;

  // welcome (лендинг)
  String get welcomeEyebrow;
  String get welcomeTitle;
  String get welcomeText;
  String get welcomeCta;
  String get welcomeTrust;

  // login
  String get loginTitle;
  String get loginSubtitle;
  String get email;
  String get emailPlaceholder;
  String get password;
  String get passwordPlaceholder;
  String get noAccount;
  String get createAccount;
  String get showPassword;
  String get hidePassword;

  // register
  String get registerTitle;
  String get registerSubtitle;
  String stepOf(int step, int total);
  String get haveAccount;
  String get firstName;
  String get lastName;
  String get namePlaceholder;
  String get newPasswordPlaceholder;
  String get passwordHint;
  String get detailsTitle;
  String get detailsText;
  String get phone;
  String get dateOfBirth;
  String get dateOfBirthPlaceholder;
  String get gender;
  Map<String, String> get genders;
  String get city;
  String get cityPlaceholder;
  String get accessCode;
  String get accessCodeLabel;
  String get marketing;
  String get termsConsent;
  String get medicalConsent;
  String get termsNote;

  // validation
  String get emailRequired;
  String get emailInvalid;
  String get passwordShort;
  String get firstNameRequired;
  String get lastNameRequired;
  String get phoneRequired;
  String get phoneDigits;
  String get dateRequired;
  String get dateTooYoung;
  String get genderRequired;
  String get cityRequired;
  String get consentRequired;
  String get fixFields;

  // navigation
  String get navHome;
  String get navDocuments;
  String get navTrends;
  String get navChat;
  String get navProfile;

  // home
  String hello(String name);
  String get homeSubtitle;
  String get healthlyId;
  String get healthlyIdHint;
  String get healthlyIdScreenText;
  String get bloodTitle;
  String latestResults(String date);
  String get headingGood;
  String get headingAttention;
  String inRange(int count, int total);
  String get withinRange;
  String get outOfRange;
  String get critical;
  String get criticalBanner;
  String get statDocuments;
  String get statResults;
  String get statOutOfRange;
  String get emptyTitle;
  String get emptyText;
  String get bloodFooter;
  String get reference;

  // profile
  String get profileTitle;
  String get height;
  String get weight;
  String get notSet;
  String get cityLabel;
  // documents
  String get uploadReport;
  String get documentsEmptyTitle;
  String get documentsEmptyText;
  String statusLabel(String status);
  String resultsSummary(int results, int abnormal);
  String get notAnalyzedYet;
  String get uploadTitle;
  String get takePhoto;
  String get chooseFromGallery;
  String get choosePdf;
  String get photoTips;
  String get uploadLimits;
  String get uploading;
  String get fileTooLarge;
  String get viewOriginal;
  String get deleteDocument;
  String get deleteConfirmTitle;
  String get deleteConfirmText;
  String get delete;
  String get documentDeleted;
  String uploadedOn(String date);
  String get testResults;
  String get openFileError;

  // AI analysis
  String get aiAnalysis;
  String get analyzeWithAi;
  String get analyzeIntro;
  String get analyzing;
  String get analyzeAgain;
  String get analyzeAgainText;
  String get draftNote;
  String get checkValuesNote;
  String confirmedOn(String date);
  String get checkValue;
  String get unknown;
  String get edited;
  String get checkedThisValue;
  String get testLabel;
  String get valueLabel;
  String get unitLabel;
  String get remove;
  String stillNeedChecking(int count);
  String get editedNote;
  String get confirmSave;
  String get replaceTitle;
  String replaceText(int existing, int confirmed);
  String get replace;
  String get summary;
  String get recommendations;
  String get suggestedSpecialists;
  String get demoNote;
  String get criticalTitle;
  String get possibleCritical;
  String get criticalAction;
  String get aiUnavailable;
  String get valuesSaved;

  // trends
  String get healthOverTime;
  String get periodAll;
  String get period12;
  String get period6;
  String get normalBand;
  String get sampleData;
  String get trendsEmptyTitle;
  String get trendsEmptyText;
  String get needTwoPoints;
  String get noPointsInPeriod;
  String get measurements;
  String changeSince(String delta, String date);

  // chat
  String get chatSubtitle;
  String get chatWelcomeTitle;
  String get chatWelcomeText;
  List<String> get chatSuggestions;
  String get chatPlaceholder;
  String get chatSend;
  String get chatThinking;
  String get chatClear;
  String get chatClearTitle;
  String get chatClearText;
  String get chatDisclaimer;
  String get chatEmergency;
  String get demoMode;
  String get copied;
  String get chatTooLong;

  // care team
  String get careTitle;
  String get careSubtitle;
  String get careWelcomeTitle;
  String get careWelcomeText;
  String get doctor;
  String get laboratory;
  String get actionNeeded;
  String acceptedTitle(String name);
  String shareDoctorText(String name);
  String shareLabText(String name);
  String get share;
  String get allow;
  String get refuse;
  String get careCurrent;
  String get careCurrentEmpty;
  String get sharingDoctor;
  String get sharingLab;
  String since(String date);
  String get stopSharing;
  String get stopTitle;
  String stopDoctorText(String name);
  String stopLabText(String name);
  String get carePending;
  String get withdraw;
  String get careHistory;
  String careStatus(String status);
  String get suggestionsTitle;
  String suggestionsText(String city);
  String get noCity;
  String get doctors;
  String get laboratories;
  String get noDoctors;
  String get noLabs;
  String patientCount(int count);
  String get languagesLabel;
  String get hoursLabel;
  String get phoneLabel;
  String get sendRequest;
  String requestTitle(String name);
  String get requestDoctorText;
  String get requestLabText;
  String get messageLabel;
  String get messagePlaceholder;
  String requestSent(String name);
  String get yourMessage;
  String get noteLabel;
  String get requested;

  // notifications
  String get notificationsTitle;
  String get notificationsEmpty;
  String get markAllRead;
  String notificationTitle(String type, String name, String fallback);
}





class _En extends S {
  const _En();

  @override String get signIn => 'Sign In';
  @override String get logOut => 'Log out';
  @override String get privacyTagline => 'Your health is personal. We keep it that way.';
  @override String get retry => 'Try again';
  @override String get cancel => 'Cancel';
  @override String get continueLabel => 'Continue';
  @override String get back => 'Back';
  @override String get language => 'Language';
  @override String get networkError => 'Can’t reach the server. Check your internet connection and try again.';
  @override String get unexpectedError => 'Something went wrong. Please try again.';
  @override String get comingSoon => 'Coming soon';
  @override String get comingSoonText => 'This section is being built and will appear in the next version of the app.';
  @override List<String> get monthsShort =>
      const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override String get welcomeEyebrow => 'A healthier version of you';
  @override String get welcomeTitle => 'Live Healthily\nEver After';
  @override String get welcomeText =>
      'Understand your body. Find your balance. Build a healthier life, one small step at a time.';
  @override String get welcomeCta => 'Start Your Journey';
  @override String get welcomeTrust => 'Science-led. Human at heart.';

  @override String get loginTitle => 'Welcome back';
  @override String get loginSubtitle => 'Sign in to see your health records and results.';
  @override String get email => 'Email';
  @override String get emailPlaceholder => 'you@example.com';
  @override String get password => 'Password';
  @override String get passwordPlaceholder => 'Enter your password';
  @override String get noAccount => 'New to Healthly?';
  @override String get createAccount => 'Create Account';
  @override String get showPassword => 'Show password';
  @override String get hidePassword => 'Hide password';

  @override String get registerTitle => 'Welcome to Healthly';
  @override String get registerSubtitle =>
      'Understand your health and medical test results easily and plan your next steps.';
  @override String stepOf(int step, int total) => 'Step $step of $total';
  @override String get haveAccount => 'Already have an account?';
  @override String get firstName => 'First name';
  @override String get lastName => 'Last name';
  @override String get namePlaceholder => 'As on your ID';
  @override String get newPasswordPlaceholder => 'Create a password';
  @override String get passwordHint => 'Use at least 8 characters.';
  @override String get detailsTitle => 'A few details for your lab tests';
  @override String get detailsText =>
      'Reference ranges depend on sex and age, and laboratories need a way to reach you.';
  @override String get phone => 'Phone number';
  @override String get dateOfBirth => 'Date of birth';
  @override String get dateOfBirthPlaceholder => 'Select a date';
  @override String get gender => 'Gender';
  @override Map<String, String> get genders => const {'Female': 'Female', 'Male': 'Male', 'Other': 'Other'};
  @override String get city => 'Where will you be testing?';
  @override String get cityPlaceholder => 'Select a city';
  @override String get accessCode => 'Have an access code?';
  @override String get accessCodeLabel => 'Access code (optional)';
  @override String get marketing =>
      'I would like to receive news, health tips and special offers from Healthly. You can unsubscribe at any time.';
  @override String get termsConsent =>
      'I agree to the Privacy Policy, Terms of Service and Request for Lab Results';
  @override String get medicalConsent => 'I agree to the Authorization for Use of Medical Information';
  @override String get termsNote => 'Your data is encrypted and is never shared without your consent.';

  @override String get emailRequired => 'Email is required';
  @override String get emailInvalid => 'Enter a valid email address';
  @override String get passwordShort => 'Password must be at least 8 characters';
  @override String get firstNameRequired => 'First name is required';
  @override String get lastNameRequired => 'Last name is required';
  @override String get phoneRequired => 'Phone number is required';
  @override String get phoneDigits => 'Enter 10 digits after +90';
  @override String get dateRequired => 'Date of birth is required';
  @override String get dateTooYoung => 'You must be at least 18 years old';
  @override String get genderRequired => 'Select your gender';
  @override String get cityRequired => 'Select where you will be testing';
  @override String get consentRequired => 'You must accept to continue';
  @override String get fixFields => 'Please fix the highlighted fields.';

  @override String get navHome => 'Home';
  @override String get navDocuments => 'Documents';
  @override String get navTrends => 'Trends';
  @override String get navChat => 'Healthly AI';
  @override String get navProfile => 'Profile';

  @override String hello(String name) => 'Hello, $name';
  @override String get homeSubtitle => 'Your test results and how they compare to reference ranges.';
  @override String get healthlyId => 'Healthly ID';
  @override String get healthlyIdHint => 'Show it at a partner laboratory';
  @override String get healthlyIdScreenText =>
      'Show this code at a partner laboratory. Staff will scan it to find you and upload your report.';
  @override String get bloodTitle => 'Your blood, decoded';
  @override String latestResults(String date) => 'Latest results · $date';
  @override String get headingGood => 'Good things on the inside.';
  @override String get headingAttention => 'A few things to look at.';
  @override String inRange(int count, int total) => '$count of $total indicators in a healthy range';
  @override String get withinRange => 'Within range';
  @override String get outOfRange => 'Out of range';
  @override String get critical => 'Critical';
  @override String get criticalBanner =>
      'Critical value in your latest results. Contact your doctor right away or seek urgent medical care.';
  @override String get statDocuments => 'Documents';
  @override String get statResults => 'Results';
  @override String get statOutOfRange => 'Out of range';
  @override String get emptyTitle => 'No lab results yet';
  @override String get emptyText =>
      'Upload your first lab report and your indicators will appear here.';
  @override String get bloodFooter => 'Clear results. Expert context. Your next step, made simple.';
  @override String get reference => 'Reference';

  @override String get profileTitle => 'Profile';
  @override String get height => 'Height';
  @override String get weight => 'Weight';
  @override String get notSet => 'Not set';
  @override String get cityLabel => 'City';
  @override String get uploadReport => 'Upload report';
  @override String get documentsEmptyTitle => 'No documents yet';
  @override String get documentsEmptyText =>
      'Upload a lab report as a PDF or take a photo of it. AI will read the values and compare them with reference ranges.';
  @override String statusLabel(String status) => switch (status) {
        'Pending' => 'Uploaded',
        'Processing' => 'In review',
        'Completed' => 'Completed',
        'Error' => 'Error',
        _ => status,
      };
  @override String resultsSummary(int results, int abnormal) =>
      '$results result${results == 1 ? '' : 's'}${abnormal > 0 ? ' · $abnormal out of range' : ''}';
  @override String get notAnalyzedYet => 'Not analyzed yet';
  @override String get uploadTitle => 'Add a lab report';
  @override String get takePhoto => 'Take a photo';
  @override String get chooseFromGallery => 'Choose from gallery';
  @override String get choosePdf => 'Choose a PDF file';
  @override String get photoTips => 'For a clear photo: good light, the page flat and filling the frame, in focus.';
  @override String get uploadLimits => 'PDF, JPG or PNG, up to 10 MB';
  @override String get uploading => 'Uploading…';
  @override String get fileTooLarge => 'The file is larger than 10 MB.';
  @override String get viewOriginal => 'View original';
  @override String get deleteDocument => 'Delete document';
  @override String get deleteConfirmTitle => 'Delete this document?';
  @override String get deleteConfirmText => 'The file and its test results will be deleted. This can’t be undone.';
  @override String get delete => 'Delete';
  @override String get documentDeleted => 'Document deleted';
  @override String uploadedOn(String date) => 'Uploaded $date';
  @override String get testResults => 'Test results';
  @override String get openFileError => 'Couldn’t open the file on this phone.';

  @override String get aiAnalysis => 'AI analysis';
  @override String get analyzeWithAi => 'Analyze with AI';
  @override String get analyzeIntro =>
      'AI reads the report, finds your indicators and compares them with reference ranges for your age and sex.';
  @override String get analyzing => 'Reading the report and analyzing the values. This can take up to a minute…';
  @override String get analyzeAgain => 'Analyze again';
  @override String get analyzeAgainText =>
      'The report will be read by the AI again and the current analysis will be replaced. Saved test results stay until you confirm the new analysis.';
  @override String get draftNote =>
      'Draft. Compare each value with the original report, fix anything that was read incorrectly and remove rows that are not test results. Then confirm to save the values.';
  @override String get checkValuesNote => 'Values marked “Check value” must be checked first.';
  @override String confirmedOn(String date) =>
      'Confirmed on $date. The checked values are saved in your test results and health history.';
  @override String get checkValue => 'Check value';
  @override String get unknown => 'Unknown';
  @override String get edited => 'Edited';
  @override String get checkedThisValue => 'I checked this value against the report';
  @override String get testLabel => 'Test';
  @override String get valueLabel => 'Value';
  @override String get unitLabel => 'Unit';
  @override String get remove => 'Remove';
  @override String stillNeedChecking(int count) =>
      count == 1 ? '1 value still needs checking.' : '$count values still need checking.';
  @override String get editedNote => 'Edited values are evaluated against the norms again when you save.';
  @override String get confirmSave => 'Confirm & save';
  @override String get replaceTitle => 'Replace test results';
  @override String replaceText(int existing, int confirmed) =>
      'This document already has $existing test result${existing == 1 ? '' : 's'}. They will be replaced by the $confirmed confirmed value${confirmed == 1 ? '' : 's'}.';
  @override String get replace => 'Replace';
  @override String get summary => 'Summary';
  @override String get recommendations => 'Recommendations';
  @override String get suggestedSpecialists => 'Suggested specialists';
  @override String get demoNote => 'Demo mode: the values above are generated, not read from the file.';
  @override String get criticalTitle => 'Critical value';
  @override String get possibleCritical => 'Possible critical value — check it against the original report';
  @override String get criticalAction => 'Contact your doctor right away or seek urgent medical care.';
  @override String get aiUnavailable => 'AI analysis is unavailable right now. Please try again later.';
  @override String get valuesSaved => 'Values saved to your health history';

  @override String get healthOverTime => 'Your health over time';
  @override String get periodAll => 'All time';
  @override String get period12 => '12 months';
  @override String get period6 => '6 months';
  @override String get normalBand => 'Normal';
  @override String get sampleData => 'Sample data';
  @override String get trendsEmptyTitle => 'Progress, not perfection';
  @override String get trendsEmptyText =>
      'Charts appear once an indicator has at least two measurements. Upload reports from different dates to see how your values change.';
  @override String get needTwoPoints => 'Only one measurement so far. Upload another report to see the trend.';
  @override String get noPointsInPeriod => 'Not enough measurements in this period.';
  @override String get measurements => 'Measurements';
  @override String changeSince(String delta, String date) => '$delta since $date';

  @override String get chatSubtitle => 'Ask about your health, your lab results or how Healthly works.';
  @override String get chatWelcomeTitle => 'How can I help today?';
  @override String get chatWelcomeText =>
      'I can explain your lab results, help you decide where to get care, share evidence-based nutrition and activity guidance, and answer questions about Healthly.';
  @override List<String> get chatSuggestions => const [
        'What do my latest results mean?',
        'I burned my hand — what should I do?',
        'How many calories do I need per day?',
        'Which partner labs are in Istanbul?',
      ];
  @override String get chatPlaceholder => 'Write a message…';
  @override String get chatSend => 'Send';
  @override String get chatThinking => 'Healthly AI is thinking…';
  @override String get chatClear => 'Clear chat';
  @override String get chatClearTitle => 'Clear the chat?';
  @override String get chatClearText => 'All messages in this conversation will be deleted. This cannot be undone.';
  @override String get chatDisclaimer =>
      'Healthly AI can make mistakes. Always verify medical information and consult a qualified doctor.';
  @override String get chatEmergency => 'In an emergency call 112 or go to the nearest Emergency Department.';
  @override String get demoMode => 'Demo mode';
  @override String get copied => 'Copied';
  @override String get chatTooLong => 'Up to 2,000 characters';

  @override String get careTitle => 'Your care team';
  @override String get careSubtitle => 'Choose a doctor and a laboratory in your city. Nothing is shared until you confirm.';
  @override String get careWelcomeTitle => 'Let’s build your care team';
  @override String get careWelcomeText =>
      'Pick a doctor who will follow your results and a laboratory where you will test. They answer your request, and only then you decide what to share.';
  @override String get doctor => 'Doctor';
  @override String get laboratory => 'Laboratory';
  @override String get actionNeeded => 'Waiting for your decision';
  @override String acceptedTitle(String name) => '$name accepted your request';
  @override String shareDoctorText(String name) =>
      'Share your medical records with $name? Your doctor will see your documents, results and trends. You can stop sharing at any time.';
  @override String shareLabText(String name) =>
      'Allow $name to add new lab results to your account? The laboratory does not see your medical records.';
  @override String get share => 'Share my records';
  @override String get allow => 'Allow';
  @override String get refuse => 'Not now';
  @override String get careCurrent => 'Your doctors and laboratories';
  @override String get careCurrentEmpty => 'No one yet — choose from the suggestions below.';
  @override String get sharingDoctor => 'Sees your records';
  @override String get sharingLab => 'Can add your lab results';
  @override String since(String date) => 'since $date';
  @override String get stopSharing => 'Stop sharing';
  @override String get stopTitle => 'Stop sharing?';
  @override String stopDoctorText(String name) =>
      '$name will lose access to your records immediately. You can send a new request later.';
  @override String stopLabText(String name) => '$name will no longer be able to add results to your account.';
  @override String get carePending => 'Requests sent';
  @override String get withdraw => 'Withdraw';
  @override String get careHistory => 'History';
  @override String careStatus(String status) => switch (status) {
        'Requested' => 'Waiting for an answer',
        'Accepted' => 'Your decision needed',
        'Active' => 'Connected',
        'Declined' => 'Declined',
        'Cancelled' => 'Cancelled',
        'Ended' => 'Ended',
        _ => status,
      };
  @override String get suggestionsTitle => 'Suggested for you';
  @override String suggestionsText(String city) =>
      'In $city. Doctors and laboratories with fewer patients are shown first, so you get more attention.';
  @override String get noCity => 'Choose your city to see doctors and laboratories nearby.';
  @override String get doctors => 'Doctors';
  @override String get laboratories => 'Laboratories';
  @override String get noDoctors => 'No doctors in this city are accepting new patients right now.';
  @override String get noLabs => 'No laboratories in this city are accepting new patients right now.';
  @override String patientCount(int count) =>
      count == 0 ? 'Accepting new patients' : '$count ${count == 1 ? 'patient' : 'patients'} on Healthly';
  @override String get languagesLabel => 'Languages';
  @override String get hoursLabel => 'Hours';
  @override String get phoneLabel => 'Phone';
  @override String get sendRequest => 'Send request';
  @override String requestTitle(String name) => 'Request $name';
  @override String get requestDoctorText =>
      'The doctor sees your name, age, sex, city and your message. Your medical records stay private until you confirm.';
  @override String get requestLabText =>
      'The laboratory sees your name, age, sex and city. It never sees your medical records — it only adds new results.';
  @override String get messageLabel => 'Message (optional)';
  @override String get messagePlaceholder => 'For example: I would like help understanding my thyroid results.';
  @override String requestSent(String name) =>
      'Request sent to $name. You will get a notification when they answer.';
  @override String get yourMessage => 'Your message';
  @override String get noteLabel => 'Note';
  @override String get requested => 'Request sent';

  @override String get notificationsTitle => 'Notifications';
  @override String get notificationsEmpty => 'No notifications yet.';
  @override String get markAllRead => 'Mark all as read';
  @override String notificationTitle(String type, String name, String fallback) => switch (type) {
        'CareRequestReceived' => 'New request from $name',
        'CareRequestAccepted' => '$name accepted your request',
        'CareRequestDeclined' => '$name declined your request',
        'CareSharingConfirmed' => '$name confirmed the connection',
        'CareConnectionEnded' => '$name ended the connection',
        _ => fallback,
      };
}





// Перевод взят с сайта там, где строка совпадает; новые строки переведены разработчиком —
// стоит показать носителю языка.
class _Tr extends S {
  const _Tr();

  @override String get signIn => 'Giriş Yap';
  @override String get logOut => 'Çıkış yap';
  @override String get privacyTagline => 'Sağlığınız size özel. Öyle kalmasını sağlıyoruz.';
  @override String get retry => 'Tekrar dene';
  @override String get cancel => 'İptal';
  @override String get continueLabel => 'Devam';
  @override String get back => 'Geri';
  @override String get language => 'Dil';
  @override String get networkError => 'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edip tekrar deneyin.';
  @override String get unexpectedError => 'Bir şeyler ters gitti. Lütfen tekrar deneyin.';
  @override String get comingSoon => 'Yakında';
  @override String get comingSoonText => 'Bu bölüm hazırlanıyor ve uygulamanın bir sonraki sürümünde yer alacak.';
  @override List<String> get monthsShort =>
      const ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

  @override String get welcomeEyebrow => 'Daha sağlıklı bir siz';
  @override String get welcomeTitle => 'Sağlıkla\nMutlu Yaşayın';
  @override String get welcomeText =>
      'Bedeninizi anlayın. Dengenizi bulun. Daha sağlıklı bir hayatı adım adım kurun.';
  @override String get welcomeCta => 'Yolculuğa Başla';
  @override String get welcomeTrust => 'Bilime dayalı. Özünde insan.';

  @override String get loginTitle => 'Tekrar hoş geldiniz';
  @override String get loginSubtitle => 'Sağlık kayıtlarınızı ve sonuçlarınızı görmek için giriş yapın.';
  @override String get email => 'E-posta';
  @override String get emailPlaceholder => 'siz@ornek.com';
  @override String get password => 'Şifre';
  @override String get passwordPlaceholder => 'Şifrenizi girin';
  @override String get noAccount => 'Healthly’de yeni misiniz?';
  @override String get createAccount => 'Hesap Oluştur';
  @override String get showPassword => 'Şifreyi göster';
  @override String get hidePassword => 'Şifreyi gizle';

  @override String get registerTitle => 'Healthly’ye hoş geldiniz';
  @override String get registerSubtitle =>
      'Sağlığınızı ve tahlil sonuçlarınızı kolayca anlayın, sonraki adımlarınızı planlayın.';
  @override String stepOf(int step, int total) => 'Adım $step / $total';
  @override String get haveAccount => 'Zaten hesabınız var mı?';
  @override String get firstName => 'Ad';
  @override String get lastName => 'Soyad';
  @override String get namePlaceholder => 'Kimliğinizdeki gibi';
  @override String get newPasswordPlaceholder => 'Bir şifre oluşturun';
  @override String get passwordHint => 'En az 8 karakter kullanın.';
  @override String get detailsTitle => 'Tahlilleriniz için birkaç bilgi';
  @override String get detailsText =>
      'Referans aralıklar cinsiyet ve yaşa bağlıdır; laboratuvarların da size ulaşabilmesi gerekir.';
  @override String get phone => 'Telefon numarası';
  @override String get dateOfBirth => 'Doğum tarihi';
  @override String get dateOfBirthPlaceholder => 'Bir tarih seçin';
  @override String get gender => 'Cinsiyet';
  @override Map<String, String> get genders => const {'Female': 'Kadın', 'Male': 'Erkek', 'Other': 'Diğer'};
  @override String get city => 'Testi nerede yaptıracaksınız?';
  @override String get cityPlaceholder => 'Bir şehir seçin';
  @override String get accessCode => 'Erişim kodunuz var mı?';
  @override String get accessCodeLabel => 'Erişim kodu (isteğe bağlı)';
  @override String get marketing =>
      'Healthly’den haberler, sağlık ipuçları ve özel teklifler almak istiyorum. İstediğim zaman abonelikten çıkabilirim.';
  @override String get termsConsent =>
      'Gizlilik Politikası, Hizmet Koşulları ve Tahlil Sonuçları Talebi’ni kabul ediyorum';
  @override String get medicalConsent => 'Tıbbi Bilgilerin Kullanımına İlişkin İzin’i kabul ediyorum';
  @override String get termsNote => 'Verileriniz şifrelenir ve onayınız olmadan asla paylaşılmaz.';

  @override String get emailRequired => 'E-posta gerekli';
  @override String get emailInvalid => 'Geçerli bir e-posta adresi girin';
  @override String get passwordShort => 'Şifre en az 8 karakter olmalı';
  @override String get firstNameRequired => 'Ad gerekli';
  @override String get lastNameRequired => 'Soyad gerekli';
  @override String get phoneRequired => 'Telefon numarası gerekli';
  @override String get phoneDigits => '+90’dan sonra 10 rakam girin';
  @override String get dateRequired => 'Doğum tarihi gerekli';
  @override String get dateTooYoung => 'En az 18 yaşında olmalısınız';
  @override String get genderRequired => 'Cinsiyetinizi seçin';
  @override String get cityRequired => 'Testi nerede yaptıracağınızı seçin';
  @override String get consentRequired => 'Devam etmek için onaylamanız gerekir';
  @override String get fixFields => 'Lütfen işaretli alanları düzeltin.';

  @override String get navHome => 'Ana sayfa';
  @override String get navDocuments => 'Belgeler';
  @override String get navTrends => 'Trendler';
  @override String get navChat => 'Healthly AI';
  @override String get navProfile => 'Profil';

  @override String hello(String name) => 'Merhaba, $name';
  @override String get homeSubtitle => 'Tahlil sonuçlarınız ve referans aralıklarla karşılaştırması.';
  @override String get healthlyId => 'Healthly ID';
  @override String get healthlyIdHint => 'Anlaşmalı laboratuvarda gösterin';
  @override String get healthlyIdScreenText =>
      'Bu kodu anlaşmalı laboratuvarda gösterin. Personel kodu tarayarak sizi bulur ve raporunuzu yükler.';
  @override String get bloodTitle => 'Kanınız, anlaşılır dilde';
  @override String latestResults(String date) => 'Son sonuçlar · $date';
  @override String get headingGood => 'İçeride her şey yolunda.';
  @override String get headingAttention => 'Bakılması gereken birkaç şey var.';
  @override String inRange(int count, int total) => '$total göstergeden $count tanesi sağlıklı aralıkta';
  @override String get withinRange => 'Aralıkta';
  @override String get outOfRange => 'Aralık dışında';
  @override String get critical => 'Kritik';
  @override String get criticalBanner =>
      'Son sonuçlarınızda kritik bir değer var. Hemen doktorunuzla iletişime geçin veya acil tıbbi yardım alın.';
  @override String get statDocuments => 'Belgeler';
  @override String get statResults => 'Sonuçlar';
  @override String get statOutOfRange => 'Aralık dışı';
  @override String get emptyTitle => 'Henüz tahlil sonucu yok';
  @override String get emptyText => 'İlk tahlil raporunuzu yükleyin, göstergeleriniz burada görünecek.';
  @override String get bloodFooter => 'Net sonuçlar. Uzman bağlamı. Bir sonraki adımınız, sadeleşmiş haliyle.';
  @override String get reference => 'Referans';

  @override String get profileTitle => 'Profil';
  @override String get height => 'Boy';
  @override String get weight => 'Kilo';
  @override String get notSet => 'Belirtilmedi';
  @override String get cityLabel => 'Şehir';
  @override String get uploadReport => 'Rapor yükle';
  @override String get documentsEmptyTitle => 'Henüz belge yok';
  @override String get documentsEmptyText =>
      'Tahlil raporunuzu PDF olarak yükleyin veya fotoğrafını çekin. Yapay zekâ değerleri okuyup referans aralıklarla karşılaştırır.';
  @override String statusLabel(String status) => switch (status) {
        'Pending' => 'Yüklendi',
        'Processing' => 'İnceleniyor',
        'Completed' => 'Tamamlandı',
        'Error' => 'Hata',
        _ => status,
      };
  @override String resultsSummary(int results, int abnormal) =>
      '$results sonuç${abnormal > 0 ? ' · $abnormal aralık dışı' : ''}';
  @override String get notAnalyzedYet => 'Henüz analiz edilmedi';
  @override String get uploadTitle => 'Tahlil raporu ekle';
  @override String get takePhoto => 'Fotoğraf çek';
  @override String get chooseFromGallery => 'Galeriden seç';
  @override String get choosePdf => 'PDF dosyası seç';
  @override String get photoTips => 'Net bir fotoğraf için: iyi ışık, sayfa düz ve kadrajı dolduruyor, odak net.';
  @override String get uploadLimits => 'PDF, JPG veya PNG, en fazla 10 MB';
  @override String get uploading => 'Yükleniyor…';
  @override String get fileTooLarge => 'Dosya 10 MB’tan büyük.';
  @override String get viewOriginal => 'Orijinali görüntüle';
  @override String get deleteDocument => 'Belgeyi sil';
  @override String get deleteConfirmTitle => 'Bu belge silinsin mi?';
  @override String get deleteConfirmText => 'Dosya ve tahlil sonuçları silinecek. Bu işlem geri alınamaz.';
  @override String get delete => 'Sil';
  @override String get documentDeleted => 'Belge silindi';
  @override String uploadedOn(String date) => 'Yüklenme: $date';
  @override String get testResults => 'Tahlil sonuçları';
  @override String get openFileError => 'Dosya bu telefonda açılamadı.';

  @override String get aiAnalysis => 'Yapay zekâ analizi';
  @override String get analyzeWithAi => 'Yapay zekâ ile analiz et';
  @override String get analyzeIntro =>
      'Yapay zekâ raporu okur, göstergelerinizi bulur ve yaşınıza ve cinsiyetinize uygun referans aralıklarla karşılaştırır.';
  @override String get analyzing => 'Rapor okunuyor ve değerler analiz ediliyor. Bu bir dakika kadar sürebilir…';
  @override String get analyzeAgain => 'Yeniden analiz et';
  @override String get analyzeAgainText =>
      'Rapor yapay zekâ tarafından yeniden okunacak ve mevcut analiz değiştirilecek. Kayıtlı sonuçlar, yeni analizi onaylayana kadar kalır.';
  @override String get draftNote =>
      'Taslak. Her değeri orijinal raporla karşılaştırın, yanlış okunanları düzeltin ve tahlil sonucu olmayan satırları kaldırın. Ardından değerleri kaydetmek için onaylayın.';
  @override String get checkValuesNote => '“Değeri kontrol edin” işaretli değerler önce kontrol edilmelidir.';
  @override String confirmedOn(String date) =>
      '$date tarihinde onaylandı. Kontrol edilen değerler tahlil sonuçlarınıza ve sağlık geçmişinize kaydedildi.';
  @override String get checkValue => 'Değeri kontrol edin';
  @override String get unknown => 'Bilinmiyor';
  @override String get edited => 'Düzenlendi';
  @override String get checkedThisValue => 'Bu değeri raporla karşılaştırdım';
  @override String get testLabel => 'Test';
  @override String get valueLabel => 'Değer';
  @override String get unitLabel => 'Birim';
  @override String get remove => 'Kaldır';
  @override String stillNeedChecking(int count) => '$count değerin hâlâ kontrol edilmesi gerekiyor.';
  @override String get editedNote => 'Düzenlenen değerler kaydederken normlara göre yeniden değerlendirilir.';
  @override String get confirmSave => 'Onayla ve kaydet';
  @override String get replaceTitle => 'Tahlil sonuçlarını değiştir';
  @override String replaceText(int existing, int confirmed) =>
      'Bu belgede zaten $existing tahlil sonucu var. Bunlar onaylanan $confirmed değerle değiştirilecek.';
  @override String get replace => 'Değiştir';
  @override String get summary => 'Özet';
  @override String get recommendations => 'Öneriler';
  @override String get suggestedSpecialists => 'Önerilen uzmanlar';
  @override String get demoNote => 'Demo modu: yukarıdaki değerler dosyadan okunmadı, örnek olarak üretildi.';
  @override String get criticalTitle => 'Kritik değer';
  @override String get possibleCritical => 'Olası kritik değer — orijinal raporla karşılaştırın';
  @override String get criticalAction => 'Hemen doktorunuzla iletişime geçin veya acil tıbbi yardım alın.';
  @override String get aiUnavailable => 'Yapay zekâ analizi şu anda kullanılamıyor. Lütfen daha sonra tekrar deneyin.';
  @override String get valuesSaved => 'Değerler sağlık geçmişinize kaydedildi';

  @override String get healthOverTime => 'Zaman içinde sağlığınız';
  @override String get periodAll => 'Tümü';
  @override String get period12 => '12 ay';
  @override String get period6 => '6 ay';
  @override String get normalBand => 'Normal';
  @override String get sampleData => 'Örnek veri';
  @override String get trendsEmptyTitle => 'Mükemmellik değil, ilerleme';
  @override String get trendsEmptyText =>
      'Bir göstergenin en az iki ölçümü olduğunda grafikler görünür. Değerlerinizin nasıl değiştiğini görmek için farklı tarihlerdeki raporları yükleyin.';
  @override String get needTwoPoints => 'Şimdilik tek ölçüm var. Eğilimi görmek için başka bir rapor yükleyin.';
  @override String get noPointsInPeriod => 'Bu dönemde yeterli ölçüm yok.';
  @override String get measurements => 'Ölçümler';
  @override String changeSince(String delta, String date) => '$date tarihinden beri $delta';

  @override String get chatSubtitle => 'Sağlığınız, tahlil sonuçlarınız veya Healthly’nin nasıl çalıştığı hakkında sorun.';
  @override String get chatWelcomeTitle => 'Bugün size nasıl yardımcı olabilirim?';
  @override String get chatWelcomeText =>
      'Tahlil sonuçlarınızı açıklayabilir, nereye başvuracağınıza karar vermenize yardım edebilir, bilimsel kanıta dayalı beslenme ve egzersiz önerileri verebilir ve Healthly ile ilgili sorularınızı yanıtlayabilirim.';
  @override List<String> get chatSuggestions => const [
        'Son sonuçlarım ne anlama geliyor?',
        'Elimi yaktım — ne yapmalıyım?',
        'Günde kaç kaloriye ihtiyacım var?',
        'İstanbul’daki anlaşmalı laboratuvarlar hangileri?',
      ];
  @override String get chatPlaceholder => 'Bir mesaj yazın…';
  @override String get chatSend => 'Gönder';
  @override String get chatThinking => 'Healthly AI düşünüyor…';
  @override String get chatClear => 'Sohbeti temizle';
  @override String get chatClearTitle => 'Sohbet temizlensin mi?';
  @override String get chatClearText => 'Bu sohbetteki tüm mesajlar silinecek. Bu işlem geri alınamaz.';
  @override String get chatDisclaimer =>
      'Healthly AI hata yapabilir. Tıbbi bilgileri her zaman doğrulayın ve yetkin bir doktora danışın.';
  @override String get chatEmergency => 'Acil bir durumda 112’yi arayın veya en yakın Acil Servise gidin.';
  @override String get demoMode => 'Demo modu';
  @override String get copied => 'Kopyalandı';
  @override String get chatTooLong => 'En fazla 2.000 karakter';

  @override String get careTitle => 'Sağlık ekibiniz';
  @override String get careSubtitle => 'Şehrinizde bir doktor ve bir laboratuvar seçin. Siz onaylamadan hiçbir şey paylaşılmaz.';
  @override String get careWelcomeTitle => 'Sağlık ekibinizi oluşturalım';
  @override String get careWelcomeText =>
      'Sonuçlarınızı takip edecek bir doktor ve test yaptıracağınız bir laboratuvar seçin. Talebinize yanıt verirler; neyi paylaşacağınıza ancak ondan sonra siz karar verirsiniz.';
  @override String get doctor => 'Doktor';
  @override String get laboratory => 'Laboratuvar';
  @override String get actionNeeded => 'Kararınızı bekliyor';
  @override String acceptedTitle(String name) => '$name talebinizi kabul etti';
  @override String shareDoctorText(String name) =>
      'Tıbbi kayıtlarınızı $name ile paylaşmak ister misiniz? Doktorunuz belgelerinizi, sonuçlarınızı ve grafiklerinizi görür. Paylaşımı istediğiniz zaman durdurabilirsiniz.';
  @override String shareLabText(String name) =>
      '$name hesabınıza yeni tahlil sonuçları ekleyebilsin mi? Laboratuvar tıbbi kayıtlarınızı görmez.';
  @override String get share => 'Kayıtlarımı paylaş';
  @override String get allow => 'İzin ver';
  @override String get refuse => 'Şimdi değil';
  @override String get careCurrent => 'Doktorlarınız ve laboratuvarlarınız';
  @override String get careCurrentEmpty => 'Henüz kimse yok — aşağıdaki önerilerden seçin.';
  @override String get sharingDoctor => 'Kayıtlarınızı görüyor';
  @override String get sharingLab => 'Sonuç ekleyebilir';
  @override String since(String date) => '$date tarihinden beri';
  @override String get stopSharing => 'Paylaşımı durdur';
  @override String get stopTitle => 'Paylaşım durdurulsun mu?';
  @override String stopDoctorText(String name) =>
      '$name kayıtlarınıza erişimini hemen kaybeder. Daha sonra yeni bir talep gönderebilirsiniz.';
  @override String stopLabText(String name) => '$name artık hesabınıza sonuç ekleyemez.';
  @override String get carePending => 'Gönderilen talepler';
  @override String get withdraw => 'Geri çek';
  @override String get careHistory => 'Geçmiş';
  @override String careStatus(String status) => switch (status) {
        'Requested' => 'Yanıt bekleniyor',
        'Accepted' => 'Kararınız gerekiyor',
        'Active' => 'Bağlı',
        'Declined' => 'Reddedildi',
        'Cancelled' => 'İptal edildi',
        'Ended' => 'Sonlandırıldı',
        _ => status,
      };
  @override String get suggestionsTitle => 'Size önerilenler';
  @override String suggestionsText(String city) =>
      '$city şehrinde. Daha az hastası olan doktor ve laboratuvarlar önce gösterilir; böylece size daha çok zaman ayrılır.';
  @override String get noCity => 'Yakınınızdaki doktor ve laboratuvarları görmek için şehrinizi seçin.';
  @override String get doctors => 'Doktorlar';
  @override String get laboratories => 'Laboratuvarlar';
  @override String get noDoctors => 'Bu şehirde şu anda yeni hasta kabul eden doktor yok.';
  @override String get noLabs => 'Bu şehirde şu anda yeni hasta kabul eden laboratuvar yok.';
  @override String patientCount(int count) => count == 0 ? 'Yeni hasta kabul ediyor' : 'Healthly’de $count hasta';
  @override String get languagesLabel => 'Diller';
  @override String get hoursLabel => 'Çalışma saatleri';
  @override String get phoneLabel => 'Telefon';
  @override String get sendRequest => 'Talep gönder';
  @override String requestTitle(String name) => '$name için talep';
  @override String get requestDoctorText =>
      'Doktor adınızı, yaşınızı, cinsiyetinizi, şehrinizi ve mesajınızı görür. Tıbbi kayıtlarınız siz onaylayana kadar gizli kalır.';
  @override String get requestLabText =>
      'Laboratuvar adınızı, yaşınızı, cinsiyetinizi ve şehrinizi görür. Tıbbi kayıtlarınızı asla görmez — yalnızca yeni sonuç ekler.';
  @override String get messageLabel => 'Mesaj (isteğe bağlı)';
  @override String get messagePlaceholder => 'Örneğin: Tiroid sonuçlarımı anlamak için yardım istiyorum.';
  @override String requestSent(String name) => 'Talep $name adresine gönderildi. Yanıt verdiğinde bildirim alacaksınız.';
  @override String get yourMessage => 'Mesajınız';
  @override String get noteLabel => 'Not';
  @override String get requested => 'Talep gönderildi';

  @override String get notificationsTitle => 'Bildirimler';
  @override String get notificationsEmpty => 'Henüz bildirim yok.';
  @override String get markAllRead => 'Tümünü okundu say';
  @override String notificationTitle(String type, String name, String fallback) => switch (type) {
        'CareRequestReceived' => '$name size bir talep gönderdi',
        'CareRequestAccepted' => '$name talebinizi kabul etti',
        'CareRequestDeclined' => '$name talebinizi reddetti',
        'CareSharingConfirmed' => '$name bağlantıyı onayladı',
        'CareConnectionEnded' => '$name bağlantıyı sonlandırdı',
        _ => fallback,
      };
}




