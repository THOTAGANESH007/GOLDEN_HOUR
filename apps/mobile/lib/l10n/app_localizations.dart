import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('hi')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Every Second Counts'**
  String get appTagline;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings & Privacy'**
  String get settingsTitle;

  /// No description provided for @appearanceAndTheme.
  ///
  /// In en, this message translates to:
  /// **'APPEARANCE & THEME'**
  String get appearanceAndTheme;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeMode;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get systemDefault;

  /// No description provided for @daylightLight.
  ///
  /// In en, this message translates to:
  /// **'Daylight Light'**
  String get daylightLight;

  /// No description provided for @highContrastDark.
  ///
  /// In en, this message translates to:
  /// **'High-Contrast Dark'**
  String get highContrastDark;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent Color'**
  String get accentColor;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select app display language'**
  String get languageSubtitle;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi (हिंदी)'**
  String get hindi;

  /// No description provided for @spanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish (Español)'**
  String get spanish;

  /// No description provided for @emergencySafetyProtocols.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY SAFETY PROTOCOLS'**
  String get emergencySafetyProtocols;

  /// No description provided for @offlineSafetyGuides.
  ///
  /// In en, this message translates to:
  /// **'Offline Emergency Safety Guides'**
  String get offlineSafetyGuides;

  /// No description provided for @offlineSafetyGuidesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step guidance available without internet'**
  String get offlineSafetyGuidesSubtitle;

  /// No description provided for @safetyContactGroups.
  ///
  /// In en, this message translates to:
  /// **'Safety Contact Groups'**
  String get safetyContactGroups;

  /// No description provided for @safetyContactGroupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organize contacts & broadcast emergency alerts'**
  String get safetyContactGroupsSubtitle;

  /// No description provided for @liveEmergencyRadar.
  ///
  /// In en, this message translates to:
  /// **'Live Emergency Radar & Map'**
  String get liveEmergencyRadar;

  /// No description provided for @liveEmergencyRadarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Real-time responder radar & safe-zone alerts'**
  String get liveEmergencyRadarSubtitle;

  /// No description provided for @legalAndCompliance.
  ///
  /// In en, this message translates to:
  /// **'LEGAL & COMPLIANCE (INDIA DPDPA)'**
  String get legalAndCompliance;

  /// No description provided for @dpdpaPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'DPDPA 2023 Privacy Policy'**
  String get dpdpaPolicyTitle;

  /// No description provided for @dpdpaPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Purpose limitation, data minimization, consent records'**
  String get dpdpaPolicySubtitle;

  /// No description provided for @emergencyResponderDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Emergency Responder Disclaimer'**
  String get emergencyResponderDisclaimer;

  /// No description provided for @emergencyResponderDisclaimerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Good Samaritan protection and emergency response rules'**
  String get emergencyResponderDisclaimerSubtitle;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @termsOfServiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour platform terms and limitations'**
  String get termsOfServiceSubtitle;

  /// No description provided for @accountActions.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT ACTIONS'**
  String get accountActions;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOut;

  /// No description provided for @logOutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this device. Your emergency QR will remain active.'**
  String get logOutSubtitle;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'DPDPA Right to Erasure: Permanently delete all profile and emergency data'**
  String get deleteAccountSubtitle;

  /// No description provided for @understood.
  ///
  /// In en, this message translates to:
  /// **'Understood'**
  String get understood;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @emergencyHelplines.
  ///
  /// In en, this message translates to:
  /// **'Emergency Helplines'**
  String get emergencyHelplines;

  /// No description provided for @emergencySos.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS'**
  String get emergencySos;

  /// No description provided for @bloodGroup.
  ///
  /// In en, this message translates to:
  /// **'Blood Group'**
  String get bloodGroup;

  /// No description provided for @allergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get allergies;

  /// No description provided for @medicalConditions.
  ///
  /// In en, this message translates to:
  /// **'Health Conditions'**
  String get medicalConditions;

  /// No description provided for @activeMedications.
  ///
  /// In en, this message translates to:
  /// **'Active Medications'**
  String get activeMedications;

  /// No description provided for @emergencyContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contacts'**
  String get emergencyContacts;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get tabHealth;

  /// No description provided for @tabSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get tabSafety;

  /// No description provided for @tabAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get tabAccount;

  /// No description provided for @hubHealthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your medical information, records and care'**
  String get hubHealthSubtitle;

  /// No description provided for @hubSectionMedicalProfile.
  ///
  /// In en, this message translates to:
  /// **'Medical profile'**
  String get hubSectionMedicalProfile;

  /// No description provided for @hubSectionRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get hubSectionRecords;

  /// No description provided for @hubSectionCare.
  ///
  /// In en, this message translates to:
  /// **'Care'**
  String get hubSectionCare;

  /// No description provided for @hubMedicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Medical details'**
  String get hubMedicalDetails;

  /// No description provided for @hubMedicalDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blood group, allergies, conditions, medications'**
  String get hubMedicalDetailsSubtitle;

  /// No description provided for @hubEmergencyIdCard.
  ///
  /// In en, this message translates to:
  /// **'Emergency ID card'**
  String get hubEmergencyIdCard;

  /// No description provided for @hubEmergencyIdCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A wallet card responders can read'**
  String get hubEmergencyIdCardSubtitle;

  /// No description provided for @hubInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get hubInsurance;

  /// No description provided for @hubInsuranceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Policy details for hospital admission'**
  String get hubInsuranceSubtitle;

  /// No description provided for @hubDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents & reports'**
  String get hubDocuments;

  /// No description provided for @hubDocumentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions, lab reports and scans'**
  String get hubDocumentsSubtitle;

  /// No description provided for @hubHealthReport.
  ///
  /// In en, this message translates to:
  /// **'Health report (PDF)'**
  String get hubHealthReport;

  /// No description provided for @hubHealthReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export a summary to share with a doctor'**
  String get hubHealthReportSubtitle;

  /// No description provided for @hubTimeline.
  ///
  /// In en, this message translates to:
  /// **'Health & safety timeline'**
  String get hubTimeline;

  /// No description provided for @hubTimelineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Incidents, scans and updates over time'**
  String get hubTimelineSubtitle;

  /// No description provided for @hubReminders.
  ///
  /// In en, this message translates to:
  /// **'Medication reminders'**
  String get hubReminders;

  /// No description provided for @hubRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Never miss a dose'**
  String get hubRemindersSubtitle;

  /// No description provided for @hubSafetySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get help fast and stay prepared'**
  String get hubSafetySubtitle;

  /// No description provided for @hubSectionGetHelp.
  ///
  /// In en, this message translates to:
  /// **'Get help now'**
  String get hubSectionGetHelp;

  /// No description provided for @hubSectionBePrepared.
  ///
  /// In en, this message translates to:
  /// **'Be prepared'**
  String get hubSectionBePrepared;

  /// No description provided for @hubSectionActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get hubSectionActivity;

  /// No description provided for @hubSosHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold the SOS button for 3 seconds to alert your emergency contacts.'**
  String get hubSosHint;

  /// No description provided for @hubNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby hospitals & blood banks'**
  String get hubNearby;

  /// No description provided for @hubNearbySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the closest help on a map'**
  String get hubNearbySubtitle;

  /// No description provided for @hubLiveLocation.
  ///
  /// In en, this message translates to:
  /// **'Live location & safe zone'**
  String get hubLiveLocation;

  /// No description provided for @hubLiveLocationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share where you are with your family'**
  String get hubLiveLocationSubtitle;

  /// No description provided for @hubAiGuidance.
  ///
  /// In en, this message translates to:
  /// **'AI emergency guidance'**
  String get hubAiGuidance;

  /// No description provided for @hubAiGuidanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step help while you wait'**
  String get hubAiGuidanceSubtitle;

  /// No description provided for @hubGuides.
  ///
  /// In en, this message translates to:
  /// **'First-aid guides'**
  String get hubGuides;

  /// No description provided for @hubGuidesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Available offline'**
  String get hubGuidesSubtitle;

  /// No description provided for @hubNfcTag.
  ///
  /// In en, this message translates to:
  /// **'NFC emergency tag'**
  String get hubNfcTag;

  /// No description provided for @hubNfcTagSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Write your profile to a tap-to-read tag'**
  String get hubNfcTagSubtitle;

  /// No description provided for @hubSmartwatch.
  ///
  /// In en, this message translates to:
  /// **'Smartwatch'**
  String get hubSmartwatch;

  /// No description provided for @hubSmartwatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Trigger SOS from your watch'**
  String get hubSmartwatchSubtitle;

  /// No description provided for @hubScanHistory.
  ///
  /// In en, this message translates to:
  /// **'QR scan history'**
  String get hubScanHistory;

  /// No description provided for @hubScanHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who scanned your code, and where'**
  String get hubScanHistorySubtitle;

  /// No description provided for @hubEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get hubEditProfile;

  /// No description provided for @hubYourProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get hubYourProfile;

  /// No description provided for @hubSectionPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get hubSectionPeople;

  /// No description provided for @hubSectionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get hubSectionNotifications;

  /// No description provided for @hubSectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & security'**
  String get hubSectionPrivacy;

  /// No description provided for @hubSectionCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get hubSectionCommunity;

  /// No description provided for @hubSectionApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get hubSectionApp;

  /// No description provided for @hubEmergencyContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get hubEmergencyContacts;

  /// No description provided for @hubEmergencyContactsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who gets alerted, grouped by priority'**
  String get hubEmergencyContactsSubtitle;

  /// No description provided for @hubFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get hubFamily;

  /// No description provided for @hubFamilySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share access with people you trust'**
  String get hubFamilySubtitle;

  /// No description provided for @hubInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get hubInbox;

  /// No description provided for @hubInboxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts and updates'**
  String get hubInboxSubtitle;

  /// No description provided for @hubAlertHistory.
  ///
  /// In en, this message translates to:
  /// **'Alert delivery history'**
  String get hubAlertHistory;

  /// No description provided for @hubAlertHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp, SMS and push deliveries'**
  String get hubAlertHistorySubtitle;

  /// No description provided for @hubPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get hubPrivacy;

  /// No description provided for @hubPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Control what responders can see'**
  String get hubPrivacySubtitle;

  /// No description provided for @hubForum.
  ///
  /// In en, this message translates to:
  /// **'Community forum'**
  String get hubForum;

  /// No description provided for @hubForumSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Learn from others and share experiences'**
  String get hubForumSubtitle;

  /// No description provided for @hubSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get hubSettings;

  /// No description provided for @hubSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme, language and account'**
  String get hubSettingsSubtitle;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeGreetingFallback.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get homeGreetingFallback;

  /// No description provided for @homeStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Your emergency profile is ready'**
  String get homeStatusReady;

  /// No description provided for @homeStatusIncomplete.
  ///
  /// In en, this message translates to:
  /// **'A few details are missing from your emergency profile'**
  String get homeStatusIncomplete;

  /// No description provided for @homeReadiness.
  ///
  /// In en, this message translates to:
  /// **'Emergency readiness'**
  String get homeReadiness;

  /// No description provided for @homeReadinessPercent.
  ///
  /// In en, this message translates to:
  /// **'{score}%'**
  String homeReadinessPercent(int score);

  /// No description provided for @homeMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing: {items}'**
  String homeMissing(String items);

  /// No description provided for @homeQrActive.
  ///
  /// In en, this message translates to:
  /// **'QR tag active'**
  String get homeQrActive;

  /// No description provided for @homeQrPaused.
  ///
  /// In en, this message translates to:
  /// **'QR tag paused'**
  String get homeQrPaused;

  /// No description provided for @homeQrActiveHint.
  ///
  /// In en, this message translates to:
  /// **'Responders can scan it to see your medical info'**
  String get homeQrActiveHint;

  /// No description provided for @homeQrPausedHint.
  ///
  /// In en, this message translates to:
  /// **'Responders can\'t see your info until you turn it on'**
  String get homeQrPausedHint;

  /// No description provided for @homeShowQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR'**
  String get homeShowQr;

  /// No description provided for @homeMedicalId.
  ///
  /// In en, this message translates to:
  /// **'Medical ID'**
  String get homeMedicalId;

  /// No description provided for @homeAgeYears.
  ///
  /// In en, this message translates to:
  /// **'{age} yrs'**
  String homeAgeYears(int age);

  /// No description provided for @homeBloodGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Blood group {group}'**
  String homeBloodGroupLabel(String group);

  /// No description provided for @homeSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish your medical setup'**
  String get homeSetupTitle;

  /// No description provided for @homeSetupMessage.
  ///
  /// In en, this message translates to:
  /// **'Complete the checklist so first responders have your lifesaving details.'**
  String get homeSetupMessage;

  /// No description provided for @homeSetupAction.
  ///
  /// In en, this message translates to:
  /// **'Open checklist'**
  String get homeSetupAction;

  /// No description provided for @homeNudgeMessage.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile to help responders save your life'**
  String get homeNudgeMessage;

  /// No description provided for @homeNudgeLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get homeNudgeLater;

  /// No description provided for @homeNudgeCompleteNow.
  ///
  /// In en, this message translates to:
  /// **'Complete now'**
  String get homeNudgeCompleteNow;

  /// No description provided for @homeQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get homeQuickActions;

  /// No description provided for @homeActionNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby help'**
  String get homeActionNearby;

  /// No description provided for @homeActionFirstAid.
  ///
  /// In en, this message translates to:
  /// **'First aid'**
  String get homeActionFirstAid;

  /// No description provided for @homeActionLocation.
  ///
  /// In en, this message translates to:
  /// **'Live location'**
  String get homeActionLocation;

  /// No description provided for @homeActionHealthReport.
  ///
  /// In en, this message translates to:
  /// **'Health report'**
  String get homeActionHealthReport;

  /// No description provided for @homeMedicalInfo.
  ///
  /// In en, this message translates to:
  /// **'Critical medical info'**
  String get homeMedicalInfo;

  /// No description provided for @homeAllergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get homeAllergies;

  /// No description provided for @homeConditions.
  ///
  /// In en, this message translates to:
  /// **'Conditions'**
  String get homeConditions;

  /// No description provided for @homeMedications.
  ///
  /// In en, this message translates to:
  /// **'Medications'**
  String get homeMedications;

  /// No description provided for @homeNoneRecorded.
  ///
  /// In en, this message translates to:
  /// **'None recorded'**
  String get homeNoneRecorded;

  /// No description provided for @homeMoreCount.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String homeMoreCount(int count);

  /// No description provided for @homeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get homeEdit;

  /// No description provided for @homeContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get homeContacts;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeContactsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No emergency contacts yet'**
  String get homeContactsEmptyTitle;

  /// No description provided for @homeContactsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'When your QR is scanned, these people get your location instantly.'**
  String get homeContactsEmptyMessage;

  /// No description provided for @homePrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get homePrimary;

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get contactsTitle;

  /// No description provided for @contactsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} · alerted when your QR is scanned'**
  String contactsSubtitle(int count, int max);

  /// No description provided for @contactsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactsAdd;

  /// No description provided for @contactsGroups.
  ///
  /// In en, this message translates to:
  /// **'Contact groups'**
  String get contactsGroups;

  /// No description provided for @contactsLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {max} contacts'**
  String contactsLimitReached(int max);

  /// No description provided for @contactsCall.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String contactsCall(String name);

  /// No description provided for @contactsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String contactsRemove(String name);

  /// No description provided for @contactsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove contact?'**
  String get contactsRemoveTitle;

  /// No description provided for @contactsRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer be alerted in an emergency.'**
  String contactsRemoveMessage(String name);

  /// No description provided for @contactsRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get contactsRemoveConfirm;

  /// No description provided for @contactsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get contactsCancel;

  /// No description provided for @contactsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String contactsRemoved(String name);

  /// No description provided for @contactsRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove the contact. Try again.'**
  String get contactsRemoveFailed;

  /// No description provided for @contactsWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get contactsWhatsApp;

  /// No description provided for @contactsScanAlerts.
  ///
  /// In en, this message translates to:
  /// **'Scan alerts'**
  String get contactsScanAlerts;

  /// No description provided for @addContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Add emergency contact'**
  String get addContactTitle;

  /// No description provided for @addContactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'They\'ll get an alert with your live location when your QR is scanned.'**
  String get addContactSubtitle;

  /// No description provided for @addContactName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get addContactName;

  /// No description provided for @addContactNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ramesh Thota'**
  String get addContactNameHint;

  /// No description provided for @addContactRelation.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get addContactRelation;

  /// No description provided for @addContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get addContactPhone;

  /// No description provided for @addContactPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'98765 43210'**
  String get addContactPhoneHint;

  /// No description provided for @addContactWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp alerts'**
  String get addContactWhatsapp;

  /// No description provided for @addContactWhatsappSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send location and hospital alerts on WhatsApp'**
  String get addContactWhatsappSubtitle;

  /// No description provided for @addContactScanAlerts.
  ///
  /// In en, this message translates to:
  /// **'Instant scan alerts'**
  String get addContactScanAlerts;

  /// No description provided for @addContactScanAlertsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alert them as soon as a responder scans your QR'**
  String get addContactScanAlertsSubtitle;

  /// No description provided for @addContactSave.
  ///
  /// In en, this message translates to:
  /// **'Save contact'**
  String get addContactSave;

  /// No description provided for @addContactMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Enter a name and a phone number'**
  String get addContactMissingFields;

  /// No description provided for @addContactInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit mobile number'**
  String get addContactInvalidPhone;

  /// No description provided for @addContactAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to emergency contacts'**
  String addContactAdded(String name);

  /// No description provided for @addContactFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the contact. Try again.'**
  String get addContactFailed;

  /// No description provided for @relationSpouse.
  ///
  /// In en, this message translates to:
  /// **'Spouse'**
  String get relationSpouse;

  /// No description provided for @relationParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get relationParent;

  /// No description provided for @relationChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get relationChild;

  /// No description provided for @relationSibling.
  ///
  /// In en, this message translates to:
  /// **'Sibling'**
  String get relationSibling;

  /// No description provided for @relationFriend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get relationFriend;

  /// No description provided for @relationDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get relationDoctor;

  /// No description provided for @relationGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get relationGuardian;

  /// No description provided for @relationOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get relationOther;

  /// No description provided for @settingsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get settingsBack;

  /// No description provided for @settingsMedicalResponderDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Medical Responder Disclaimer'**
  String get settingsMedicalResponderDisclaimer;

  /// No description provided for @settingsGoodSamaritanProtectionAndEmergency.
  ///
  /// In en, this message translates to:
  /// **'Good Samaritan protection and emergency triage rules'**
  String get settingsGoodSamaritanProtectionAndEmergency;

  /// No description provided for @settingsLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out?'**
  String get settingsLogOut;

  /// No description provided for @settingsAreYouSureYouWant.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of Golden Hour? You will need to verify your phone number with OTP to log back in.'**
  String get settingsAreYouSureYouWant;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account?'**
  String get settingsDeleteAccount;

  /// No description provided for @settingsUnderTheDigitalPersonalData.
  ///
  /// In en, this message translates to:
  /// **'Under the Digital Personal Data Protection Act (DPDPA 2023) Right to Erasure, deleting your account will permanently wipe:'**
  String get settingsUnderTheDigitalPersonalData;

  /// No description provided for @settingsYourEntireMedicalProfileAnd.
  ///
  /// In en, this message translates to:
  /// **'• Your entire medical profile and emergency contacts'**
  String get settingsYourEntireMedicalProfileAnd;

  /// No description provided for @settingsAllEncryptedMedicalRecordsUploaded.
  ///
  /// In en, this message translates to:
  /// **'• All encrypted medical records & uploaded documents'**
  String get settingsAllEncryptedMedicalRecordsUploaded;

  /// No description provided for @settingsYourEmergencyQrCodeScanners.
  ///
  /// In en, this message translates to:
  /// **'• Your emergency QR code (scanners will show invalid)'**
  String get settingsYourEmergencyQrCodeScanners;

  /// No description provided for @settingsAllEmergencyScanHistoryAnd.
  ///
  /// In en, this message translates to:
  /// **'• All emergency scan history and responder logs'**
  String get settingsAllEmergencyScanHistoryAnd;

  /// No description provided for @settingsThisActionCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get settingsThisActionCannotBeUndone;

  /// No description provided for @settingsPermanentlyDelete.
  ///
  /// In en, this message translates to:
  /// **'Permanently Delete'**
  String get settingsPermanentlyDelete;

  /// No description provided for @settingsYourAccountAndAllPersonal.
  ///
  /// In en, this message translates to:
  /// **'Your account and all personal data have been completely deleted.'**
  String get settingsYourAccountAndAllPersonal;

  /// No description provided for @settingsFailedToDeleteAccountPlease.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete account. Please try again.'**
  String get settingsFailedToDeleteAccountPlease;

  /// No description provided for @settingsDpdpaRightToErasurePermanently.
  ///
  /// In en, this message translates to:
  /// **'DPDPA Right to Erasure: Permanently delete all profile and medical data'**
  String get settingsDpdpaRightToErasurePermanently;

  /// No description provided for @settingsTitleTheme.
  ///
  /// In en, this message translates to:
  /// **'{title} theme'**
  String settingsTitleTheme(String title);

  /// No description provided for @settingsLangNameLanguage.
  ///
  /// In en, this message translates to:
  /// **'{name} language'**
  String settingsLangNameLanguage(String name);

  /// No description provided for @settingsAccentColorOptionName.
  ///
  /// In en, this message translates to:
  /// **'Accent color: {name}'**
  String settingsAccentColorOptionName(String name);

  /// No description provided for @settingsGoldenHourEverySecondCounts.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour — Every Second Counts'**
  String get settingsGoldenHourEverySecondCounts;

  /// No description provided for @settingsAppVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get settingsAppVersion;

  /// No description provided for @settingsAppVersionInfoVersionBuild.
  ///
  /// In en, this message translates to:
  /// **'App Version {version} (Build {build})'**
  String settingsAppVersionInfoVersionBuild(String version, String build);

  /// No description provided for @settingsDpdpa2023CompliantSecure256.
  ///
  /// In en, this message translates to:
  /// **'DPDPA 2023 Compliant • Secure 256-bit AES Vault'**
  String get settingsDpdpa2023CompliantSecure256;

  /// No description provided for @settingsPatientAccount.
  ///
  /// In en, this message translates to:
  /// **'Patient Account'**
  String get settingsPatientAccount;

  /// No description provided for @settingsDpdpaVerifiedAccount.
  ///
  /// In en, this message translates to:
  /// **'DPDPA Verified Account'**
  String get settingsDpdpaVerifiedAccount;

  /// No description provided for @settingsRegisteredPatient.
  ///
  /// In en, this message translates to:
  /// **'Registered Patient'**
  String get settingsRegisteredPatient;

  /// No description provided for @settingsWearOsCompanion.
  ///
  /// In en, this message translates to:
  /// **'Wear OS & Watch Companion'**
  String get settingsWearOsCompanion;

  /// No description provided for @settingsWearOsCompanionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pair smartwatch, wrist QR display & SOS trigger'**
  String get settingsWearOsCompanionSubtitle;

  /// No description provided for @legalPrivacyPolicyBody.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour complies with the Digital Personal Data Protection Act, 2023 (DPDPA):\n\n1. Purpose Limitation: Personal and medical data is collected strictly for emergency triage and trauma response identification.\n\n2. Lawful Consent: All data processing is rooted in explicit, unbundled affirmative consent captured during onboarding.\n\n3. Right to Erasure: Patients have an absolute right to wipe their entire data record at any time via the Delete Account button.\n\n4. Data Localization & Security: Sensitive health records are stored encrypted at rest with strict Row Level Security (RLS).'**
  String get legalPrivacyPolicyBody;

  /// No description provided for @legalResponderDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'IMPORTANT MEDICAL TRIAGE ADVISORY:\n\n• Golden Hour is an emergency identification and first-aid advisory platform, not a substitute for clinical diagnostics.\n\n• Paramedics and responders must exercise independent clinical discretion.\n\n• Responders and Good Samaritans assisting the patient are protected under the Supreme Court of India Good Samaritan Guidelines and Motor Vehicles (Amendment) Act 2019 Section 134A.'**
  String get legalResponderDisclaimerBody;

  /// No description provided for @legalTermsBody.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour Terms of Service:\n\n1. Accuracy of Information: The patient is responsible for keeping their blood group, allergies, medications, and emergency contacts accurate and updated.\n\n2. Availability: While Golden Hour strives for 99.9% uptime, network dispatches depend on cellular carrier gateways (SMS/WhatsApp) and device internet connectivity.\n\n3. Emergency Services: Always dial 112 or 108 in India immediately in life-threatening trauma situations.'**
  String get legalTermsBody;

  /// No description provided for @authPleaseEnterAll6Digits.
  ///
  /// In en, this message translates to:
  /// **'Please enter all 6 digits of the OTP.'**
  String get authPleaseEnterAll6Digits;

  /// No description provided for @authEnterVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Enter Verification Code'**
  String get authEnterVerificationCode;

  /// No description provided for @authSent6DigitCodeTo.
  ///
  /// In en, this message translates to:
  /// **'Sent 6-digit code to '**
  String get authSent6DigitCodeTo;

  /// No description provided for @authVerifyProceed.
  ///
  /// In en, this message translates to:
  /// **'Verify & Proceed'**
  String get authVerifyProceed;

  /// No description provided for @authANewOtpHasBeen.
  ///
  /// In en, this message translates to:
  /// **'A new OTP has been sent.'**
  String get authANewOtpHasBeen;

  /// No description provided for @authResendOtpCode.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP Code'**
  String get authResendOtpCode;

  /// No description provided for @authPleaseAcceptTheDpdpa2023.
  ///
  /// In en, this message translates to:
  /// **'Please accept the DPDPA 2023 privacy consent to proceed.'**
  String get authPleaseAcceptTheDpdpa2023;

  /// No description provided for @authPleaseAcceptTheDpdpa20232.
  ///
  /// In en, this message translates to:
  /// **'Please accept the DPDPA 2023 privacy consent below to proceed.'**
  String get authPleaseAcceptTheDpdpa20232;

  /// No description provided for @authWelcomeToGoldenHour.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Golden Hour'**
  String get authWelcomeToGoldenHour;

  /// No description provided for @authEnterYourMobileNumberTo.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number to receive a 6-digit emergency verification code.'**
  String get authEnterYourMobileNumberTo;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authOrContinueWithPhone.
  ///
  /// In en, this message translates to:
  /// **'OR CONTINUE WITH PHONE'**
  String get authOrContinueWithPhone;

  /// No description provided for @authMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get authMobileNumber;

  /// No description provided for @authPleaseEnterYourMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter your mobile number'**
  String get authPleaseEnterYourMobileNumber;

  /// No description provided for @authPleaseEnterAValid10.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 10-digit mobile number'**
  String get authPleaseEnterAValid10;

  /// No description provided for @authGetVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Get Verification Code'**
  String get authGetVerificationCode;

  /// No description provided for @authEndToEndEncryptedMedical.
  ///
  /// In en, this message translates to:
  /// **'End-to-end encrypted medical profile'**
  String get authEndToEndEncryptedMedical;

  /// No description provided for @authUniversalEmergencyMedicalId.
  ///
  /// In en, this message translates to:
  /// **'Universal Emergency Medical ID'**
  String get authUniversalEmergencyMedicalId;

  /// No description provided for @onboardingUniversalEmergencySafetyQr.
  ///
  /// In en, this message translates to:
  /// **'Universal Emergency Safety QR'**
  String get onboardingUniversalEmergencySafetyQr;

  /// No description provided for @onboardingGenerateAnEncryptedEmergencySafety.
  ///
  /// In en, this message translates to:
  /// **'Generate an encrypted emergency safety QR code for your helmet, vehicle, backpack, or phone lock screen in seconds.'**
  String get onboardingGenerateAnEncryptedEmergencySafety;

  /// No description provided for @onboardingAutomatedFamilyAlerts.
  ///
  /// In en, this message translates to:
  /// **'Automated Family Alerts'**
  String get onboardingAutomatedFamilyAlerts;

  /// No description provided for @onboardingWhenScannedByBystandersOr.
  ///
  /// In en, this message translates to:
  /// **'When scanned by bystanders or first responders, your emergency contacts instantly receive real-time notifications with scene map location.'**
  String get onboardingWhenScannedByBystandersOr;

  /// No description provided for @onboardingAccessLifeSavingStepBy.
  ///
  /// In en, this message translates to:
  /// **'Access life-saving step-by-step emergency response instructions, CPR workflows, and first responder checklists anywhere without internet.'**
  String get onboardingAccessLifeSavingStepBy;

  /// No description provided for @onboardingPrivacyFirstDpdpa2023Compliant.
  ///
  /// In en, this message translates to:
  /// **'Privacy-First & DPDPA 2023 Compliant'**
  String get onboardingPrivacyFirstDpdpa2023Compliant;

  /// No description provided for @onboardingYouControlWhichDetailsAre.
  ///
  /// In en, this message translates to:
  /// **'You control which details are publicly visible during scans. Data is secured with AES-256 and subject to instant Right to Erasure.'**
  String get onboardingYouControlWhichDetailsAre;

  /// No description provided for @onboardingSkipOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Skip onboarding'**
  String get onboardingSkipOnboarding;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// No description provided for @profileEmergencyProfileSavedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'🎉 Emergency Profile saved successfully!'**
  String get profileEmergencyProfileSavedSuccessfully;

  /// No description provided for @profileFailedToSaveProfilePlease.
  ///
  /// In en, this message translates to:
  /// **'Failed to save profile. Please try again.'**
  String get profileFailedToSaveProfilePlease;

  /// No description provided for @profileMedicalSetupChecklist.
  ///
  /// In en, this message translates to:
  /// **'Medical Setup Checklist'**
  String get profileMedicalSetupChecklist;

  /// No description provided for @profileStepCurrentstep1Of5.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 5: {title}'**
  String profileStepCurrentstep1Of5(int step, String title);

  /// No description provided for @profileNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next Step'**
  String get profileNextStep;

  /// No description provided for @profileSavingProfile.
  ///
  /// In en, this message translates to:
  /// **'Saving Profile...'**
  String get profileSavingProfile;

  /// No description provided for @profileCompleteSave.
  ///
  /// In en, this message translates to:
  /// **'Complete & Save'**
  String get profileCompleteSave;

  /// No description provided for @profileSelectBloodGroup.
  ///
  /// In en, this message translates to:
  /// **'Select Blood Group'**
  String get profileSelectBloodGroup;

  /// No description provided for @profileCrucialForEmergencyRespondersAnd.
  ///
  /// In en, this message translates to:
  /// **'Crucial for emergency responders and critical care identification'**
  String get profileCrucialForEmergencyRespondersAnd;

  /// No description provided for @profileIfYouAreUncertainOf.
  ///
  /// In en, this message translates to:
  /// **'If you are uncertain of your exact Rh type, select \"Unknown\". You can update this anytime after lab verification.'**
  String get profileIfYouAreUncertainOf;

  /// No description provided for @profileAllergiesReactions.
  ///
  /// In en, this message translates to:
  /// **'Allergies & Reactions'**
  String get profileAllergiesReactions;

  /// No description provided for @profileAlertsFirstRespondersToCritical.
  ///
  /// In en, this message translates to:
  /// **'Alerts first responders to critical substance and environmental sensitivities'**
  String get profileAlertsFirstRespondersToCritical;

  /// No description provided for @profileNoKnownDrugFoodAllergies.
  ///
  /// In en, this message translates to:
  /// **'No Known Drug / Food Allergies (NKDA)'**
  String get profileNoKnownDrugFoodAllergies;

  /// No description provided for @profileAddCustomAllergyEG.
  ///
  /// In en, this message translates to:
  /// **'Add custom allergy (e.g. Ciprofloxacin)'**
  String get profileAddCustomAllergyEG;

  /// No description provided for @profileAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get profileAdd;

  /// No description provided for @profileCommonHighRiskAllergies.
  ///
  /// In en, this message translates to:
  /// **'Common High-Risk Allergies:'**
  String get profileCommonHighRiskAllergies;

  /// No description provided for @profileSelectedAllergiesWidgetSelectedallergiesLength.
  ///
  /// In en, this message translates to:
  /// **'Selected Allergies ({count}):'**
  String profileSelectedAllergiesWidgetSelectedallergiesLength(int count);

  /// No description provided for @profileChronicConditions.
  ///
  /// In en, this message translates to:
  /// **'Chronic Conditions'**
  String get profileChronicConditions;

  /// No description provided for @profileHelpsEmergencyDoctorsRuleOut.
  ///
  /// In en, this message translates to:
  /// **'Helps emergency doctors rule out hypoglycemic or cardiac shock'**
  String get profileHelpsEmergencyDoctorsRuleOut;

  /// No description provided for @profileNoPreExistingChronicConditions.
  ///
  /// In en, this message translates to:
  /// **'No Pre-existing Chronic Conditions'**
  String get profileNoPreExistingChronicConditions;

  /// No description provided for @profileAddCustomConditionEG.
  ///
  /// In en, this message translates to:
  /// **'Add custom condition (e.g. Lupus)'**
  String get profileAddCustomConditionEG;

  /// No description provided for @profileCommonChronicMedicalConditions.
  ///
  /// In en, this message translates to:
  /// **'Common Chronic Medical Conditions:'**
  String get profileCommonChronicMedicalConditions;

  /// No description provided for @profileSelectedConditionsWidgetSelectedconditionsLength.
  ///
  /// In en, this message translates to:
  /// **'Selected Conditions ({count}):'**
  String profileSelectedConditionsWidgetSelectedconditionsLength(int count);

  /// No description provided for @profileCurrentMedications.
  ///
  /// In en, this message translates to:
  /// **'Current Medications'**
  String get profileCurrentMedications;

  /// No description provided for @profileCriticalToPreventDrugDrug.
  ///
  /// In en, this message translates to:
  /// **'Critical to prevent drug-drug interactions (e.g. Blood Thinners, Insulin)'**
  String get profileCriticalToPreventDrugDrug;

  /// No description provided for @profileNotTakingAnyRegularMedications.
  ///
  /// In en, this message translates to:
  /// **'Not Taking Any Regular Medications'**
  String get profileNotTakingAnyRegularMedications;

  /// No description provided for @profileAddMedication.
  ///
  /// In en, this message translates to:
  /// **'Add Medication'**
  String get profileAddMedication;

  /// No description provided for @profileMedicationName.
  ///
  /// In en, this message translates to:
  /// **'Medication Name'**
  String get profileMedicationName;

  /// No description provided for @profileEGMetforminWarfarinAspirin.
  ///
  /// In en, this message translates to:
  /// **'e.g. Metformin, Warfarin, Aspirin'**
  String get profileEGMetforminWarfarinAspirin;

  /// No description provided for @profileDosage.
  ///
  /// In en, this message translates to:
  /// **'Dosage'**
  String get profileDosage;

  /// No description provided for @profileEG500mg10ml.
  ///
  /// In en, this message translates to:
  /// **'e.g. 500mg, 10ml'**
  String get profileEG500mg10ml;

  /// No description provided for @profileFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get profileFrequency;

  /// No description provided for @profileAddMedicationToList.
  ///
  /// In en, this message translates to:
  /// **'Add Medication to List'**
  String get profileAddMedicationToList;

  /// No description provided for @profileActiveMedicationsWidgetMedicationsLength.
  ///
  /// In en, this message translates to:
  /// **'Active Medications ({count}):'**
  String profileActiveMedicationsWidgetMedicationsLength(int count);

  /// No description provided for @profileScheduleReminder.
  ///
  /// In en, this message translates to:
  /// **'Schedule Reminder'**
  String get profileScheduleReminder;

  /// No description provided for @profileMaximum5EmergencyContactsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Maximum 5 emergency contacts allowed'**
  String get profileMaximum5EmergencyContactsAllowed;

  /// No description provided for @profilePleaseEnterContactNameAnd.
  ///
  /// In en, this message translates to:
  /// **'Please enter contact name and phone number'**
  String get profilePleaseEnterContactNameAnd;

  /// No description provided for @profileNotifiedImmediatelyWithGpsWhen.
  ///
  /// In en, this message translates to:
  /// **'Notified immediately with GPS when your QR code is scanned'**
  String get profileNotifiedImmediatelyWithGpsWhen;

  /// No description provided for @profileAddEmergencyContactWidgetContacts.
  ///
  /// In en, this message translates to:
  /// **'Add Emergency Contact ({count}/5)'**
  String profileAddEmergencyContactWidgetContacts(int count);

  /// No description provided for @profileContactName.
  ///
  /// In en, this message translates to:
  /// **'Contact Name'**
  String get profileContactName;

  /// No description provided for @profilePhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get profilePhoneNumber;

  /// No description provided for @profileWhatsappNotifications.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Notifications'**
  String get profileWhatsappNotifications;

  /// No description provided for @profileSendLocationHospitalAlertsVia.
  ///
  /// In en, this message translates to:
  /// **'Send location & hospital alerts via WhatsApp'**
  String get profileSendLocationHospitalAlertsVia;

  /// No description provided for @profileNotifyImmediatelyOnScan.
  ///
  /// In en, this message translates to:
  /// **'Notify Immediately on Scan'**
  String get profileNotifyImmediatelyOnScan;

  /// No description provided for @profileTriggerSmsAndWhatsappAlert.
  ///
  /// In en, this message translates to:
  /// **'Trigger SMS and WhatsApp alert when responder scans QR'**
  String get profileTriggerSmsAndWhatsappAlert;

  /// No description provided for @profileAddContactToProfile.
  ///
  /// In en, this message translates to:
  /// **'Add Contact to Profile'**
  String get profileAddContactToProfile;

  /// No description provided for @profileMaximumLimitReached5Contacts.
  ///
  /// In en, this message translates to:
  /// **'Maximum limit reached (5 contacts). You can remove an existing contact to add a new one.'**
  String get profileMaximumLimitReached5Contacts;

  /// No description provided for @profileAddedContactsWidgetContactsLength.
  ///
  /// In en, this message translates to:
  /// **'Added Contacts ({count}):'**
  String profileAddedContactsWidgetContactsLength(int count);

  /// No description provided for @profileScanAlerts.
  ///
  /// In en, this message translates to:
  /// **'Scan Alerts'**
  String get profileScanAlerts;

  /// No description provided for @onboardingTagInstantId.
  ///
  /// In en, this message translates to:
  /// **'INSTANT IDENTIFICATION'**
  String get onboardingTagInstantId;

  /// No description provided for @onboardingTagZeroDelay.
  ///
  /// In en, this message translates to:
  /// **'ZERO-DELAY NOTIFICATIONS'**
  String get onboardingTagZeroDelay;

  /// No description provided for @onboardingTagOffline.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE READINESS'**
  String get onboardingTagOffline;

  /// No description provided for @onboardingTagLegal.
  ///
  /// In en, this message translates to:
  /// **'LEGAL & ENCRYPTED'**
  String get onboardingTagLegal;

  /// No description provided for @wizardStepBloodGroup.
  ///
  /// In en, this message translates to:
  /// **'Blood Group'**
  String get wizardStepBloodGroup;

  /// No description provided for @wizardStepInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get wizardStepInsurance;

  /// No description provided for @authResendCodeIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String authResendCodeIn(String seconds);

  /// No description provided for @appEmergencyAlert.
  ///
  /// In en, this message translates to:
  /// **'Emergency Alert'**
  String get appEmergencyAlert;

  /// No description provided for @appYourQrWasScanned.
  ///
  /// In en, this message translates to:
  /// **'Your QR was scanned.'**
  String get appYourQrWasScanned;

  /// No description provided for @appView.
  ///
  /// In en, this message translates to:
  /// **'VIEW'**
  String get appView;

  /// No description provided for @idCardEmergencyIdCardSavedAs.
  ///
  /// In en, this message translates to:
  /// **'Emergency ID Card saved as PNG'**
  String get idCardEmergencyIdCardSavedAs;

  /// No description provided for @idCardExportFailedE.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String idCardExportFailedE(String error);

  /// No description provided for @idCardShareFailedE.
  ///
  /// In en, this message translates to:
  /// **'Share failed: {error}'**
  String idCardShareFailedE(String error);

  /// No description provided for @idCardDigitalEmergencyIdCard.
  ///
  /// In en, this message translates to:
  /// **'Digital Emergency ID Card'**
  String get idCardDigitalEmergencyIdCard;

  /// No description provided for @idCardEditInsurance.
  ///
  /// In en, this message translates to:
  /// **'Edit Insurance'**
  String get idCardEditInsurance;

  /// No description provided for @idCardGoldenHourEmergencyId.
  ///
  /// In en, this message translates to:
  /// **'GOLDEN HOUR EMERGENCY ID'**
  String get idCardGoldenHourEmergencyId;

  /// No description provided for @idCardBlood.
  ///
  /// In en, this message translates to:
  /// **'Blood: --'**
  String get idCardBlood;

  /// No description provided for @idCardPatientProfile.
  ///
  /// In en, this message translates to:
  /// **'Patient Profile'**
  String get idCardPatientProfile;

  /// No description provided for @idCardInsuranceNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Insurance: Not configured'**
  String get idCardInsuranceNotConfigured;

  /// No description provided for @idCardDownloadIdCard.
  ///
  /// In en, this message translates to:
  /// **'Download ID Card'**
  String get idCardDownloadIdCard;

  /// No description provided for @idCardShareCard.
  ///
  /// In en, this message translates to:
  /// **'Share Card'**
  String get idCardShareCard;

  /// No description provided for @idCardAddToGoogleWalletComing.
  ///
  /// In en, this message translates to:
  /// **'Add to Google Wallet (Coming Soon)'**
  String get idCardAddToGoogleWalletComing;

  /// No description provided for @idCardDownloadAsPngNowTo.
  ///
  /// In en, this message translates to:
  /// **'Download as PNG now to keep a quick-access lockscreen or wallet pass copy.'**
  String get idCardDownloadAsPngNowTo;

  /// No description provided for @insuranceHealthInsuranceOptional.
  ///
  /// In en, this message translates to:
  /// **'Health Insurance (Optional)'**
  String get insuranceHealthInsuranceOptional;

  /// No description provided for @insuranceHelpsHospitalsInitiateCashlessEmergency.
  ///
  /// In en, this message translates to:
  /// **'Helps hospitals initiate cashless emergency admissions faster.'**
  String get insuranceHelpsHospitalsInitiateCashlessEmergency;

  /// No description provided for @insuranceInsuranceProvider.
  ///
  /// In en, this message translates to:
  /// **'Insurance Provider'**
  String get insuranceInsuranceProvider;

  /// No description provided for @insuranceEGStarHealthInsurance.
  ///
  /// In en, this message translates to:
  /// **'e.g., Star Health Insurance'**
  String get insuranceEGStarHealthInsurance;

  /// No description provided for @insurancePolicyNumber.
  ///
  /// In en, this message translates to:
  /// **'Policy Number'**
  String get insurancePolicyNumber;

  /// No description provided for @insuranceEGSh88429910.
  ///
  /// In en, this message translates to:
  /// **'e.g., SH-8842-9910'**
  String get insuranceEGSh88429910;

  /// No description provided for @insuranceGroupNumberOptional.
  ///
  /// In en, this message translates to:
  /// **'Group Number (optional)'**
  String get insuranceGroupNumberOptional;

  /// No description provided for @insuranceEGCorp42.
  ///
  /// In en, this message translates to:
  /// **'e.g., CORP-42'**
  String get insuranceEGCorp42;

  /// No description provided for @insuranceValidUntilOptional.
  ///
  /// In en, this message translates to:
  /// **'Valid Until (optional)'**
  String get insuranceValidUntilOptional;

  /// No description provided for @insuranceYyyyMmDdOrMm.
  ///
  /// In en, this message translates to:
  /// **'YYYY-MM-DD or MM/YYYY'**
  String get insuranceYyyyMmDdOrMm;

  /// No description provided for @insurancePolicyHolderNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Policy Holder Name (optional)'**
  String get insurancePolicyHolderNameOptional;

  /// No description provided for @insuranceInsuranceDetailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Insurance details saved'**
  String get insuranceInsuranceDetailsSaved;

  /// No description provided for @insuranceHealthInsurance.
  ///
  /// In en, this message translates to:
  /// **'Health Insurance'**
  String get insuranceHealthInsurance;

  /// No description provided for @insuranceInsuranceProvider2.
  ///
  /// In en, this message translates to:
  /// **'Insurance Provider *'**
  String get insuranceInsuranceProvider2;

  /// No description provided for @insurancePolicyNumber2.
  ///
  /// In en, this message translates to:
  /// **'Policy Number *'**
  String get insurancePolicyNumber2;

  /// No description provided for @insuranceSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get insuranceSaving;

  /// No description provided for @insuranceSaveInsurance.
  ///
  /// In en, this message translates to:
  /// **'Save Insurance'**
  String get insuranceSaveInsurance;

  /// No description provided for @nfcVerifyNfcTag.
  ///
  /// In en, this message translates to:
  /// **'Verify NFC Tag'**
  String get nfcVerifyNfcTag;

  /// No description provided for @nfcTapNfcTagToVerify.
  ///
  /// In en, this message translates to:
  /// **'Tap NFC Tag to Verify Link'**
  String get nfcTapNfcTagToVerify;

  /// No description provided for @nfcExpectedProfileUidExpecteduid.
  ///
  /// In en, this message translates to:
  /// **'Expected profile UID: {uid}'**
  String nfcExpectedProfileUidExpecteduid(String uid);

  /// No description provided for @nfcScanTagToInspectStored.
  ///
  /// In en, this message translates to:
  /// **'Scan tag to inspect stored emergency link'**
  String get nfcScanTagToInspectStored;

  /// No description provided for @nfcScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning...'**
  String get nfcScanning;

  /// No description provided for @nfcScanNfcTag.
  ///
  /// In en, this message translates to:
  /// **'Scan NFC Tag'**
  String get nfcScanNfcTag;

  /// No description provided for @nfcVerifiedMatchesYourProfile.
  ///
  /// In en, this message translates to:
  /// **'Verified: Matches Your Profile'**
  String get nfcVerifiedMatchesYourProfile;

  /// No description provided for @nfcScannedUrlDoesNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Scanned URL Does Not Match'**
  String get nfcScannedUrlDoesNotMatch;

  /// No description provided for @nfcNfcTagReady.
  ///
  /// In en, this message translates to:
  /// **'NFC Tag Ready!'**
  String get nfcNfcTagReady;

  /// No description provided for @nfcYourGoldenHourEmergencyProfile.
  ///
  /// In en, this message translates to:
  /// **'Your Golden Hour emergency profile link is now stored on the NFC tag:'**
  String get nfcYourGoldenHourEmergencyProfile;

  /// No description provided for @nfcDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get nfcDone;

  /// No description provided for @nfcVerifyTag.
  ///
  /// In en, this message translates to:
  /// **'Verify Tag'**
  String get nfcVerifyTag;

  /// No description provided for @nfcWriteNfcEmergencyTag.
  ///
  /// In en, this message translates to:
  /// **'Write NFC Emergency Tag'**
  String get nfcWriteNfcEmergencyTag;

  /// No description provided for @nfcReadVerifyTag.
  ///
  /// In en, this message translates to:
  /// **'Read & Verify Tag'**
  String get nfcReadVerifyTag;

  /// No description provided for @nfcNfcIsTurnedOffOn.
  ///
  /// In en, this message translates to:
  /// **'NFC is turned off on this device. Enable NFC in System Settings to write tags.'**
  String get nfcNfcIsTurnedOffOn;

  /// No description provided for @nfcNfcHardwareIsNotSupported.
  ///
  /// In en, this message translates to:
  /// **'NFC hardware is not supported on this device.'**
  String get nfcNfcHardwareIsNotSupported;

  /// No description provided for @nfcProgramEmergencyTag.
  ///
  /// In en, this message translates to:
  /// **'Program Emergency Tag'**
  String get nfcProgramEmergencyTag;

  /// No description provided for @nfcEncodesNfcserviceBuildtagurlQruidInto.
  ///
  /// In en, this message translates to:
  /// **'Encodes {url} into an NDEF record.'**
  String nfcEncodesNfcserviceBuildtagurlQruidInto(String url);

  /// No description provided for @nfcGenerateYourQrCodeFirst.
  ///
  /// In en, this message translates to:
  /// **'Generate your QR code first before writing an NFC tag.'**
  String get nfcGenerateYourQrCodeFirst;

  /// No description provided for @nfcWaitingForTag.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Tag...'**
  String get nfcWaitingForTag;

  /// No description provided for @nfcWriteNfcTag.
  ///
  /// In en, this message translates to:
  /// **'Write NFC Tag'**
  String get nfcWriteNfcTag;

  /// No description provided for @nfcCompatibleTagsNtag213Ntag215.
  ///
  /// In en, this message translates to:
  /// **'Compatible Tags (NTAG213 / NTAG215)'**
  String get nfcCompatibleTagsNtag213Ntag215;

  /// No description provided for @nfcWristband.
  ///
  /// In en, this message translates to:
  /// **'Wristband'**
  String get nfcWristband;

  /// No description provided for @nfcWalletCard.
  ///
  /// In en, this message translates to:
  /// **'Wallet Card'**
  String get nfcWalletCard;

  /// No description provided for @nfcKeychain.
  ///
  /// In en, this message translates to:
  /// **'Keychain'**
  String get nfcKeychain;

  /// No description provided for @nfcHelmetSticker.
  ///
  /// In en, this message translates to:
  /// **'Helmet Sticker'**
  String get nfcHelmetSticker;

  /// No description provided for @profileBroadcastSentResWhatsappsentcountWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Broadcast sent! ({whatsapp} WhatsApp, {push} Push)'**
  String profileBroadcastSentResWhatsappsentcountWhatsapp(
      int whatsapp, int push);

  /// No description provided for @profileBroadcastFailed.
  ///
  /// In en, this message translates to:
  /// **'Broadcast failed'**
  String get profileBroadcastFailed;

  /// No description provided for @profileSendsAnAutomatedEmergencySafety.
  ///
  /// In en, this message translates to:
  /// **'Sends an automated emergency safety notification via WhatsApp and Push Notification to members of this group.'**
  String get profileSendsAnAutomatedEmergencySafety;

  /// No description provided for @profileEmergencyNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Emergency Note (Optional)'**
  String get profileEmergencyNoteOptional;

  /// No description provided for @profileEGMinorVehicleMishap.
  ///
  /// In en, this message translates to:
  /// **'e.g. Minor vehicle mishap, feeling dizzy'**
  String get profileEGMinorVehicleMishap;

  /// No description provided for @profileCurrentLocationLandmarkOptional.
  ///
  /// In en, this message translates to:
  /// **'Current Location / Landmark (Optional)'**
  String get profileCurrentLocationLandmarkOptional;

  /// No description provided for @profileEGNearMetroStation.
  ///
  /// In en, this message translates to:
  /// **'e.g. Near Metro Station Gate 2, Jubilee Hills'**
  String get profileEGNearMetroStation;

  /// No description provided for @profileBroadcasting.
  ///
  /// In en, this message translates to:
  /// **'Broadcasting...'**
  String get profileBroadcasting;

  /// No description provided for @profileSendEmergencyBroadcast.
  ///
  /// In en, this message translates to:
  /// **'Send Emergency Broadcast'**
  String get profileSendEmergencyBroadcast;

  /// No description provided for @profileNoMembersAssignedYet.
  ///
  /// In en, this message translates to:
  /// **'No members assigned yet'**
  String get profileNoMembersAssignedYet;

  /// No description provided for @profileMembersGroupContactsLength.
  ///
  /// In en, this message translates to:
  /// **'Members ({count})'**
  String profileMembersGroupContactsLength(int count);

  /// No description provided for @profileBroadcast.
  ///
  /// In en, this message translates to:
  /// **'Broadcast'**
  String get profileBroadcast;

  /// No description provided for @profileDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete Group?'**
  String get profileDeleteGroup;

  /// No description provided for @profileAreYouSureYouWant.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the \"{name}\" group? Contacts in this group will not be deleted.'**
  String profileAreYouSureYouWant(String name);

  /// No description provided for @profileGroupDeleted.
  ///
  /// In en, this message translates to:
  /// **'Group deleted'**
  String get profileGroupDeleted;

  /// No description provided for @profileFailedToDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete group'**
  String get profileFailedToDeleteGroup;

  /// No description provided for @profileAddGroup.
  ///
  /// In en, this message translates to:
  /// **'Add Group'**
  String get profileAddGroup;

  /// No description provided for @profileOrganizedSafetyGroupsGroupsLength.
  ///
  /// In en, this message translates to:
  /// **'Organized Safety Groups ({count})'**
  String profileOrganizedSafetyGroupsGroupsLength(int count);

  /// No description provided for @profileNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get profileNewGroup;

  /// No description provided for @profileNoContactGroupsCreated.
  ///
  /// In en, this message translates to:
  /// **'No Contact Groups Created'**
  String get profileNoContactGroupsCreated;

  /// No description provided for @profileGroupContactsIntoFamilyWorkplace.
  ///
  /// In en, this message translates to:
  /// **'Group contacts into \"Family\", \"Workplace\", or \"Neighbors\" for targeted emergency broadcasts.'**
  String get profileGroupContactsIntoFamilyWorkplace;

  /// No description provided for @profileCreateFirstGroup.
  ///
  /// In en, this message translates to:
  /// **'Create First Group'**
  String get profileCreateFirstGroup;

  /// No description provided for @profileInstantEmergencyAlert.
  ///
  /// In en, this message translates to:
  /// **'Instant Emergency Alert'**
  String get profileInstantEmergencyAlert;

  /// No description provided for @profileBroadcastAnAlertToAll.
  ///
  /// In en, this message translates to:
  /// **'Broadcast an alert to all contacts in 1 tap'**
  String get profileBroadcastAnAlertToAll;

  /// No description provided for @profileFailedToSaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Failed to save group'**
  String get profileFailedToSaveGroup;

  /// No description provided for @profileEditSafetyGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit Safety Group'**
  String get profileEditSafetyGroup;

  /// No description provided for @profileNewSafetyGroup.
  ///
  /// In en, this message translates to:
  /// **'New Safety Group'**
  String get profileNewSafetyGroup;

  /// No description provided for @profileGroupName.
  ///
  /// In en, this message translates to:
  /// **'Group Name *'**
  String get profileGroupName;

  /// No description provided for @profileEGFamilyWorkplaceNeighbors.
  ///
  /// In en, this message translates to:
  /// **'e.g. Family, Workplace, Neighbors'**
  String get profileEGFamilyWorkplaceNeighbors;

  /// No description provided for @profileDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (Optional)'**
  String get profileDescriptionOptional;

  /// No description provided for @profileEGPrimaryFamilyContacts.
  ///
  /// In en, this message translates to:
  /// **'e.g. Primary family contacts for emergencies'**
  String get profileEGPrimaryFamilyContacts;

  /// No description provided for @profileSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get profileSaveChanges;

  /// No description provided for @profileCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get profileCreateGroup;

  /// No description provided for @profileManageGroupNameMembers.
  ///
  /// In en, this message translates to:
  /// **'Manage \"{name}\" Members'**
  String profileManageGroupNameMembers(String name);

  /// No description provided for @profileSelectContactsThatBelongTo.
  ///
  /// In en, this message translates to:
  /// **'Select contacts that belong to this emergency safety group:'**
  String get profileSelectContactsThatBelongTo;

  /// No description provided for @profileNoEmergencyContactsFoundAdd.
  ///
  /// In en, this message translates to:
  /// **'No emergency contacts found. Add contacts first.'**
  String get profileNoEmergencyContactsFoundAdd;

  /// No description provided for @profileRegisteredOrganDonor.
  ///
  /// In en, this message translates to:
  /// **'Registered Organ Donor'**
  String get profileRegisteredOrganDonor;

  /// No description provided for @profileDisplaysVerifiedDonorStatusOn.
  ///
  /// In en, this message translates to:
  /// **'Displays verified donor status on emergency scan'**
  String get profileDisplaysVerifiedDonorStatusOn;

  /// No description provided for @profileCropProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Crop Profile Photo'**
  String get profileCropProfilePhoto;

  /// No description provided for @profileProfilePhotoUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated successfully!'**
  String get profileProfilePhotoUpdatedSuccessfully;

  /// No description provided for @profileErrorSelectingImageE.
  ///
  /// In en, this message translates to:
  /// **'Error selecting image: {error}'**
  String profileErrorSelectingImageE(String error);

  /// No description provided for @profileProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile Photo'**
  String get profileProfilePhoto;

  /// No description provided for @profileTakeAPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get profileTakeAPhoto;

  /// No description provided for @profileUseDeviceCamera.
  ///
  /// In en, this message translates to:
  /// **'Use device camera'**
  String get profileUseDeviceCamera;

  /// No description provided for @profileChooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get profileChooseFromGallery;

  /// No description provided for @profileSelectExistingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Select existing photo'**
  String get profileSelectExistingPhoto;

  /// No description provided for @profileRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get profileRemovePhoto;

  /// No description provided for @profileRevertToDefaultInitials.
  ///
  /// In en, this message translates to:
  /// **'Revert to default initials'**
  String get profileRevertToDefaultInitials;

  /// No description provided for @profileChangeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change Profile Photo'**
  String get profileChangeProfilePhoto;

  /// No description provided for @profileAddProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add Profile Photo'**
  String get profileAddProfilePhoto;

  /// No description provided for @profileProfileUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully!'**
  String get profileProfileUpdatedSuccessfully;

  /// No description provided for @profileEditPatientProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Patient Profile'**
  String get profileEditPatientProfile;

  /// No description provided for @profilePersonalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get profilePersonalInformation;

  /// No description provided for @profileFullLegalName.
  ///
  /// In en, this message translates to:
  /// **'Full Legal Name'**
  String get profileFullLegalName;

  /// No description provided for @profileAgeYears.
  ///
  /// In en, this message translates to:
  /// **'Age (Years)'**
  String get profileAgeYears;

  /// No description provided for @profileGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profileGender;

  /// No description provided for @profileEmergencyMedicalInfo.
  ///
  /// In en, this message translates to:
  /// **'Emergency Medical Info'**
  String get profileEmergencyMedicalInfo;

  /// No description provided for @profileSurgicalHistoryImplants.
  ///
  /// In en, this message translates to:
  /// **'Surgical History & Implants'**
  String get profileSurgicalHistoryImplants;

  /// No description provided for @profilePastMajorSurgeries.
  ///
  /// In en, this message translates to:
  /// **'Past Major Surgeries'**
  String get profilePastMajorSurgeries;

  /// No description provided for @profileMedicalImplantsDevices.
  ///
  /// In en, this message translates to:
  /// **'Medical Implants / Devices'**
  String get profileMedicalImplantsDevices;

  /// No description provided for @profilePrimaryPhysician.
  ///
  /// In en, this message translates to:
  /// **'Primary Physician'**
  String get profilePrimaryPhysician;

  /// No description provided for @profileDoctorClinicName.
  ///
  /// In en, this message translates to:
  /// **'Doctor / Clinic Name'**
  String get profileDoctorClinicName;

  /// No description provided for @profileDoctorContactNumber.
  ///
  /// In en, this message translates to:
  /// **'Doctor Contact Number'**
  String get profileDoctorContactNumber;

  /// No description provided for @profileSaveAllChanges.
  ///
  /// In en, this message translates to:
  /// **'Save All Changes'**
  String get profileSaveAllChanges;

  /// No description provided for @profileReportSavedInCacheFile.
  ///
  /// In en, this message translates to:
  /// **'Report saved in cache: {file}'**
  String profileReportSavedInCacheFile(String file);

  /// No description provided for @profileCouldNotSavePdfE.
  ///
  /// In en, this message translates to:
  /// **'Could not save PDF: {error}'**
  String profileCouldNotSavePdfE(String error);

  /// No description provided for @profileCouldNotSharePdfE.
  ///
  /// In en, this message translates to:
  /// **'Could not share PDF: {error}'**
  String profileCouldNotSharePdfE(String error);

  /// No description provided for @profileHealthReportPdf.
  ///
  /// In en, this message translates to:
  /// **'Health Report (PDF)'**
  String get profileHealthReportPdf;

  /// No description provided for @profileSaveToCache.
  ///
  /// In en, this message translates to:
  /// **'Save to Cache'**
  String get profileSaveToCache;

  /// No description provided for @profileSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get profileSharePdf;

  /// No description provided for @profileSavePdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get profileSavePdf;

  /// No description provided for @profileShareEmail.
  ///
  /// In en, this message translates to:
  /// **'Share / Email'**
  String get profileShareEmail;

  /// No description provided for @profilePrivacyVisibilityControls.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Visibility Controls'**
  String get profilePrivacyVisibilityControls;

  /// No description provided for @profileDpdpa2023Compliant.
  ///
  /// In en, this message translates to:
  /// **'DPDPA 2023 Compliant'**
  String get profileDpdpa2023Compliant;

  /// No description provided for @profileControlExactlyWhatInformationIs.
  ///
  /// In en, this message translates to:
  /// **'Control exactly what information is visible to emergency first responders when they scan your physical QR code or medical tag.'**
  String get profileControlExactlyWhatInformationIs;

  /// No description provided for @profilePublicQrScanFieldVisibility.
  ///
  /// In en, this message translates to:
  /// **'Public QR Scan Field Visibility'**
  String get profilePublicQrScanFieldVisibility;

  /// No description provided for @profileShowFullLegalName.
  ///
  /// In en, this message translates to:
  /// **'Show Full Legal Name'**
  String get profileShowFullLegalName;

  /// No description provided for @profileAllowsRespondersToAddressYou.
  ///
  /// In en, this message translates to:
  /// **'Allows responders to address you by name and verify identity at the hospital.'**
  String get profileAllowsRespondersToAddressYou;

  /// No description provided for @profileShowAge.
  ///
  /// In en, this message translates to:
  /// **'Show Age'**
  String get profileShowAge;

  /// No description provided for @profileHelpsParamedicsKnowPatientAge.
  ///
  /// In en, this message translates to:
  /// **'Helps paramedics know patient age for pediatric or geriatric drug dosages.'**
  String get profileHelpsParamedicsKnowPatientAge;

  /// No description provided for @profileShowProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Show Profile Photo'**
  String get profileShowProfilePhoto;

  /// No description provided for @profileProvidesVisualPhotoVerificationFor.
  ///
  /// In en, this message translates to:
  /// **'Provides visual photo verification for unresponsive trauma patients.'**
  String get profileProvidesVisualPhotoVerificationFor;

  /// No description provided for @profileShowInsuranceInformation.
  ///
  /// In en, this message translates to:
  /// **'Show Insurance Information'**
  String get profileShowInsuranceInformation;

  /// No description provided for @profileSharesYourInsuranceProviderAnd.
  ///
  /// In en, this message translates to:
  /// **'Shares your insurance provider and policy number on emergency QR scans.'**
  String get profileSharesYourInsuranceProviderAnd;

  /// No description provided for @profileAlwaysVisibleDuringEmergencyScans.
  ///
  /// In en, this message translates to:
  /// **'Always Visible During Emergency Scans:'**
  String get profileAlwaysVisibleDuringEmergencyScans;

  /// No description provided for @profileBloodGroupRhType.
  ///
  /// In en, this message translates to:
  /// **'Blood Group & Rh Type'**
  String get profileBloodGroupRhType;

  /// No description provided for @profileSevereDrugFoodAllergies.
  ///
  /// In en, this message translates to:
  /// **'Severe Drug & Food Allergies'**
  String get profileSevereDrugFoodAllergies;

  /// No description provided for @profileChangesAreSavedInstantlyTo.
  ///
  /// In en, this message translates to:
  /// **'Changes are saved instantly to your secure cloud profile.'**
  String get profileChangesAreSavedInstantlyTo;

  /// No description provided for @qrIdQruid.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String qrIdQruid(String id);

  /// No description provided for @qrScanForEmergencyMedicalProfile.
  ///
  /// In en, this message translates to:
  /// **'SCAN FOR EMERGENCY MEDICAL PROFILE'**
  String get qrScanForEmergencyMedicalProfile;

  /// No description provided for @qrPersonalizedQrCardSavedAs.
  ///
  /// In en, this message translates to:
  /// **'Personalized QR Card saved as PNG'**
  String get qrPersonalizedQrCardSavedAs;

  /// No description provided for @qrFailedToDownloadQrCard.
  ///
  /// In en, this message translates to:
  /// **'Failed to download QR card: {error}'**
  String qrFailedToDownloadQrCard(String error);

  /// No description provided for @qrRegenerateQrCode.
  ///
  /// In en, this message translates to:
  /// **'Regenerate QR Code?'**
  String get qrRegenerateQrCode;

  /// No description provided for @qrThisWillPermanentlyDeactivateYour.
  ///
  /// In en, this message translates to:
  /// **'This will permanently deactivate your existing QR code. Any physical stickers, cards, or keychains with the previous QR code will immediately stop working.'**
  String get qrThisWillPermanentlyDeactivateYour;

  /// No description provided for @qrYesRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Yes, Regenerate'**
  String get qrYesRegenerate;

  /// No description provided for @qrNewQrCodeGeneratedOld.
  ///
  /// In en, this message translates to:
  /// **'New QR code generated! Old QR is invalidated.'**
  String get qrNewQrCodeGeneratedOld;

  /// No description provided for @qrEmergencyQrCode.
  ///
  /// In en, this message translates to:
  /// **'Emergency QR Code'**
  String get qrEmergencyQrCode;

  /// No description provided for @qrPreviewResponderPage.
  ///
  /// In en, this message translates to:
  /// **'Preview Responder Page'**
  String get qrPreviewResponderPage;

  /// No description provided for @qrShareQr.
  ///
  /// In en, this message translates to:
  /// **'Share QR'**
  String get qrShareQr;

  /// No description provided for @qrViewingOfflineCachedQrCode.
  ///
  /// In en, this message translates to:
  /// **'Viewing offline cached QR code. Available without internet.'**
  String get qrViewingOfflineCachedQrCode;

  /// No description provided for @qrQrTagIsCurrentlyDeactivated.
  ///
  /// In en, this message translates to:
  /// **'QR tag is currently DEACTIVATED. Scanning will return a deactivated notice to responders.'**
  String get qrQrTagIsCurrentlyDeactivated;

  /// No description provided for @qrShareSave.
  ///
  /// In en, this message translates to:
  /// **'Share / Save'**
  String get qrShareSave;

  /// No description provided for @qrPreviewPage.
  ///
  /// In en, this message translates to:
  /// **'Preview Page'**
  String get qrPreviewPage;

  /// No description provided for @qrGeneratingPng.
  ///
  /// In en, this message translates to:
  /// **'Generating PNG...'**
  String get qrGeneratingPng;

  /// No description provided for @qrDownloadQrCard.
  ///
  /// In en, this message translates to:
  /// **'Download QR Card'**
  String get qrDownloadQrCard;

  /// No description provided for @qrRegenerating.
  ///
  /// In en, this message translates to:
  /// **'Regenerating...'**
  String get qrRegenerating;

  /// No description provided for @qrRegenerateQrCode2.
  ///
  /// In en, this message translates to:
  /// **'Regenerate QR Code'**
  String get qrRegenerateQrCode2;

  /// No description provided for @qrResponderPagePreview.
  ///
  /// In en, this message translates to:
  /// **'Responder Page Preview'**
  String get qrResponderPagePreview;

  /// No description provided for @qrReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get qrReload;

  /// No description provided for @qrOpenInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in Browser'**
  String get qrOpenInBrowser;

  /// No description provided for @qrUnableToLoadResponderPreview.
  ///
  /// In en, this message translates to:
  /// **'Unable to load responder preview'**
  String get qrUnableToLoadResponderPreview;

  /// No description provided for @qrTargetTargeturlNpleaseVerifyYour.
  ///
  /// In en, this message translates to:
  /// **'Target: {url}\nPlease verify your internet connection or open in browser.'**
  String qrTargetTargeturlNpleaseVerifyYour(String url);

  /// No description provided for @qrRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get qrRetry;

  /// No description provided for @qrQrCodeSavedToPhoto.
  ///
  /// In en, this message translates to:
  /// **'✅ QR Code saved to photo gallery!'**
  String get qrQrCodeSavedToPhoto;

  /// No description provided for @qrFailedToSaveETostring.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String qrFailedToSaveETostring(String error);

  /// No description provided for @qrHereIsMyGoldenHour.
  ///
  /// In en, this message translates to:
  /// **'Here is my Golden Hour Emergency Medical QR Code. In an emergency, first responders can scan this to view my critical medical profile: {url}'**
  String qrHereIsMyGoldenHour(String url);

  /// No description provided for @qrFailedToShareETostring.
  ///
  /// In en, this message translates to:
  /// **'Failed to share: {error}'**
  String qrFailedToShareETostring(String error);

  /// No description provided for @qrShareEmergencyQr.
  ///
  /// In en, this message translates to:
  /// **'Share Emergency QR'**
  String get qrShareEmergencyQr;

  /// No description provided for @qrEmergencyMedicalId.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY MEDICAL ID'**
  String get qrEmergencyMedicalId;

  /// No description provided for @qrNoQrData.
  ///
  /// In en, this message translates to:
  /// **'No QR Data'**
  String get qrNoQrData;

  /// No description provided for @qrBloodGroup.
  ///
  /// In en, this message translates to:
  /// **'BLOOD GROUP'**
  String get qrBloodGroup;

  /// No description provided for @qrScanWithAnySmartphoneCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan with any smartphone camera'**
  String get qrScanWithAnySmartphoneCamera;

  /// No description provided for @qrSaveQrCardToGallery.
  ///
  /// In en, this message translates to:
  /// **'Save QR Card to Gallery (PNG)'**
  String get qrSaveQrCardToGallery;

  /// No description provided for @qrShareQrImageToFamily.
  ///
  /// In en, this message translates to:
  /// **'Share QR Image to Family / Doctor'**
  String get qrShareQrImageToFamily;

  /// No description provided for @qrCopySharePublicLink.
  ///
  /// In en, this message translates to:
  /// **'Copy & Share Public Link'**
  String get qrCopySharePublicLink;

  /// No description provided for @qrEmergencyQrCode2.
  ///
  /// In en, this message translates to:
  /// **'Emergency QR code'**
  String get qrEmergencyQrCode2;

  /// No description provided for @qrQrCodeNotGeneratedYet.
  ///
  /// In en, this message translates to:
  /// **'QR Code not generated yet'**
  String get qrQrCodeNotGeneratedYet;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderNonBinary.
  ///
  /// In en, this message translates to:
  /// **'Non-binary'**
  String get genderNonBinary;

  /// No description provided for @genderPreferNotToSay.
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get genderPreferNotToSay;

  /// No description provided for @missingFieldAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get missingFieldAge;

  /// No description provided for @insuranceProviderRequired.
  ///
  /// In en, this message translates to:
  /// **'Provider name is required'**
  String get insuranceProviderRequired;

  /// No description provided for @insurancePolicyRequired.
  ///
  /// In en, this message translates to:
  /// **'Policy number is required'**
  String get insurancePolicyRequired;

  /// No description provided for @groupMenuManageMembers.
  ///
  /// In en, this message translates to:
  /// **'Manage Members'**
  String get groupMenuManageMembers;

  /// No description provided for @groupMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Group'**
  String get groupMenuEdit;

  /// No description provided for @groupMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get groupMenuDelete;

  /// No description provided for @groupUpdated.
  ///
  /// In en, this message translates to:
  /// **'Group updated'**
  String get groupUpdated;

  /// No description provided for @groupCreated.
  ///
  /// In en, this message translates to:
  /// **'Group created'**
  String get groupCreated;

  /// No description provided for @groupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a group name'**
  String get groupNameRequired;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @commonNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get commonNotAvailable;

  /// No description provided for @commonPatient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get commonPatient;

  /// No description provided for @nfcStoredUrl.
  ///
  /// In en, this message translates to:
  /// **'Stored URL: {url}'**
  String nfcStoredUrl(String url);

  /// No description provided for @nfcDetectedUid.
  ///
  /// In en, this message translates to:
  /// **'Detected UID: {uid}'**
  String nfcDetectedUid(String uid);

  /// No description provided for @nfcHoldTag.
  ///
  /// In en, this message translates to:
  /// **'Hold an NTAG213 / NTAG215 tag against the back of your phone...'**
  String get nfcHoldTag;

  /// No description provided for @nfcTagWritten.
  ///
  /// In en, this message translates to:
  /// **'Tag written successfully!'**
  String get nfcTagWritten;

  /// No description provided for @profilePhotoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload photo'**
  String get profilePhotoUploadFailed;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update profile'**
  String get profileUpdateFailed;

  /// No description provided for @profileFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required'**
  String get profileFullNameRequired;

  /// No description provided for @profileValidAge.
  ///
  /// In en, this message translates to:
  /// **'Valid age 0-130'**
  String get profileValidAge;

  /// No description provided for @profileAgeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 28'**
  String get profileAgeHint;

  /// No description provided for @profileSurgeriesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Appendectomy, CABG Bypass'**
  String get profileSurgeriesHint;

  /// No description provided for @profileImplantsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Titanium plate, Pacemaker'**
  String get profileImplantsHint;

  /// No description provided for @idCardShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour Emergency ID Card'**
  String get idCardShareSubject;

  /// No description provided for @idCardAllergiesLine.
  ///
  /// In en, this message translates to:
  /// **'Allergies: {list}'**
  String idCardAllergiesLine(String list);

  /// No description provided for @idCardNoneListed.
  ///
  /// In en, this message translates to:
  /// **'None listed'**
  String get idCardNoneListed;

  /// No description provided for @idCardContactsLine.
  ///
  /// In en, this message translates to:
  /// **'Contacts: {list}'**
  String idCardContactsLine(String list);

  /// No description provided for @idCardInsuranceLine.
  ///
  /// In en, this message translates to:
  /// **'Insurance: {provider} • Policy {policy}'**
  String idCardInsuranceLine(String provider, String policy);

  /// No description provided for @idCardInsuranceExpiry.
  ///
  /// In en, this message translates to:
  /// **' • Exp {date}'**
  String idCardInsuranceExpiry(String date);

  /// No description provided for @broadcastToGroup.
  ///
  /// In en, this message translates to:
  /// **'Broadcast to \"{name}\"'**
  String broadcastToGroup(String name);

  /// No description provided for @broadcastToAll.
  ///
  /// In en, this message translates to:
  /// **'Broadcast to All Contacts'**
  String get broadcastToAll;

  /// No description provided for @privacyBloodGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Vital emergency identification parameter for critical care teams'**
  String get privacyBloodGroupHint;

  /// No description provided for @privacyAllergiesHint.
  ///
  /// In en, this message translates to:
  /// **'Alerts responders to critical substance and food sensitivities'**
  String get privacyAllergiesHint;

  /// No description provided for @privacyContactsHint.
  ///
  /// In en, this message translates to:
  /// **'Essential to notify loved ones and next of kin'**
  String get privacyContactsHint;

  /// No description provided for @qrUidLabel.
  ///
  /// In en, this message translates to:
  /// **'UID: {uid}'**
  String qrUidLabel(String uid);

  /// No description provided for @qrShareImageSubject.
  ///
  /// In en, this message translates to:
  /// **'My Golden Hour Emergency QR Code'**
  String get qrShareImageSubject;

  /// No description provided for @qrShareLinkText.
  ///
  /// In en, this message translates to:
  /// **'Here is my Golden Hour Emergency Medical Link: {url}'**
  String qrShareLinkText(String url);

  /// No description provided for @qrShareLinkSubject.
  ///
  /// In en, this message translates to:
  /// **'Emergency Medical Profile'**
  String get qrShareLinkSubject;

  /// No description provided for @qrRegenerateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to regenerate QR code.'**
  String get qrRegenerateFailed;

  /// No description provided for @aiGuidanceAiEmergencyGuidance.
  ///
  /// In en, this message translates to:
  /// **'AI Emergency Guidance'**
  String get aiGuidanceAiEmergencyGuidance;

  /// No description provided for @aiGuidanceEmergencySafetyDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY SAFETY DISCLAIMER'**
  String get aiGuidanceEmergencySafetyDisclaimer;

  /// No description provided for @aiGuidanceCall112.
  ///
  /// In en, this message translates to:
  /// **'Call 112'**
  String get aiGuidanceCall112;

  /// No description provided for @aiGuidanceAiSuggestionsProvideFirstAid.
  ///
  /// In en, this message translates to:
  /// **'AI suggestions provide first-aid support only and do not replace professional medical diagnosis or clinical care. Call 112 or 108 immediately in life-threatening emergencies.'**
  String get aiGuidanceAiSuggestionsProvideFirstAid;

  /// No description provided for @aiGuidanceDescribeTheEmergencySituation.
  ///
  /// In en, this message translates to:
  /// **'Describe the emergency situation'**
  String get aiGuidanceDescribeTheEmergencySituation;

  /// No description provided for @aiGuidanceEGMotorbikeFallDeep.
  ///
  /// In en, this message translates to:
  /// **'e.g. Motorbike fall, deep cut on arm with steady bleeding...'**
  String get aiGuidanceEGMotorbikeFallDeep;

  /// No description provided for @aiGuidanceGeneratingSafetySteps.
  ///
  /// In en, this message translates to:
  /// **'Generating Safety Steps...'**
  String get aiGuidanceGeneratingSafetySteps;

  /// No description provided for @aiGuidanceGetEmergencyGuidance.
  ///
  /// In en, this message translates to:
  /// **'Get Emergency Guidance'**
  String get aiGuidanceGetEmergencyGuidance;

  /// No description provided for @aiGuidanceAnalyzingEmergencySituationSafely.
  ///
  /// In en, this message translates to:
  /// **'Analyzing emergency situation safely...'**
  String get aiGuidanceAnalyzingEmergencySituationSafely;

  /// No description provided for @aiGuidanceSituationalSummary.
  ///
  /// In en, this message translates to:
  /// **'Situational Summary'**
  String get aiGuidanceSituationalSummary;

  /// No description provided for @aiGuidanceOfflineProtocol.
  ///
  /// In en, this message translates to:
  /// **'Offline Protocol'**
  String get aiGuidanceOfflineProtocol;

  /// No description provided for @aiGuidanceImmediateFirstAidSteps.
  ///
  /// In en, this message translates to:
  /// **'Immediate First-Aid Steps'**
  String get aiGuidanceImmediateFirstAidSteps;

  /// No description provided for @aiGuidanceWarningSignsToWatch.
  ///
  /// In en, this message translates to:
  /// **'Warning Signs to Watch'**
  String get aiGuidanceWarningSignsToWatch;

  /// No description provided for @locationLiveEmergencyRadar.
  ///
  /// In en, this message translates to:
  /// **'Live Emergency Radar'**
  String get locationLiveEmergencyRadar;

  /// No description provided for @locationRefreshNearbyResponders.
  ///
  /// In en, this message translates to:
  /// **'Refresh Nearby Responders'**
  String get locationRefreshNearbyResponders;

  /// No description provided for @locationBroadcastGpsCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Broadcast GPS Coordinates'**
  String get locationBroadcastGpsCoordinates;

  /// No description provided for @locationSafeZoneCenterAnchoredTo.
  ///
  /// In en, this message translates to:
  /// **'Safe-zone center anchored to your current location!'**
  String get locationSafeZoneCenterAnchoredTo;

  /// No description provided for @locationCouldNotOpenMapE.
  ///
  /// In en, this message translates to:
  /// **'Could not open map: {error}'**
  String locationCouldNotOpenMapE(String error);

  /// No description provided for @locationLiveRadarActive.
  ///
  /// In en, this message translates to:
  /// **'Live Radar Active'**
  String get locationLiveRadarActive;

  /// No description provided for @locationLocationSharingPaused.
  ///
  /// In en, this message translates to:
  /// **'Location Sharing Paused'**
  String get locationLocationSharingPaused;

  /// No description provided for @locationStreamingEncryptedCoordinatesToResponders.
  ///
  /// In en, this message translates to:
  /// **'Streaming encrypted coordinates to responders'**
  String get locationStreamingEncryptedCoordinatesToResponders;

  /// No description provided for @locationEnableToViewNearbyPeers.
  ///
  /// In en, this message translates to:
  /// **'Enable to view nearby peers & monitor safe zone'**
  String get locationEnableToViewNearbyPeers;

  /// No description provided for @locationAcquiringGpsFix.
  ///
  /// In en, this message translates to:
  /// **'Acquiring GPS fix...'**
  String get locationAcquiringGpsFix;

  /// No description provided for @locationSafeZoneRadiusM.
  ///
  /// In en, this message translates to:
  /// **'Safe Zone: {radius}m'**
  String locationSafeZoneRadiusM(String radius);

  /// No description provided for @locationOpenMyLocationInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open my location in Maps'**
  String get locationOpenMyLocationInMaps;

  /// No description provided for @locationEmergencySafeZonePerimeter.
  ///
  /// In en, this message translates to:
  /// **'Emergency Safe-Zone Perimeter'**
  String get locationEmergencySafeZonePerimeter;

  /// No description provided for @locationSelectBoundaryDistanceYouWill.
  ///
  /// In en, this message translates to:
  /// **'Select boundary distance. You will receive real-time breach alerts if you move outside this perimeter.'**
  String get locationSelectBoundaryDistanceYouWill;

  /// No description provided for @locationAnchorSafeZoneCenterTo.
  ///
  /// In en, this message translates to:
  /// **'Anchor Safe-Zone Center to Current Position'**
  String get locationAnchorSafeZoneCenterTo;

  /// No description provided for @locationNearbyEmergencyResponders.
  ///
  /// In en, this message translates to:
  /// **'Nearby Emergency Responders'**
  String get locationNearbyEmergencyResponders;

  /// No description provided for @locationPeersLengthActive.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String locationPeersLengthActive(int count);

  /// No description provided for @locationNoActiveRespondersWithin10.
  ///
  /// In en, this message translates to:
  /// **'No active responders within 10 km'**
  String get locationNoActiveRespondersWithin10;

  /// No description provided for @locationRespondersWithinRangeWillAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Responders within range will automatically appear here on your live radar.'**
  String get locationRespondersWithinRangeWillAutomatically;

  /// No description provided for @locationPeerDistancemetersTostringasfixed0Meters.
  ///
  /// In en, this message translates to:
  /// **'{meters} meters away • Live'**
  String locationPeerDistancemetersTostringasfixed0Meters(String meters);

  /// No description provided for @locationActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get locationActive;

  /// No description provided for @locationNavigateToResponder.
  ///
  /// In en, this message translates to:
  /// **'Navigate to Responder'**
  String get locationNavigateToResponder;

  /// No description provided for @nearbyNearbyEmergencyCare.
  ///
  /// In en, this message translates to:
  /// **'Nearby Emergency Care'**
  String get nearbyNearbyEmergencyCare;

  /// No description provided for @nearbyListOnly.
  ///
  /// In en, this message translates to:
  /// **'List Only'**
  String get nearbyListOnly;

  /// No description provided for @nearbyShowMap.
  ///
  /// In en, this message translates to:
  /// **'Show Map'**
  String get nearbyShowMap;

  /// No description provided for @nearbyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get nearbyRefresh;

  /// No description provided for @nearbyRadius.
  ///
  /// In en, this message translates to:
  /// **'Radius: '**
  String get nearbyRadius;

  /// No description provided for @nearbyNoFacilitiesFoundWithinSelected.
  ///
  /// In en, this message translates to:
  /// **'No facilities found within selected radius.'**
  String get nearbyNoFacilitiesFoundWithinSelected;

  /// No description provided for @nearbyPlacesLengthNearbyRadiusmeters1000.
  ///
  /// In en, this message translates to:
  /// **'{count} nearby • {km} km'**
  String nearbyPlacesLengthNearbyRadiusmeters1000(int count, int km);

  /// No description provided for @nearbyCouldNotOpenUri.
  ///
  /// In en, this message translates to:
  /// **'Could not open {target}'**
  String nearbyCouldNotOpenUri(String target);

  /// No description provided for @nearbyClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get nearbyClosed;

  /// No description provided for @nearbyCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get nearbyCall;

  /// No description provided for @nearbyGetDirections.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get nearbyGetDirections;

  /// No description provided for @notificationsNotificationCentre.
  ///
  /// In en, this message translates to:
  /// **'Notification Centre'**
  String get notificationsNotificationCentre;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark All Read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notificationsAll;

  /// No description provided for @notificationsUnreadStateUnreadcount.
  ///
  /// In en, this message translates to:
  /// **'Unread ({count})'**
  String notificationsUnreadStateUnreadcount(int count);

  /// No description provided for @notificationsYouAreAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up!'**
  String get notificationsYouAreAllCaughtUp;

  /// No description provided for @notificationsMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark Read'**
  String get notificationsMarkRead;

  /// No description provided for @notificationsMarkAsFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'Mark as False Alarm?'**
  String get notificationsMarkAsFalseAlarm;

  /// No description provided for @notificationsThisInformsEmergencyContactsThat.
  ///
  /// In en, this message translates to:
  /// **'This informs emergency contacts that this scan was not an actual trauma incident.'**
  String get notificationsThisInformsEmergencyContactsThat;

  /// No description provided for @notificationsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get notificationsConfirm;

  /// No description provided for @notificationsNotificationsAlerts.
  ///
  /// In en, this message translates to:
  /// **'Notifications & Alerts'**
  String get notificationsNotificationsAlerts;

  /// No description provided for @notificationsComposeSendFcmPushAlert.
  ///
  /// In en, this message translates to:
  /// **'Compose & Send FCM Push Alert'**
  String get notificationsComposeSendFcmPushAlert;

  /// No description provided for @notificationsEmergencyScanLogStateEvents.
  ///
  /// In en, this message translates to:
  /// **'Emergency Scan Log ({count})'**
  String notificationsEmergencyScanLogStateEvents(int count);

  /// No description provided for @notificationsInstantEmergencyAlerting.
  ///
  /// In en, this message translates to:
  /// **'Instant Emergency Alerting'**
  String get notificationsInstantEmergencyAlerting;

  /// No description provided for @notificationsFcmPushAndWhatsappChannels.
  ///
  /// In en, this message translates to:
  /// **'FCM Push and WhatsApp channels are active for all emergency tag scans.'**
  String get notificationsFcmPushAndWhatsappChannels;

  /// No description provided for @notificationsNoEmergencyScansRecorded.
  ///
  /// In en, this message translates to:
  /// **'No Emergency Scans Recorded'**
  String get notificationsNoEmergencyScansRecorded;

  /// No description provided for @notificationsWhenFirstRespondersOrBystanders.
  ///
  /// In en, this message translates to:
  /// **'When first responders or bystanders scan your QR code, real-time alerts and scene details will appear here.'**
  String get notificationsWhenFirstRespondersOrBystanders;

  /// No description provided for @notificationsEmergencyAlertImmediateAction.
  ///
  /// In en, this message translates to:
  /// **'🚨 Emergency Alert — Immediate Action'**
  String get notificationsEmergencyAlertImmediateAction;

  /// No description provided for @notificationsSafetyProfileWasAccessedTap.
  ///
  /// In en, this message translates to:
  /// **'Safety profile was accessed. Tap to review scene coordinates.'**
  String get notificationsSafetyProfileWasAccessedTap;

  /// No description provided for @notificationsPushDispatchedResSuccesscountDelivered.
  ///
  /// In en, this message translates to:
  /// **'Push dispatched! ({count} delivered)'**
  String notificationsPushDispatchedResSuccesscountDelivered(int count);

  /// No description provided for @notificationsComposePushNotification.
  ///
  /// In en, this message translates to:
  /// **'Compose Push Notification'**
  String get notificationsComposePushNotification;

  /// No description provided for @notificationsNotificationCategory.
  ///
  /// In en, this message translates to:
  /// **'Notification Category:'**
  String get notificationsNotificationCategory;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notificationsTitle;

  /// No description provided for @notificationsMessageBody.
  ///
  /// In en, this message translates to:
  /// **'Message Body'**
  String get notificationsMessageBody;

  /// No description provided for @notificationsDataOnlySilentBackgroundSync.
  ///
  /// In en, this message translates to:
  /// **'Data-Only (Silent Background Sync)'**
  String get notificationsDataOnlySilentBackgroundSync;

  /// No description provided for @notificationsRoutesDataPacketDirectlyTo.
  ///
  /// In en, this message translates to:
  /// **'Routes data packet directly to background handler without top banner.'**
  String get notificationsRoutesDataPacketDirectlyTo;

  /// No description provided for @notificationsDispatchPushNotification.
  ///
  /// In en, this message translates to:
  /// **'Dispatch Push Notification'**
  String get notificationsDispatchPushNotification;

  /// No description provided for @notificationsScanEventFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'Scan Event (False Alarm)'**
  String get notificationsScanEventFalseAlarm;

  /// No description provided for @notificationsEmergencyQrScanned.
  ///
  /// In en, this message translates to:
  /// **'Emergency QR Scanned'**
  String get notificationsEmergencyQrScanned;

  /// No description provided for @notificationsFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'False Alarm'**
  String get notificationsFalseAlarm;

  /// No description provided for @notificationsViewGpsLocationOnGoogle.
  ///
  /// In en, this message translates to:
  /// **'View GPS Location on Google Maps'**
  String get notificationsViewGpsLocationOnGoogle;

  /// No description provided for @notificationsFalseAlarm2.
  ///
  /// In en, this message translates to:
  /// **'False Alarm?'**
  String get notificationsFalseAlarm2;

  /// No description provided for @offlineGuidesCouldNotOpenPhoneDialer.
  ///
  /// In en, this message translates to:
  /// **'Could not open phone dialer for 112.'**
  String get offlineGuidesCouldNotOpenPhoneDialer;

  /// No description provided for @offlineGuidesEmergencyGuide.
  ///
  /// In en, this message translates to:
  /// **'Emergency Guide'**
  String get offlineGuidesEmergencyGuide;

  /// No description provided for @offlineGuidesShareGuide.
  ///
  /// In en, this message translates to:
  /// **'Share Guide'**
  String get offlineGuidesShareGuide;

  /// No description provided for @offlineGuidesBackToGuides.
  ///
  /// In en, this message translates to:
  /// **'Back to Guides'**
  String get offlineGuidesBackToGuides;

  /// No description provided for @offlineGuidesGuideReadtimeminutesMinRead.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min read'**
  String offlineGuidesGuideReadtimeminutesMinRead(int minutes);

  /// No description provided for @offlineGuidesEmergencyNoticeIfThisIs.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY NOTICE: If this is an active life-threatening crisis, call emergency services (112 / 911 / 108) immediately. Follow these instructions as bystander guidance while help is en route.'**
  String get offlineGuidesEmergencyNoticeIfThisIs;

  /// No description provided for @offlineGuidesEmergencySafetyGuides.
  ///
  /// In en, this message translates to:
  /// **'Emergency Safety Guides'**
  String get offlineGuidesEmergencySafetyGuides;

  /// No description provided for @offlineGuides100Offline.
  ///
  /// In en, this message translates to:
  /// **'100% Offline'**
  String get offlineGuides100Offline;

  /// No description provided for @offlineGuidesSearchGuidesEGCpr.
  ///
  /// In en, this message translates to:
  /// **'Search guides (e.g. CPR, bleeding, burns)...'**
  String get offlineGuidesSearchGuidesEGCpr;

  /// No description provided for @offlineGuidesNoGuidesFound.
  ///
  /// In en, this message translates to:
  /// **'No guides found'**
  String get offlineGuidesNoGuidesFound;

  /// No description provided for @offlineGuidesNoEmergencyGuidesMatchSearchcontroller.
  ///
  /// In en, this message translates to:
  /// **'No emergency guides match \"{query}\".'**
  String offlineGuidesNoEmergencyGuidesMatchSearchcontroller(String query);

  /// No description provided for @offlineGuidesNoGuidesAvailableInThis.
  ///
  /// In en, this message translates to:
  /// **'No guides available in this category.'**
  String get offlineGuidesNoGuidesAvailableInThis;

  /// No description provided for @offlineGuidesResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get offlineGuidesResetFilters;

  /// No description provided for @scanHistoryScanEventNotFound.
  ///
  /// In en, this message translates to:
  /// **'Scan event not found'**
  String get scanHistoryScanEventNotFound;

  /// No description provided for @scanHistoryScanEventDetails.
  ///
  /// In en, this message translates to:
  /// **'Scan Event Details'**
  String get scanHistoryScanEventDetails;

  /// No description provided for @scanHistoryEmergencyScanHistory.
  ///
  /// In en, this message translates to:
  /// **'Emergency Scan History'**
  String get scanHistoryEmergencyScanHistory;

  /// No description provided for @scanHistoryAllActivityStateTotalcount.
  ///
  /// In en, this message translates to:
  /// **'All Activity ({count})'**
  String scanHistoryAllActivityStateTotalcount(int count);

  /// No description provided for @scanHistoryNoEmergencyScansYet.
  ///
  /// In en, this message translates to:
  /// **'No Emergency Scans Yet'**
  String get scanHistoryNoEmergencyScansYet;

  /// No description provided for @scanHistoryYourEmergencyQrCodeHas.
  ///
  /// In en, this message translates to:
  /// **'Your emergency QR code has not been scanned yet. When paramedics or first responders scan your code, their GPS location and emergency notification logs will appear here.'**
  String get scanHistoryYourEmergencyQrCodeHas;

  /// No description provided for @scanHistoryViewMyEmergencyQr.
  ///
  /// In en, this message translates to:
  /// **'View My Emergency QR'**
  String get scanHistoryViewMyEmergencyQr;

  /// No description provided for @scanHistoryThisWillFlagTheScan.
  ///
  /// In en, this message translates to:
  /// **'This will flag the scan event as accidental or non-emergency. Your emergency contacts and audit log will record that no medical trauma response was required.'**
  String get scanHistoryThisWillFlagTheScan;

  /// No description provided for @scanHistoryMarkFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'Mark False Alarm'**
  String get scanHistoryMarkFalseAlarm;

  /// No description provided for @scanHistoryScanEventSuccessfullyMarkedAs.
  ///
  /// In en, this message translates to:
  /// **'Scan event successfully marked as false alarm.'**
  String get scanHistoryScanEventSuccessfullyMarkedAs;

  /// No description provided for @scanHistoryMarkedAsFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'Marked as False Alarm'**
  String get scanHistoryMarkedAsFalseAlarm;

  /// No description provided for @scanHistoryFalseAlarmAvailableInSecondsremaining.
  ///
  /// In en, this message translates to:
  /// **'False Alarm (Available in {seconds}s)'**
  String scanHistoryFalseAlarmAvailableInSecondsremaining(int seconds);

  /// No description provided for @scanHistoryMarkAsFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'Mark as False Alarm'**
  String get scanHistoryMarkAsFalseAlarm;

  /// No description provided for @scanHistorySecurityCooldownFalseAlarmButton.
  ///
  /// In en, this message translates to:
  /// **'Security Cooldown: False alarm button unlocks 60s after scan to protect ongoing trauma triage.'**
  String get scanHistorySecurityCooldownFalseAlarmButton;

  /// No description provided for @scanHistoryTapToMarkThisScan.
  ///
  /// In en, this message translates to:
  /// **'Tap to mark this scan as accidental or non-emergency.'**
  String get scanHistoryTapToMarkThisScan;

  /// No description provided for @scanHistoryFalseAlarmReported.
  ///
  /// In en, this message translates to:
  /// **'False Alarm Reported'**
  String get scanHistoryFalseAlarmReported;

  /// No description provided for @scanHistoryEmergencyQrScanEvent.
  ///
  /// In en, this message translates to:
  /// **'Emergency QR Scan Event'**
  String get scanHistoryEmergencyQrScanEvent;

  /// No description provided for @scanHistoryScannedEventRelativetimeEventFormatteddate.
  ///
  /// In en, this message translates to:
  /// **'Scanned {when} ({date})'**
  String scanHistoryScannedEventRelativetimeEventFormatteddate(
      String when, String date);

  /// No description provided for @scanHistoryQrUidEventQruid.
  ///
  /// In en, this message translates to:
  /// **'QR UID: {uid}'**
  String scanHistoryQrUidEventQruid(String uid);

  /// No description provided for @scanHistoryResponderIdentification.
  ///
  /// In en, this message translates to:
  /// **'Responder Identification'**
  String get scanHistoryResponderIdentification;

  /// No description provided for @scanHistoryResponderName.
  ///
  /// In en, this message translates to:
  /// **'Responder Name'**
  String get scanHistoryResponderName;

  /// No description provided for @scanHistoryHospitalStation.
  ///
  /// In en, this message translates to:
  /// **'Hospital / Station'**
  String get scanHistoryHospitalStation;

  /// No description provided for @scanHistoryScannerDevice.
  ///
  /// In en, this message translates to:
  /// **'Scanner Device'**
  String get scanHistoryScannerDevice;

  /// No description provided for @scanHistoryCouldNotLaunchMapsApplication.
  ///
  /// In en, this message translates to:
  /// **'Could not launch maps application'**
  String get scanHistoryCouldNotLaunchMapsApplication;

  /// No description provided for @scanHistoryGpsCoordinatesCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'GPS coordinates copied to clipboard'**
  String get scanHistoryGpsCoordinatesCopiedToClipboard;

  /// No description provided for @scanHistoryIncidentLocation.
  ///
  /// In en, this message translates to:
  /// **'Incident Location'**
  String get scanHistoryIncidentLocation;

  /// No description provided for @scanHistoryAreaLocality.
  ///
  /// In en, this message translates to:
  /// **'Area / Locality'**
  String get scanHistoryAreaLocality;

  /// No description provided for @scanHistoryExactCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Exact Coordinates'**
  String get scanHistoryExactCoordinates;

  /// No description provided for @scanHistoryCopyCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Copy Coordinates'**
  String get scanHistoryCopyCoordinates;

  /// No description provided for @scanHistoryOpenInGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get scanHistoryOpenInGoogleMaps;

  /// No description provided for @scanHistoryEmergencyAlertBroadcasts.
  ///
  /// In en, this message translates to:
  /// **'Emergency Alert Broadcasts'**
  String get scanHistoryEmergencyAlertBroadcasts;

  /// No description provided for @scanHistoryLiveLocationMapTraumaAlert.
  ///
  /// In en, this message translates to:
  /// **'Live location map & trauma alert sent to contacts'**
  String get scanHistoryLiveLocationMapTraumaAlert;

  /// No description provided for @scanHistoryHighPriorityScanAlertDispatched.
  ///
  /// In en, this message translates to:
  /// **'High-priority scan alert dispatched to device'**
  String get scanHistoryHighPriorityScanAlertDispatched;

  /// No description provided for @scanHistoryRepeatedScanWithin5Minutes.
  ///
  /// In en, this message translates to:
  /// **'Repeated scan within 5 minutes: Notifications were suppressed to prevent duplicate alert spam.'**
  String get scanHistoryRepeatedScanWithin5Minutes;

  /// No description provided for @scanHistoryDelivered.
  ///
  /// In en, this message translates to:
  /// **'DELIVERED'**
  String get scanHistoryDelivered;

  /// No description provided for @scanHistoryNotTriggered.
  ///
  /// In en, this message translates to:
  /// **'NOT TRIGGERED'**
  String get scanHistoryNotTriggered;

  /// No description provided for @scanHistoryResponderScanAudit.
  ///
  /// In en, this message translates to:
  /// **'Responder Scan Audit'**
  String get scanHistoryResponderScanAudit;

  /// No description provided for @scanHistoryEveryTimeAParamedicOr.
  ///
  /// In en, this message translates to:
  /// **'Every time a paramedic or good samaritan scans your Golden Hour QR code, the incident location, device, and contact alert records are logged here.'**
  String get scanHistoryEveryTimeAParamedicOr;

  /// No description provided for @scanHistoryTotalScans.
  ///
  /// In en, this message translates to:
  /// **'Total Scans'**
  String get scanHistoryTotalScans;

  /// No description provided for @scanHistoryEmergencies.
  ///
  /// In en, this message translates to:
  /// **'Emergencies'**
  String get scanHistoryEmergencies;

  /// No description provided for @scanHistoryFalseAlarms.
  ///
  /// In en, this message translates to:
  /// **'False Alarms'**
  String get scanHistoryFalseAlarms;

  /// No description provided for @scanHistoryFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'FALSE ALARM'**
  String get scanHistoryFalseAlarm;

  /// No description provided for @scanHistoryDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get scanHistoryDetails;

  /// No description provided for @sosSosEmergencyActive.
  ///
  /// In en, this message translates to:
  /// **'SOS EMERGENCY ACTIVE'**
  String get sosSosEmergencyActive;

  /// No description provided for @sosSosCancelledFalseAlarm.
  ///
  /// In en, this message translates to:
  /// **'SOS Cancelled (False Alarm)'**
  String get sosSosCancelledFalseAlarm;

  /// No description provided for @sosEmergencyContactsNotified.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contacts Notified'**
  String get sosEmergencyContactsNotified;

  /// No description provided for @sosActiveDurationFormatdurationSosstateElapsedseconds.
  ///
  /// In en, this message translates to:
  /// **'Active duration: {duration}'**
  String sosActiveDurationFormatdurationSosstateElapsedseconds(String duration);

  /// No description provided for @sosGpsLocationDispatchedWithAlert.
  ///
  /// In en, this message translates to:
  /// **'GPS location dispatched with alert'**
  String get sosGpsLocationDispatchedWithAlert;

  /// No description provided for @sosLoudSosBeaconAlarmActive.
  ///
  /// In en, this message translates to:
  /// **'Loud SOS beacon alarm active'**
  String get sosLoudSosBeaconAlarmActive;

  /// No description provided for @sosAlarmMuted.
  ///
  /// In en, this message translates to:
  /// **'Alarm muted'**
  String get sosAlarmMuted;

  /// No description provided for @sosMuteAlarmSound.
  ///
  /// In en, this message translates to:
  /// **'Mute Alarm Sound'**
  String get sosMuteAlarmSound;

  /// No description provided for @sosSosCancelledFalseAlarmSent.
  ///
  /// In en, this message translates to:
  /// **'SOS cancelled — false alarm sent to contacts'**
  String get sosSosCancelledFalseAlarmSent;

  /// No description provided for @sosCancelSosSosstateGracesecondsremainingS.
  ///
  /// In en, this message translates to:
  /// **'Cancel SOS ({seconds}s left)'**
  String sosCancelSosSosstateGracesecondsremainingS(int seconds);

  /// No description provided for @sosGraceWindowClosedHelpEn.
  ///
  /// In en, this message translates to:
  /// **'Grace Window Closed — Help En Route'**
  String get sosGraceWindowClosedHelpEn;

  /// No description provided for @sosHoldSosButtonFor3.
  ///
  /// In en, this message translates to:
  /// **'Hold SOS button for 3 seconds to activate emergency alert'**
  String get sosHoldSosButtonFor3;

  /// No description provided for @sosFailedToTriggerSosAlert.
  ///
  /// In en, this message translates to:
  /// **'Failed to trigger SOS alert'**
  String get sosFailedToTriggerSosAlert;

  /// No description provided for @sosActivatingSosInCountdownsecS.
  ///
  /// In en, this message translates to:
  /// **'Activating SOS in {seconds}s...'**
  String sosActivatingSosInCountdownsecS(int seconds);

  /// No description provided for @sosEmergencySosPanicButtonHold.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS panic button. Hold for 3 seconds to activate.'**
  String get sosEmergencySosPanicButtonHold;

  /// No description provided for @sosHold3s.
  ///
  /// In en, this message translates to:
  /// **'HOLD 3s'**
  String get sosHold3s;

  /// No description provided for @wearableWearOsWatch.
  ///
  /// In en, this message translates to:
  /// **'Wear OS Watch'**
  String get wearableWearOsWatch;

  /// No description provided for @wearableWearableSosSentToResult.
  ///
  /// In en, this message translates to:
  /// **'Wearable SOS sent to {count} emergency contact(s).'**
  String wearableWearableSosSentToResult(int count);

  /// No description provided for @wearablePairWearableDevice.
  ///
  /// In en, this message translates to:
  /// **'Pair Wearable Device'**
  String get wearablePairWearableDevice;

  /// No description provided for @wearableWatchName.
  ///
  /// In en, this message translates to:
  /// **'Watch Name'**
  String get wearableWatchName;

  /// No description provided for @wearableEGPixelWatch3.
  ///
  /// In en, this message translates to:
  /// **'e.g. Pixel Watch 3'**
  String get wearableEGPixelWatch3;

  /// No description provided for @wearableDevicePushToken.
  ///
  /// In en, this message translates to:
  /// **'Device Push Token'**
  String get wearableDevicePushToken;

  /// No description provided for @wearablePlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get wearablePlatform;

  /// No description provided for @wearableWearOs.
  ///
  /// In en, this message translates to:
  /// **'Wear OS'**
  String get wearableWearOs;

  /// No description provided for @wearableAppleWatchWatchos.
  ///
  /// In en, this message translates to:
  /// **'Apple Watch (watchOS)'**
  String get wearableAppleWatchWatchos;

  /// No description provided for @wearableRegisterWatch.
  ///
  /// In en, this message translates to:
  /// **'Register Watch'**
  String get wearableRegisterWatch;

  /// No description provided for @wearableWearablePairedAndSyncedWith.
  ///
  /// In en, this message translates to:
  /// **'Wearable paired and synced with Golden Hour.'**
  String get wearableWearablePairedAndSyncedWith;

  /// No description provided for @wearableWearableWatchSync.
  ///
  /// In en, this message translates to:
  /// **'Wearable & Watch Sync'**
  String get wearableWearableWatchSync;

  /// No description provided for @wearablePairWatch.
  ///
  /// In en, this message translates to:
  /// **'Pair Watch'**
  String get wearablePairWatch;

  /// No description provided for @wearablePairedWearablesStateDevicesLength.
  ///
  /// In en, this message translates to:
  /// **'Paired Wearables ({count})'**
  String wearablePairedWearablesStateDevicesLength(int count);

  /// No description provided for @wearableNoWearOsWatchPaired.
  ///
  /// In en, this message translates to:
  /// **'No Wear OS watch paired yet. Tap \"Pair Watch\" to link a watch for instant wrist QR display and hardware-button SOS alerts.'**
  String get wearableNoWearOsWatchPaired;

  /// No description provided for @wearableWearOsDevice.
  ///
  /// In en, this message translates to:
  /// **'Wear OS Device'**
  String get wearableWearOsDevice;

  /// No description provided for @wearableUnpairDevice.
  ///
  /// In en, this message translates to:
  /// **'Unpair Device'**
  String get wearableUnpairDevice;

  /// No description provided for @wearableConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get wearableConnect;

  /// No description provided for @wearableBloodBloodgroup.
  ///
  /// In en, this message translates to:
  /// **'BLOOD: {group}'**
  String wearableBloodBloodgroup(String group);

  /// No description provided for @wearableSosAlert.
  ///
  /// In en, this message translates to:
  /// **'SOS ALERT'**
  String get wearableSosAlert;

  /// No description provided for @locationShareMessage.
  ///
  /// In en, this message translates to:
  /// **'🚨 EMERGENCY SOS LOCATION ALERT!\nMy current live GPS coordinates are:\nLat: {lat}, Lon: {lon}\nMap: {url}\nSent via Golden Hour Safety App.'**
  String locationShareMessage(String lat, String lon, String url);

  /// No description provided for @locationShareSubject.
  ///
  /// In en, this message translates to:
  /// **'🚨 Emergency Location Alert'**
  String get locationShareSubject;

  /// No description provided for @nearbyOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open Now'**
  String get nearbyOpenNow;

  /// No description provided for @guidesGuideNotFound.
  ///
  /// In en, this message translates to:
  /// **'Guide not found'**
  String get guidesGuideNotFound;

  /// No description provided for @scanHistoryUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update scan event.'**
  String get scanHistoryUpdateFailed;

  /// No description provided for @scanHistoryResponderAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Not disclosed / Anonymous'**
  String get scanHistoryResponderAnonymous;

  /// No description provided for @scanHistoryNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get scanHistoryNotRecorded;

  /// No description provided for @scanHistoryWebBrowser.
  ///
  /// In en, this message translates to:
  /// **'Standard Web Browser'**
  String get scanHistoryWebBrowser;

  /// No description provided for @scanHistoryPushChannel.
  ///
  /// In en, this message translates to:
  /// **'FCM Push Notification'**
  String get scanHistoryPushChannel;

  /// No description provided for @wearableConnected.
  ///
  /// In en, this message translates to:
  /// **'Watch Connected ({count} active)'**
  String wearableConnected(int count);

  /// No description provided for @wearableConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Watch…'**
  String get wearableConnecting;

  /// No description provided for @wearableDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Watch Disconnected'**
  String get wearableDisconnected;

  /// No description provided for @aiPromptBleeding.
  ///
  /// In en, this message translates to:
  /// **'Deep cut with heavy bleeding'**
  String get aiPromptBleeding;

  /// No description provided for @aiPromptBurn.
  ///
  /// In en, this message translates to:
  /// **'Hot oil burn on hand'**
  String get aiPromptBurn;

  /// No description provided for @aiPromptChoking.
  ///
  /// In en, this message translates to:
  /// **'Person choking and unable to speak'**
  String get aiPromptChoking;

  /// No description provided for @aiPromptFainted.
  ///
  /// In en, this message translates to:
  /// **'Someone fainted and is unresponsive'**
  String get aiPromptFainted;

  /// No description provided for @documentsMedicalDocuments.
  ///
  /// In en, this message translates to:
  /// **'Medical Documents'**
  String get documentsMedicalDocuments;

  /// No description provided for @documentsUploadDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload Document'**
  String get documentsUploadDocument;

  /// No description provided for @documentsEncryptedConfidentialUploadedRecordsAre.
  ///
  /// In en, this message translates to:
  /// **'Encrypted & Confidential: Uploaded records are strictly private and NEVER exposed on the public QR scan endpoint.'**
  String get documentsEncryptedConfidentialUploadedRecordsAre;

  /// No description provided for @documentsAllDocuments.
  ///
  /// In en, this message translates to:
  /// **'All Documents'**
  String get documentsAllDocuments;

  /// No description provided for @documentsSavedDocumentsFiltereddocsLength.
  ///
  /// In en, this message translates to:
  /// **'Saved Documents ({count})'**
  String documentsSavedDocumentsFiltereddocsLength(int count);

  /// No description provided for @documentsNoDocumentsFound.
  ///
  /// In en, this message translates to:
  /// **'No Documents Found'**
  String get documentsNoDocumentsFound;

  /// No description provided for @documentsKeepYourPrescriptionsBloodTests.
  ///
  /// In en, this message translates to:
  /// **'Keep your prescriptions, blood tests, and health insurance cards readily accessible in one secure vault.'**
  String get documentsKeepYourPrescriptionsBloodTests;

  /// No description provided for @documentsUploadYourFirstDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload Your First Document'**
  String get documentsUploadYourFirstDocument;

  /// No description provided for @documentsDeleteDocument.
  ///
  /// In en, this message translates to:
  /// **'Delete Document?'**
  String get documentsDeleteDocument;

  /// No description provided for @documentsAreYouSureYouWant.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? This cannot be undone.'**
  String documentsAreYouSureYouWant(String name);

  /// No description provided for @documentsShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get documentsShare;

  /// No description provided for @documentsDocumentUrlIsNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Document URL is not available'**
  String get documentsDocumentUrlIsNotAvailable;

  /// No description provided for @documentsFailedToLoadImagePreview.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image preview'**
  String get documentsFailedToLoadImagePreview;

  /// No description provided for @documentsPleaseSelectAFileTo.
  ///
  /// In en, this message translates to:
  /// **'Please select a file to upload'**
  String get documentsPleaseSelectAFileTo;

  /// No description provided for @documentsFileTooLargeMaximumLimit.
  ///
  /// In en, this message translates to:
  /// **'File too large — maximum limit is 10 MB'**
  String get documentsFileTooLargeMaximumLimit;

  /// No description provided for @documentsDocumentUploadedSecurely.
  ///
  /// In en, this message translates to:
  /// **'✅ Document uploaded securely!'**
  String get documentsDocumentUploadedSecurely;

  /// No description provided for @documentsFailedToUploadDocument.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload document'**
  String get documentsFailedToUploadDocument;

  /// No description provided for @documentsUploadMedicalDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload Medical Document'**
  String get documentsUploadMedicalDocument;

  /// No description provided for @documentsCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get documentsCamera;

  /// No description provided for @documentsGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get documentsGallery;

  /// No description provided for @documentsPdfFile.
  ///
  /// In en, this message translates to:
  /// **'PDF / File'**
  String get documentsPdfFile;

  /// No description provided for @documentsDocumentCategory.
  ///
  /// In en, this message translates to:
  /// **'Document Category'**
  String get documentsDocumentCategory;

  /// No description provided for @documentsDocumentName.
  ///
  /// In en, this message translates to:
  /// **'Document Name'**
  String get documentsDocumentName;

  /// No description provided for @documentsEGCardiologistPrescriptionOct.
  ///
  /// In en, this message translates to:
  /// **'e.g. Cardiologist Prescription - Oct 2026'**
  String get documentsEGCardiologistPrescriptionOct;

  /// No description provided for @documentsUploadingToSecureCloud.
  ///
  /// In en, this message translates to:
  /// **'Uploading to Secure Cloud...'**
  String get documentsUploadingToSecureCloud;

  /// No description provided for @familySharedSafetyProfile.
  ///
  /// In en, this message translates to:
  /// **'Shared Safety Profile'**
  String get familySharedSafetyProfile;

  /// No description provided for @familyProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Profile unavailable'**
  String get familyProfileUnavailable;

  /// No description provided for @familyProtectedNamePrivate.
  ///
  /// In en, this message translates to:
  /// **'Protected Name (Private)'**
  String get familyProtectedNamePrivate;

  /// No description provided for @familyReadOnlyAccessRoleProfile.
  ///
  /// In en, this message translates to:
  /// **'Read-Only Access • Role: {role}'**
  String familyReadOnlyAccessRoleProfile(String role);

  /// No description provided for @familyLiveSharedLocation.
  ///
  /// In en, this message translates to:
  /// **'Live Shared Location'**
  String get familyLiveSharedLocation;

  /// No description provided for @familyRecentQrScanAlerts.
  ///
  /// In en, this message translates to:
  /// **'Recent QR Scan Alerts'**
  String get familyRecentQrScanAlerts;

  /// No description provided for @familyScanHistoryIsOnlyVisible.
  ///
  /// In en, this message translates to:
  /// **'Scan history is only visible to Guardian-level family members.'**
  String get familyScanHistoryIsOnlyVisible;

  /// No description provided for @familyNoRecentQrScansRecorded.
  ///
  /// In en, this message translates to:
  /// **'No recent QR scans recorded.'**
  String get familyNoRecentQrScansRecorded;

  /// No description provided for @familyLocationNA.
  ///
  /// In en, this message translates to:
  /// **'Location N/A'**
  String get familyLocationNA;

  /// No description provided for @familyFamilyDashboard.
  ///
  /// In en, this message translates to:
  /// **'Family Dashboard'**
  String get familyFamilyDashboard;

  /// No description provided for @familyInviteFamily.
  ///
  /// In en, this message translates to:
  /// **'Invite Family'**
  String get familyInviteFamily;

  /// No description provided for @familyProfilesSharedWithMeState.
  ///
  /// In en, this message translates to:
  /// **'Profiles Shared With Me ({count})'**
  String familyProfilesSharedWithMeState(int count);

  /// No description provided for @familyNoSharedFamilyProfilesYet.
  ///
  /// In en, this message translates to:
  /// **'No shared family profiles yet. Ask a family member to invite you or accept their invite code.'**
  String get familyNoSharedFamilyProfilesYet;

  /// No description provided for @familyMyLinkedFamilyMembersState.
  ///
  /// In en, this message translates to:
  /// **'My Linked Family Members ({count})'**
  String familyMyLinkedFamilyMembersState(int count);

  /// No description provided for @familyShareReadOnlyAccessTo.
  ///
  /// In en, this message translates to:
  /// **'Share read-only access to your emergency medical profile with trusted family members.'**
  String get familyShareReadOnlyAccessTo;

  /// No description provided for @familyInviteAFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Invite a Family Member'**
  String get familyInviteAFamilyMember;

  /// No description provided for @familyRevokeAccess.
  ///
  /// In en, this message translates to:
  /// **'Revoke Access'**
  String get familyRevokeAccess;

  /// No description provided for @familyRoleLinkRoleTouppercaseStatus.
  ///
  /// In en, this message translates to:
  /// **'Role: {role} • Status: {status}'**
  String familyRoleLinkRoleTouppercaseStatus(String role, String status);

  /// No description provided for @familyDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get familyDecline;

  /// No description provided for @familyAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get familyAccept;

  /// No description provided for @familyViewSafetyDashboard.
  ///
  /// In en, this message translates to:
  /// **'View Safety Dashboard'**
  String get familyViewSafetyDashboard;

  /// No description provided for @familyInviteReadyForCreatedInvitedcontact.
  ///
  /// In en, this message translates to:
  /// **'Invite ready for {contact}'**
  String familyInviteReadyForCreatedInvitedcontact(String contact);

  /// No description provided for @familyInviteFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Invite Family Member'**
  String get familyInviteFamilyMember;

  /// No description provided for @familyPhoneOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Phone or Email *'**
  String get familyPhoneOrEmail;

  /// No description provided for @family919900001111OrFamilyExampleCom.
  ///
  /// In en, this message translates to:
  /// **'+919900001111 or family@example.com'**
  String get family919900001111OrFamilyExampleCom;

  /// No description provided for @familyEnterAValidPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number or email'**
  String get familyEnterAValidPhoneNumber;

  /// No description provided for @familyNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get familyNameOptional;

  /// No description provided for @familyEGMeeraSpouse.
  ///
  /// In en, this message translates to:
  /// **'e.g., Meera (Spouse)'**
  String get familyEGMeeraSpouse;

  /// No description provided for @familyPermissionLevel.
  ///
  /// In en, this message translates to:
  /// **'Permission Level'**
  String get familyPermissionLevel;

  /// No description provided for @familyViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get familyViewer;

  /// No description provided for @familyGuardianViewsProfileRecentScan.
  ///
  /// In en, this message translates to:
  /// **'Guardian: Views profile, recent scan history, live location, and receives QR scan & SOS alerts.'**
  String get familyGuardianViewsProfileRecentScan;

  /// No description provided for @familyViewerReadOnlyAccessTo.
  ///
  /// In en, this message translates to:
  /// **'Viewer: Read-only access to medical summary & live location if shared.'**
  String get familyViewerReadOnlyAccessTo;

  /// No description provided for @familyCreatingInvite.
  ///
  /// In en, this message translates to:
  /// **'Creating Invite...'**
  String get familyCreatingInvite;

  /// No description provided for @familyCreateFamilyInvite.
  ///
  /// In en, this message translates to:
  /// **'Create Family Invite'**
  String get familyCreateFamilyInvite;

  /// No description provided for @familyShareQrOrInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Share QR or Invite Link'**
  String get familyShareQrOrInviteLink;

  /// No description provided for @familyShareInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Share Invite Link'**
  String get familyShareInviteLink;

  /// No description provided for @forumNewCommunityDiscussion.
  ///
  /// In en, this message translates to:
  /// **'New Community Discussion'**
  String get forumNewCommunityDiscussion;

  /// No description provided for @forumThreadTitle.
  ///
  /// In en, this message translates to:
  /// **'Thread Title'**
  String get forumThreadTitle;

  /// No description provided for @forumEGCarryingIceQr.
  ///
  /// In en, this message translates to:
  /// **'e.g. Carrying ICE QR cards while cycling'**
  String get forumEGCarryingIceQr;

  /// No description provided for @forumCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get forumCategory;

  /// No description provided for @forumSafetyTips.
  ///
  /// In en, this message translates to:
  /// **'Safety Tips'**
  String get forumSafetyTips;

  /// No description provided for @forumFirstAid.
  ///
  /// In en, this message translates to:
  /// **'First Aid'**
  String get forumFirstAid;

  /// No description provided for @forumGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get forumGeneral;

  /// No description provided for @forumOpeningMessage.
  ///
  /// In en, this message translates to:
  /// **'Opening Message'**
  String get forumOpeningMessage;

  /// No description provided for @forumShareHelpfulTipsOrQuestions.
  ///
  /// In en, this message translates to:
  /// **'Share helpful tips or questions...'**
  String get forumShareHelpfulTipsOrQuestions;

  /// No description provided for @forumPostThread.
  ///
  /// In en, this message translates to:
  /// **'Post Thread'**
  String get forumPostThread;

  /// No description provided for @forumCommunityForum.
  ///
  /// In en, this message translates to:
  /// **'Community Forum'**
  String get forumCommunityForum;

  /// No description provided for @forumNewThread.
  ///
  /// In en, this message translates to:
  /// **'New Thread'**
  String get forumNewThread;

  /// No description provided for @forumSearchSafetyDiscussions.
  ///
  /// In en, this message translates to:
  /// **'Search safety discussions...'**
  String get forumSearchSafetyDiscussions;

  /// No description provided for @forumNoDiscussionsYetStartA.
  ///
  /// In en, this message translates to:
  /// **'No discussions yet. Start a community safety thread!'**
  String get forumNoDiscussionsYetStartA;

  /// No description provided for @forumThreadCategoryTouppercaseThreadPostcount.
  ///
  /// In en, this message translates to:
  /// **'{category} • {count} replies'**
  String forumThreadCategoryTouppercaseThreadPostcount(
      String category, int count);

  /// No description provided for @forumDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Discussion'**
  String get forumDiscussion;

  /// No description provided for @forumThreadNotFound.
  ///
  /// In en, this message translates to:
  /// **'Thread not found'**
  String get forumThreadNotFound;

  /// No description provided for @forumCommunityMember.
  ///
  /// In en, this message translates to:
  /// **'Community Member'**
  String get forumCommunityMember;

  /// No description provided for @forumEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get forumEdited;

  /// No description provided for @forumWriteASupportiveReply.
  ///
  /// In en, this message translates to:
  /// **'Write a supportive reply...'**
  String get forumWriteASupportiveReply;

  /// No description provided for @forumReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get forumReply;

  /// No description provided for @remindersScheduledReminderForCreatedMedicationname.
  ///
  /// In en, this message translates to:
  /// **'Scheduled reminder for {name}'**
  String remindersScheduledReminderForCreatedMedicationname(String name);

  /// No description provided for @remindersAddMedicationReminder.
  ///
  /// In en, this message translates to:
  /// **'Add Medication Reminder'**
  String get remindersAddMedicationReminder;

  /// No description provided for @remindersLinkExistingProfileMedication.
  ///
  /// In en, this message translates to:
  /// **'Link Existing Profile Medication'**
  String get remindersLinkExistingProfileMedication;

  /// No description provided for @remindersMedicationName.
  ///
  /// In en, this message translates to:
  /// **'Medication Name *'**
  String get remindersMedicationName;

  /// No description provided for @remindersEGMetformin.
  ///
  /// In en, this message translates to:
  /// **'e.g., Metformin'**
  String get remindersEGMetformin;

  /// No description provided for @remindersMedicationNameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Medication name is required'**
  String get remindersMedicationNameIsRequired;

  /// No description provided for @remindersDosageOptional.
  ///
  /// In en, this message translates to:
  /// **'Dosage (optional)'**
  String get remindersDosageOptional;

  /// No description provided for @remindersEG500mg.
  ///
  /// In en, this message translates to:
  /// **'e.g., 500mg'**
  String get remindersEG500mg;

  /// No description provided for @remindersReminderTimes.
  ///
  /// In en, this message translates to:
  /// **'Reminder Times'**
  String get remindersReminderTimes;

  /// No description provided for @remindersAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add Time'**
  String get remindersAddTime;

  /// No description provided for @remindersRepeatDays.
  ///
  /// In en, this message translates to:
  /// **'Repeat Days'**
  String get remindersRepeatDays;

  /// No description provided for @remindersSnoozeDuration.
  ///
  /// In en, this message translates to:
  /// **'Snooze Duration'**
  String get remindersSnoozeDuration;

  /// No description provided for @remindersMinsMin.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String remindersMinsMin(int minutes);

  /// No description provided for @remindersScheduling.
  ///
  /// In en, this message translates to:
  /// **'Scheduling...'**
  String get remindersScheduling;

  /// No description provided for @remindersSaveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save Reminder'**
  String get remindersSaveReminder;

  /// No description provided for @remindersMedicationReminders.
  ///
  /// In en, this message translates to:
  /// **'Medication Reminders'**
  String get remindersMedicationReminders;

  /// No description provided for @remindersAddReminder.
  ///
  /// In en, this message translates to:
  /// **'Add Reminder'**
  String get remindersAddReminder;

  /// No description provided for @remindersNoMedicationRemindersYet.
  ///
  /// In en, this message translates to:
  /// **'No Medication Reminders Yet'**
  String get remindersNoMedicationRemindersYet;

  /// No description provided for @remindersScheduleDailyPillAlertsLinked.
  ///
  /// In en, this message translates to:
  /// **'Schedule daily pill alerts linked to your emergency medication list with Taken & Snooze actions.'**
  String get remindersScheduleDailyPillAlertsLinked;

  /// No description provided for @remindersScheduleFirstReminder.
  ///
  /// In en, this message translates to:
  /// **'Schedule First Reminder'**
  String get remindersScheduleFirstReminder;

  /// No description provided for @remindersMarkedReminderMedicationnameAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Marked {name} as Taken'**
  String remindersMarkedReminderMedicationnameAsTaken(String name);

  /// No description provided for @remindersSnoozedReminderMedicationnameForReminder.
  ///
  /// In en, this message translates to:
  /// **'Snoozed {name} for {minutes} min'**
  String remindersSnoozedReminderMedicationnameForReminder(
      String name, int minutes);

  /// No description provided for @remindersDayssummarySnoozeReminderSnoozeminutesMin.
  ///
  /// In en, this message translates to:
  /// **'{days} • Snooze {minutes} min'**
  String remindersDayssummarySnoozeReminderSnoozeminutesMin(
      String days, int minutes);

  /// No description provided for @remindersSnoozeReminderSnoozeminutesM.
  ///
  /// In en, this message translates to:
  /// **'Snooze {minutes}m'**
  String remindersSnoozeReminderSnoozeminutesM(int minutes);

  /// No description provided for @remindersTaken2.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get remindersTaken2;

  /// No description provided for @remindersDeleteReminder.
  ///
  /// In en, this message translates to:
  /// **'Delete Reminder'**
  String get remindersDeleteReminder;

  /// No description provided for @timelineIncidentSafetyTimeline.
  ///
  /// In en, this message translates to:
  /// **'Incident & Safety Timeline'**
  String get timelineIncidentSafetyTimeline;

  /// No description provided for @timelineNoSafetyOrMedicalEvents.
  ///
  /// In en, this message translates to:
  /// **'No safety or medical events recorded yet.'**
  String get timelineNoSafetyOrMedicalEvents;

  /// No description provided for @timelineLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get timelineLoading;

  /// No description provided for @timelineLoadMoreEvents.
  ///
  /// In en, this message translates to:
  /// **'Load More Events'**
  String get timelineLoadMoreEvents;

  /// No description provided for @commonSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get commonSomethingWentWrong;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get commonTryAgain;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonLabelBadgecountNew.
  ///
  /// In en, this message translates to:
  /// **'{label}, {count} new'**
  String commonLabelBadgecountNew(String label, int count);

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncSyncing;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get syncRetry;

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSynced;

  /// No description provided for @syncPendingTooltip.
  ///
  /// In en, this message translates to:
  /// **'{label} • {count, plural, =1{1 pending change} other{{count} pending changes}} (tap to sync)'**
  String syncPendingTooltip(String label, num count);

  /// No description provided for @syncUpToDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'{label} • Up to date'**
  String syncUpToDateTooltip(String label);

  /// No description provided for @remindersDosesTaken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose taken} other{{count} doses taken}}'**
  String remindersDosesTaken(num count);

  /// No description provided for @familyConditionsLine.
  ///
  /// In en, this message translates to:
  /// **'Conditions: {list}'**
  String familyConditionsLine(String list);

  /// No description provided for @familyMedicationsLine.
  ///
  /// In en, this message translates to:
  /// **'Medications: {list}'**
  String familyMedicationsLine(String list);

  /// No description provided for @familyDoctorLine.
  ///
  /// In en, this message translates to:
  /// **'Primary Doctor: {name} {phone}'**
  String familyDoctorLine(String name, String phone);

  /// No description provided for @familyResponderLine.
  ///
  /// In en, this message translates to:
  /// **'Responder: {name}'**
  String familyResponderLine(String name);

  /// No description provided for @commonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
