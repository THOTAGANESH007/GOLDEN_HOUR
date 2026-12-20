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
