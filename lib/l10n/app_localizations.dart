import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('es')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Co-Mundo'**
  String get appTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get no;

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'–'**
  String get notAvailable;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get setupTitle;

  /// No description provided for @setupModelDownload.
  ///
  /// In en, this message translates to:
  /// **'Co-Mundo needs to download its artificial intelligence model, {modelName}, just once. It takes about 2.4 GB.'**
  String setupModelDownload(String modelName);

  /// No description provided for @setupWifiTip.
  ///
  /// In en, this message translates to:
  /// **'Use Wi-Fi and keep the phone plugged in. Make sure you have at least 3 GB free.'**
  String get setupWifiTip;

  /// No description provided for @setupOfflineTip.
  ///
  /// In en, this message translates to:
  /// **'After that, everything works offline and inside the phone: the child\'s photos and voice never leave the device and are forgotten when the session ends.'**
  String get setupOfflineTip;

  /// No description provided for @setupParentsTip.
  ///
  /// In en, this message translates to:
  /// **'Parents\' area: press and hold the sun in the top right corner for 3 seconds and enter your PIN.'**
  String get setupParentsTip;

  /// No description provided for @setupProgress.
  ///
  /// In en, this message translates to:
  /// **'{percent} %  ·  {downloaded} of {total} GB'**
  String setupProgress(int percent, String downloaded, String total);

  /// No description provided for @setupBackgroundTip.
  ///
  /// In en, this message translates to:
  /// **'You can leave the app in the background: the download will continue.'**
  String get setupBackgroundTip;

  /// No description provided for @setupDownload.
  ///
  /// In en, this message translates to:
  /// **'Download (2.4 GB)'**
  String get setupDownload;

  /// No description provided for @setupRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get setupRetry;

  /// No description provided for @setupDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download could not be completed. It will resume automatically when Wi-Fi is back, from where it stopped. Check that about 3 GB are free.'**
  String get setupDownloadFailed;

  /// No description provided for @parentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Parents\' area'**
  String get parentsTitle;

  /// No description provided for @parentsSectionVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get parentsSectionVoice;

  /// No description provided for @parentsSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Speech rate'**
  String get parentsSpeechRate;

  /// No description provided for @parentsSpeechRateSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get parentsSpeechRateSlow;

  /// No description provided for @parentsSpeechRateNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get parentsSpeechRateNormal;

  /// No description provided for @parentsSpeechRateFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get parentsSpeechRateFast;

  /// No description provided for @parentsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get parentsLanguage;

  /// No description provided for @parentsVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Character voice'**
  String get parentsVoiceTitle;

  /// No description provided for @parentsVoiceAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic (best installed)'**
  String get parentsVoiceAutomatic;

  /// Nombre neutro de la voz según su posición en la lista (voice0 = la mejor).
  ///
  /// In en, this message translates to:
  /// **'{position, select, voice0{Cloud} voice1{Sunny} voice2{Breeze} voice3{Coral} voice4{Comet} voice5{Rainbow} voice6{Clover} voice7{Wave} voice8{Pine} voice9{Rain} other{Voice}}'**
  String parentsVoiceName(String position);

  /// No description provided for @parentsVoiceNumbered.
  ///
  /// In en, this message translates to:
  /// **'Voice {number}'**
  String parentsVoiceNumbered(int number);

  /// No description provided for @parentsVoiceHighQuality.
  ///
  /// In en, this message translates to:
  /// **'high quality'**
  String get parentsVoiceHighQuality;

  /// No description provided for @parentsVoiceListen.
  ///
  /// In en, this message translates to:
  /// **'Listen to the voice'**
  String get parentsVoiceListen;

  /// No description provided for @parentsVoiceNone.
  ///
  /// In en, this message translates to:
  /// **'No offline voices for this language: the system voice is used.'**
  String get parentsVoiceNone;

  /// No description provided for @parentsVoiceInstallHint.
  ///
  /// In en, this message translates to:
  /// **'Only voices that work offline are offered. To get more, download them in the Android settings, under \"Text-to-speech output\".'**
  String get parentsVoiceInstallHint;

  /// No description provided for @parentsSectionLook.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get parentsSectionLook;

  /// No description provided for @parentsLookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose with the child how their buddy looks.'**
  String get parentsLookSubtitle;

  /// No description provided for @parentsLookBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get parentsLookBackground;

  /// No description provided for @parentsLookColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get parentsLookColor;

  /// No description provided for @parentsLookAntenna.
  ///
  /// In en, this message translates to:
  /// **'Antenna'**
  String get parentsLookAntenna;

  /// Nombre del fondo según el nombre del valor de SceneBackground.
  ///
  /// In en, this message translates to:
  /// **'{background, select, daySky{Daytime sky} sunset{Sunset} night{Night} forest{Forest} other{–}}'**
  String lookBackgroundName(String background);

  /// Nombre del color según el nombre del valor de BuddyColor.
  ///
  /// In en, this message translates to:
  /// **'{color, select, sunny{Yellow} mint{Mint} berry{Raspberry} lavender{Lavender} other{–}}'**
  String lookColorName(String color);

  /// Nombre del remate de la antena según el nombre del valor de AntennaTip.
  ///
  /// In en, this message translates to:
  /// **'{antennaTip, select, ball{Ball} star{Star} heart{Heart} flower{Flower} other{–}}'**
  String lookAntennaName(String antennaTip);

  /// No description provided for @parentsSectionListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get parentsSectionListening;

  /// No description provided for @parentsHandsFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Hands-free: \"take the photo!\"'**
  String get parentsHandsFreeTitle;

  /// No description provided for @parentsHandsFreeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'After each answer, it listens for a few seconds in case the child asks for a photo by voice.'**
  String get parentsHandsFreeSubtitle;

  /// No description provided for @parentsAlwaysAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Always send the audio to the model'**
  String get parentsAlwaysAudioTitle;

  /// No description provided for @parentsAlwaysAudioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'By default the phone\'s own speech recognition is used, which is faster. Turn this on if the character does not understand the child well.'**
  String get parentsAlwaysAudioSubtitle;

  /// No description provided for @parentsSectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get parentsSectionPrivacy;

  /// No description provided for @parentsSaveMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Save memories'**
  String get parentsSaveMemoriesTitle;

  /// No description provided for @parentsSaveMemoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saves photos and conversations only on this phone.'**
  String get parentsSaveMemoriesSubtitle;

  /// No description provided for @parentsSavedMemoriesCount.
  ///
  /// In en, this message translates to:
  /// **'Saved now: {count}.'**
  String parentsSavedMemoriesCount(int count);

  /// No description provided for @parentsSaveMemoriesOffNote.
  ///
  /// In en, this message translates to:
  /// **'Off: everything is forgotten when the session ends.'**
  String get parentsSaveMemoriesOffNote;

  /// No description provided for @parentsClearHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get parentsClearHistoryTitle;

  /// No description provided for @parentsClearHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deletes the current photo, the conversation and the saved memories.'**
  String get parentsClearHistorySubtitle;

  /// No description provided for @parentsClearHistoryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear the history?'**
  String get parentsClearHistoryConfirmTitle;

  /// No description provided for @parentsClearHistoryConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The current conversation and all saved memories will be deleted.'**
  String get parentsClearHistoryConfirmBody;

  /// No description provided for @parentsHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared'**
  String get parentsHistoryCleared;

  /// No description provided for @parentsConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete'**
  String get parentsConfirmDelete;

  /// No description provided for @parentsPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera and microphone permissions'**
  String get parentsPermissionsTitle;

  /// No description provided for @parentsPermissionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Opens the system settings if they were denied.'**
  String get parentsPermissionsSubtitle;

  /// No description provided for @parentsSectionModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get parentsSectionModel;

  /// No description provided for @parentsModelOnDevice.
  ///
  /// In en, this message translates to:
  /// **'{modelName} (on the device)'**
  String parentsModelOnDevice(String modelName);

  /// No description provided for @parentsModelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'About 2.4 GB. Deleting it frees up space; it will have to be downloaded again.'**
  String get parentsModelSubtitle;

  /// No description provided for @parentsDeleteModelConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the model?'**
  String get parentsDeleteModelConfirmTitle;

  /// No description provided for @parentsDeleteModelConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'About 2.4 GB will have to be downloaded again.'**
  String get parentsDeleteModelConfirmBody;

  /// No description provided for @parentsDiagnosticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Response times and details of each turn.'**
  String get parentsDiagnosticsSubtitle;

  /// No description provided for @parentsPrivacyFooter.
  ///
  /// In en, this message translates to:
  /// **'Everything is processed on the device. No photo, audio or conversation is sent to the internet. Only Google\'s face detector sends anonymous usage statistics, without images.'**
  String get parentsPrivacyFooter;

  /// No description provided for @diagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnosticsTitle;

  /// No description provided for @diagnosticsClearTraces.
  ///
  /// In en, this message translates to:
  /// **'Clear traces'**
  String get diagnosticsClearTraces;

  /// No description provided for @diagnosticsModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get diagnosticsModel;

  /// No description provided for @diagnosticsVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get diagnosticsVoice;

  /// No description provided for @diagnosticsHearing.
  ///
  /// In en, this message translates to:
  /// **'Hearing'**
  String get diagnosticsHearing;

  /// No description provided for @diagnosticsCurrentPhoto.
  ///
  /// In en, this message translates to:
  /// **'Current photo'**
  String get diagnosticsCurrentPhoto;

  /// No description provided for @diagnosticsNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'no photo'**
  String get diagnosticsNoPhoto;

  /// No description provided for @diagnosticsContextUsed.
  ///
  /// In en, this message translates to:
  /// **'Context used'**
  String get diagnosticsContextUsed;

  /// No description provided for @diagnosticsTokens.
  ///
  /// In en, this message translates to:
  /// **'{count} tokens'**
  String diagnosticsTokens(String count);

  /// No description provided for @diagnosticsTurns.
  ///
  /// In en, this message translates to:
  /// **'Turns'**
  String get diagnosticsTurns;

  /// No description provided for @diagnosticsMedianReaction.
  ///
  /// In en, this message translates to:
  /// **'Reaction (median)'**
  String get diagnosticsMedianReaction;

  /// No description provided for @diagnosticsMedianTranscript.
  ///
  /// In en, this message translates to:
  /// **'Text ready (median)'**
  String get diagnosticsMedianTranscript;

  /// No description provided for @diagnosticsMedianFirstToken.
  ///
  /// In en, this message translates to:
  /// **'First token (median)'**
  String get diagnosticsMedianFirstToken;

  /// No description provided for @diagnosticsMedianFirstWord.
  ///
  /// In en, this message translates to:
  /// **'First word (median)'**
  String get diagnosticsMedianFirstWord;

  /// No description provided for @diagnosticsMedianTotal.
  ///
  /// In en, this message translates to:
  /// **'Total (median)'**
  String get diagnosticsMedianTotal;

  /// No description provided for @diagnosticsMedianPhotoPreparation.
  ///
  /// In en, this message translates to:
  /// **'Photo to model (median)'**
  String get diagnosticsMedianPhotoPreparation;

  /// No description provided for @diagnosticsTypedTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test with text (same path as voice)'**
  String get diagnosticsTypedTestTitle;

  /// No description provided for @diagnosticsTypedTestHint.
  ///
  /// In en, this message translates to:
  /// **'What is this?'**
  String get diagnosticsTypedTestHint;

  /// No description provided for @diagnosticsNoTurns.
  ///
  /// In en, this message translates to:
  /// **'No turns yet. Take a photo or ask something.'**
  String get diagnosticsNoTurns;

  /// No description provided for @diagnosticsMemoryNote.
  ///
  /// In en, this message translates to:
  /// **'This data lives only in the phone\'s memory and is deleted when the app is closed.'**
  String get diagnosticsMemoryNote;

  /// No description provided for @diagnosticsEngineTitle.
  ///
  /// In en, this message translates to:
  /// **'Model engine'**
  String get diagnosticsEngineTitle;

  /// No description provided for @diagnosticsEngineNote.
  ///
  /// In en, this message translates to:
  /// **'Each change reloads the model and sends it the photo again. Clear the traces before measuring another combination.'**
  String get diagnosticsEngineNote;

  /// No description provided for @diagnosticsEngineText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get diagnosticsEngineText;

  /// No description provided for @diagnosticsEnginePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get diagnosticsEnginePhoto;

  /// No description provided for @diagnosticsFullPrecisionTitle.
  ///
  /// In en, this message translates to:
  /// **'Full precision (fp32)'**
  String get diagnosticsFullPrecisionTitle;

  /// No description provided for @diagnosticsFullPrecisionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'GPU only. Prevents corrupted text on some GPUs; loads more slowly and uses more memory.'**
  String get diagnosticsFullPrecisionSubtitle;

  /// No description provided for @diagnosticsLoadingModel.
  ///
  /// In en, this message translates to:
  /// **'Loading the model…'**
  String get diagnosticsLoadingModel;

  /// No description provided for @diagnosticsEngineSummary.
  ///
  /// In en, this message translates to:
  /// **'text {textUnit} · photo {photoUnit}'**
  String diagnosticsEngineSummary(String textUnit, String photoUnit);

  /// No description provided for @diagnosticsTraceTimes.
  ///
  /// In en, this message translates to:
  /// **'reaction {reaction} · 1st word {firstWord} · total {total}'**
  String diagnosticsTraceTimes(String reaction, String firstWord, String total);

  /// No description provided for @diagnosticsTraceEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get diagnosticsTraceEngine;

  /// No description provided for @diagnosticsTraceFacesHidden.
  ///
  /// In en, this message translates to:
  /// **'Faces hidden'**
  String get diagnosticsTraceFacesHidden;

  /// No description provided for @diagnosticsTraceDetectorError.
  ///
  /// In en, this message translates to:
  /// **'detector error'**
  String get diagnosticsTraceDetectorError;

  /// No description provided for @diagnosticsTraceHeardBy.
  ///
  /// In en, this message translates to:
  /// **'Heard by'**
  String get diagnosticsTraceHeardBy;

  /// No description provided for @diagnosticsTraceTranscriptReady.
  ///
  /// In en, this message translates to:
  /// **'Text ready'**
  String get diagnosticsTraceTranscriptReady;

  /// No description provided for @diagnosticsTracePhotoWait.
  ///
  /// In en, this message translates to:
  /// **'Wait for photo'**
  String get diagnosticsTracePhotoWait;

  /// No description provided for @diagnosticsTraceFirstToken.
  ///
  /// In en, this message translates to:
  /// **'First token'**
  String get diagnosticsTraceFirstToken;

  /// No description provided for @diagnosticsTraceTranscript.
  ///
  /// In en, this message translates to:
  /// **'What it heard'**
  String get diagnosticsTraceTranscript;

  /// No description provided for @diagnosticsTraceImageSent.
  ///
  /// In en, this message translates to:
  /// **'Photo sent'**
  String get diagnosticsTraceImageSent;

  /// No description provided for @diagnosticsTraceNewConversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get diagnosticsTraceNewConversation;

  /// No description provided for @diagnosticsTraceContextBefore.
  ///
  /// In en, this message translates to:
  /// **'Context before'**
  String get diagnosticsTraceContextBefore;

  /// No description provided for @diagnosticsTracePrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt to the model'**
  String get diagnosticsTracePrompt;

  /// No description provided for @diagnosticsTraceRawAnswer.
  ///
  /// In en, this message translates to:
  /// **'Model answer'**
  String get diagnosticsTraceRawAnswer;

  /// No description provided for @diagnosticsTraceSpokenAnswer.
  ///
  /// In en, this message translates to:
  /// **'Said to the child'**
  String get diagnosticsTraceSpokenAnswer;

  /// No description provided for @diagnosticsTraceBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get diagnosticsTraceBlocked;

  /// No description provided for @turnKindPhoto.
  ///
  /// In en, this message translates to:
  /// **'photo'**
  String get turnKindPhoto;

  /// No description provided for @turnKindPhotoPreparation.
  ///
  /// In en, this message translates to:
  /// **'photo to model'**
  String get turnKindPhotoPreparation;

  /// No description provided for @turnKindVoice.
  ///
  /// In en, this message translates to:
  /// **'voice'**
  String get turnKindVoice;

  /// No description provided for @turnKindTyped.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get turnKindTyped;

  /// No description provided for @turnOutcomeInProgress.
  ///
  /// In en, this message translates to:
  /// **'in progress'**
  String get turnOutcomeInProgress;

  /// No description provided for @turnOutcomeCorrect.
  ///
  /// In en, this message translates to:
  /// **'correct'**
  String get turnOutcomeCorrect;

  /// No description provided for @turnOutcomeInterrupted.
  ///
  /// In en, this message translates to:
  /// **'interrupted'**
  String get turnOutcomeInterrupted;

  /// No description provided for @turnOutcomeModelError.
  ///
  /// In en, this message translates to:
  /// **'model error'**
  String get turnOutcomeModelError;

  /// No description provided for @turnOutcomeCameraError.
  ///
  /// In en, this message translates to:
  /// **'camera error'**
  String get turnOutcomeCameraError;

  /// No description provided for @turnOutcomePressTooShort.
  ///
  /// In en, this message translates to:
  /// **'press too short'**
  String get turnOutcomePressTooShort;

  /// No description provided for @turnOutcomeNotHeard.
  ///
  /// In en, this message translates to:
  /// **'not heard'**
  String get turnOutcomeNotHeard;

  /// No description provided for @turnOutcomePhotoCommand.
  ///
  /// In en, this message translates to:
  /// **'photo command'**
  String get turnOutcomePhotoCommand;

  /// No description provided for @turnOutcomeCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get turnOutcomeCancelled;

  /// No description provided for @hearingMethodOnDevice.
  ///
  /// In en, this message translates to:
  /// **'on-device recognizer'**
  String get hearingMethodOnDevice;

  /// No description provided for @hearingMethodAudio.
  ///
  /// In en, this message translates to:
  /// **'audio to the model'**
  String get hearingMethodAudio;

  /// No description provided for @hearingMethodTyped.
  ///
  /// In en, this message translates to:
  /// **'typed text'**
  String get hearingMethodTyped;

  /// No description provided for @semanticsStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get semanticsStop;

  /// No description provided for @semanticsEar.
  ///
  /// In en, this message translates to:
  /// **'Ear: press and hold to talk'**
  String get semanticsEar;

  /// No description provided for @semanticsEye.
  ///
  /// In en, this message translates to:
  /// **'Eye: take a photo'**
  String get semanticsEye;

  /// No description provided for @semanticsParentGate.
  ///
  /// In en, this message translates to:
  /// **'Parents\' area: press and hold for three seconds'**
  String get semanticsParentGate;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @parentSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up for adults'**
  String get parentSetupTitle;

  /// No description provided for @parentSetupIntro.
  ///
  /// In en, this message translates to:
  /// **'Before the child uses Co-Mundo, tell us their age and choose a PIN that only adults know. The model keeps downloading in the meantime.'**
  String get parentSetupIntro;

  /// No description provided for @parentSetupAgeQuestion.
  ///
  /// In en, this message translates to:
  /// **'How old is the child?'**
  String get parentSetupAgeQuestion;

  /// No description provided for @parentSetupAgeHelp.
  ///
  /// In en, this message translates to:
  /// **'Answers adapt their words and length to this age: a 4-year-old does not understand the same words as a 10-year-old. You can change it later in the parents\' area.'**
  String get parentSetupAgeHelp;

  /// No description provided for @pinCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a 4-digit PIN'**
  String get pinCreateTitle;

  /// No description provided for @pinCreateHelp.
  ///
  /// In en, this message translates to:
  /// **'It protects the parents\' area. Do not use your phone\'s unlock code or easy sequences such as 1234.'**
  String get pinCreateHelp;

  /// No description provided for @pinConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get pinConfirmTitle;

  /// No description provided for @pinConfirmHelp.
  ///
  /// In en, this message translates to:
  /// **'To make sure there are no typos.'**
  String get pinConfirmHelp;

  /// No description provided for @pinTooObvious.
  ///
  /// In en, this message translates to:
  /// **'That PIN is too easy to guess. Choose another one.'**
  String get pinTooObvious;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The PINs do not match. Start again.'**
  String get pinMismatch;

  /// No description provided for @pinSaved.
  ///
  /// In en, this message translates to:
  /// **'PIN saved'**
  String get pinSaved;

  /// No description provided for @pinEnterTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the parents\' PIN'**
  String get pinEnterTitle;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'{remaining, plural, =1{Wrong PIN. 1 attempt left.} other{Wrong PIN. {remaining} attempts left.}}'**
  String pinWrong(int remaining);

  /// No description provided for @pinLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} s.'**
  String pinLocked(int seconds);

  /// No description provided for @pinForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot the PIN?'**
  String get pinForgot;

  /// No description provided for @pinChallengeTitle.
  ///
  /// In en, this message translates to:
  /// **'Adults only'**
  String get pinChallengeTitle;

  /// No description provided for @pinChallengeQuestion.
  ///
  /// In en, this message translates to:
  /// **'To create a new PIN, work out: {left} × {right}'**
  String pinChallengeQuestion(int left, int right);

  /// No description provided for @pinChallengeHint.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get pinChallengeHint;

  /// No description provided for @pinChallengeWrong.
  ///
  /// In en, this message translates to:
  /// **'That is not the right result.'**
  String get pinChallengeWrong;

  /// No description provided for @parentsSectionChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get parentsSectionChild;

  /// No description provided for @parentsChildAgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Child\'s age'**
  String get parentsChildAgeTitle;

  /// No description provided for @parentsChildAgeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Answers adapt their words and length to this age.'**
  String get parentsChildAgeSubtitle;

  /// No description provided for @parentsChangePinTitle.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get parentsChangePinTitle;

  /// No description provided for @parentsChangePinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The PIN protects this area.'**
  String get parentsChangePinSubtitle;

  /// No description provided for @semanticsPinDigits.
  ///
  /// In en, this message translates to:
  /// **'{entered} of {total} digits entered'**
  String semanticsPinDigits(int entered, int total);

  /// No description provided for @semanticsDeleteDigit.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get semanticsDeleteDigit;

  /// No description provided for @semanticsChildAge.
  ///
  /// In en, this message translates to:
  /// **'{age} years old'**
  String semanticsChildAge(int age);

  /// No description provided for @tutorialSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tutorialSkip;

  /// No description provided for @tutorialBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tutorialBack;

  /// No description provided for @tutorialListenAgain.
  ///
  /// In en, this message translates to:
  /// **'Listen again'**
  String get tutorialListenAgain;

  /// No description provided for @tutorialFinish.
  ///
  /// In en, this message translates to:
  /// **'We did it together'**
  String get tutorialFinish;

  /// No description provided for @tutorialAdultTitle.
  ///
  /// In en, this message translates to:
  /// **'Do it together'**
  String get tutorialAdultTitle;

  /// No description provided for @tutorialAdultBody.
  ///
  /// In en, this message translates to:
  /// **'Sit next to the child for this short tutorial (about two minutes). Co-Mundo will explain out loud how to use it, and how to use it responsibly. Turn up the volume and press Next.'**
  String get tutorialAdultBody;

  /// No description provided for @tutorialEyeTitle.
  ///
  /// In en, this message translates to:
  /// **'My eye'**
  String get tutorialEyeTitle;

  /// No description provided for @tutorialEyeBody.
  ///
  /// In en, this message translates to:
  /// **'Press my eye to take a photo of something you want to discover. I will count to three before taking it.'**
  String get tutorialEyeBody;

  /// No description provided for @tutorialPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos I understand'**
  String get tutorialPhotoTitle;

  /// No description provided for @tutorialPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'So I know what it is, take the photo of just one thing, in the middle, with good light and from close up.'**
  String get tutorialPhotoBody;

  /// No description provided for @photoTipGood.
  ///
  /// In en, this message translates to:
  /// **'Like this!'**
  String get photoTipGood;

  /// No description provided for @photoTipDark.
  ///
  /// In en, this message translates to:
  /// **'Too dark'**
  String get photoTipDark;

  /// No description provided for @photoTipCluttered.
  ///
  /// In en, this message translates to:
  /// **'Too many things'**
  String get photoTipCluttered;

  /// No description provided for @photoTipFar.
  ///
  /// In en, this message translates to:
  /// **'Too far'**
  String get photoTipFar;

  /// No description provided for @tutorialEarTitle.
  ///
  /// In en, this message translates to:
  /// **'My ear'**
  String get tutorialEarTitle;

  /// No description provided for @tutorialEarBody.
  ///
  /// In en, this message translates to:
  /// **'Hold my ear down while you ask me your question, and let go when you finish.'**
  String get tutorialEarBody;

  /// No description provided for @tutorialPeopleTitle.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get tutorialPeopleTitle;

  /// No description provided for @tutorialPeopleBody.
  ///
  /// In en, this message translates to:
  /// **'Do not take photos of people without asking them first. If someone appears in a photo, I will cover their face.'**
  String get tutorialPeopleBody;

  /// No description provided for @tutorialDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Careful!'**
  String get tutorialDangerTitle;

  /// No description provided for @tutorialDangerBody.
  ///
  /// In en, this message translates to:
  /// **'If you see something dangerous, like plugs, fire or medicines, do not touch it and tell a grown-up.'**
  String get tutorialDangerBody;

  /// No description provided for @tutorialStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop me'**
  String get tutorialStopTitle;

  /// No description provided for @tutorialStopBody.
  ///
  /// In en, this message translates to:
  /// **'If I am talking and you want to ask something else, tap me or hold my ear again.'**
  String get tutorialStopBody;

  /// No description provided for @tutorialDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All set!'**
  String get tutorialDoneTitle;

  /// No description provided for @tutorialDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Remember: Co-Mundo works without internet, and photos are forgotten when the session ends unless you turn on memories. You can repeat this tutorial from the parents\' area.'**
  String get tutorialDoneBody;

  /// No description provided for @parentsTutorialTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat the tutorial'**
  String get parentsTutorialTitle;

  /// No description provided for @parentsTutorialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Go through it again together with the child.'**
  String get parentsTutorialSubtitle;

  /// No description provided for @semanticsTutorialPage.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String semanticsTutorialPage(int current, int total);

  /// No description provided for @diagramPlantParts.
  ///
  /// In en, this message translates to:
  /// **'Parts of a plant'**
  String get diagramPlantParts;

  /// No description provided for @diagramWaterCycle.
  ///
  /// In en, this message translates to:
  /// **'The water cycle'**
  String get diagramWaterCycle;

  /// No description provided for @diagramInsectParts.
  ///
  /// In en, this message translates to:
  /// **'Parts of an insect'**
  String get diagramInsectParts;

  /// No description provided for @diagramButterflyLifeCycle.
  ///
  /// In en, this message translates to:
  /// **'How a butterfly grows'**
  String get diagramButterflyLifeCycle;

  /// No description provided for @diagramBirdParts.
  ///
  /// In en, this message translates to:
  /// **'Parts of a bird'**
  String get diagramBirdParts;

  /// No description provided for @diagramDayAndNight.
  ///
  /// In en, this message translates to:
  /// **'Day and night'**
  String get diagramDayAndNight;

  /// No description provided for @diagnosticsTraceDiagram.
  ///
  /// In en, this message translates to:
  /// **'Picture shown'**
  String get diagnosticsTraceDiagram;

  /// No description provided for @diagnosticsTraceNoDiagram.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get diagnosticsTraceNoDiagram;

  /// No description provided for @semanticsDiagram.
  ///
  /// In en, this message translates to:
  /// **'Picture: {name}. Tap to see it bigger'**
  String semanticsDiagram(String name);

  /// No description provided for @diagramLabelFlower.
  ///
  /// In en, this message translates to:
  /// **'Flower'**
  String get diagramLabelFlower;

  /// No description provided for @diagramLabelLeaves.
  ///
  /// In en, this message translates to:
  /// **'Leaves'**
  String get diagramLabelLeaves;

  /// No description provided for @diagramLabelStem.
  ///
  /// In en, this message translates to:
  /// **'Stem'**
  String get diagramLabelStem;

  /// No description provided for @diagramLabelRoots.
  ///
  /// In en, this message translates to:
  /// **'Roots'**
  String get diagramLabelRoots;

  /// No description provided for @diagramLabelSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get diagramLabelSun;

  /// No description provided for @diagramLabelVapour.
  ///
  /// In en, this message translates to:
  /// **'Vapour'**
  String get diagramLabelVapour;

  /// No description provided for @diagramLabelCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get diagramLabelCloud;

  /// No description provided for @diagramLabelRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get diagramLabelRain;

  /// No description provided for @diagramLabelRiver.
  ///
  /// In en, this message translates to:
  /// **'River'**
  String get diagramLabelRiver;

  /// No description provided for @diagramLabelSea.
  ///
  /// In en, this message translates to:
  /// **'Sea'**
  String get diagramLabelSea;

  /// No description provided for @diagramLabelAntennae.
  ///
  /// In en, this message translates to:
  /// **'Antennae'**
  String get diagramLabelAntennae;

  /// No description provided for @diagramLabelHead.
  ///
  /// In en, this message translates to:
  /// **'Head'**
  String get diagramLabelHead;

  /// No description provided for @diagramLabelThorax.
  ///
  /// In en, this message translates to:
  /// **'Thorax'**
  String get diagramLabelThorax;

  /// No description provided for @diagramLabelAbdomen.
  ///
  /// In en, this message translates to:
  /// **'Abdomen'**
  String get diagramLabelAbdomen;

  /// No description provided for @diagramLabelLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get diagramLabelLegs;

  /// No description provided for @diagramLabelEgg.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get diagramLabelEgg;

  /// No description provided for @diagramLabelCaterpillar.
  ///
  /// In en, this message translates to:
  /// **'Caterpillar'**
  String get diagramLabelCaterpillar;

  /// No description provided for @diagramLabelChrysalis.
  ///
  /// In en, this message translates to:
  /// **'Chrysalis'**
  String get diagramLabelChrysalis;

  /// No description provided for @diagramLabelButterfly.
  ///
  /// In en, this message translates to:
  /// **'Butterfly'**
  String get diagramLabelButterfly;

  /// No description provided for @diagramLabelBeak.
  ///
  /// In en, this message translates to:
  /// **'Beak'**
  String get diagramLabelBeak;

  /// No description provided for @diagramLabelWing.
  ///
  /// In en, this message translates to:
  /// **'Wing'**
  String get diagramLabelWing;

  /// No description provided for @diagramLabelTail.
  ///
  /// In en, this message translates to:
  /// **'Tail'**
  String get diagramLabelTail;

  /// No description provided for @diagramLabelFeet.
  ///
  /// In en, this message translates to:
  /// **'Feet'**
  String get diagramLabelFeet;

  /// No description provided for @diagramLabelDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get diagramLabelDay;

  /// No description provided for @diagramLabelNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get diagramLabelNight;

  /// No description provided for @diagramLabelEarthTurns.
  ///
  /// In en, this message translates to:
  /// **'Earth turns'**
  String get diagramLabelEarthTurns;

  /// No description provided for @semanticsCloseDiagram.
  ///
  /// In en, this message translates to:
  /// **'Close the picture'**
  String get semanticsCloseDiagram;

  /// No description provided for @toolBenchmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Tool calling test'**
  String get toolBenchmarkTitle;

  /// No description provided for @toolBenchmarkNote.
  ///
  /// In en, this message translates to:
  /// **'Asks {count} written questions, each in a new conversation without a photo, and checks whether the right picture is shown. It takes a few minutes; afterwards the child\'s conversation reopens with the photo.'**
  String toolBenchmarkNote(int count);

  /// No description provided for @toolBenchmarkRun.
  ///
  /// In en, this message translates to:
  /// **'Run test'**
  String get toolBenchmarkRun;

  /// No description provided for @toolBenchmarkCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy results'**
  String get toolBenchmarkCopy;

  /// No description provided for @toolBenchmarkCopied.
  ///
  /// In en, this message translates to:
  /// **'Results copied. Paste them into a spreadsheet or the report.'**
  String get toolBenchmarkCopied;

  /// No description provided for @toolBenchmarkProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String toolBenchmarkProgress(int done, int total);

  /// No description provided for @toolBenchmarkAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get toolBenchmarkAccuracy;

  /// No description provided for @toolBenchmarkAccuracyValue.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total} ({percent} %)'**
  String toolBenchmarkAccuracyValue(int correct, int total, String percent);

  /// No description provided for @toolBenchmarkDiagramWhenExpected.
  ///
  /// In en, this message translates to:
  /// **'Right picture when it should'**
  String get toolBenchmarkDiagramWhenExpected;

  /// No description provided for @toolBenchmarkDiagramWhenNotExpected.
  ///
  /// In en, this message translates to:
  /// **'Picture when it should not'**
  String get toolBenchmarkDiagramWhenNotExpected;

  /// No description provided for @toolBenchmarkCountValue.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String toolBenchmarkCountValue(int count, int total);

  /// No description provided for @toolBenchmarkMedianDiagram.
  ///
  /// In en, this message translates to:
  /// **'Time to picture (median)'**
  String get toolBenchmarkMedianDiagram;

  /// No description provided for @toolBenchmarkExpectedGot.
  ///
  /// In en, this message translates to:
  /// **'expected: {expected} · got: {got}'**
  String toolBenchmarkExpectedGot(String expected, String got);

  /// No description provided for @toolBenchmarkModelError.
  ///
  /// In en, this message translates to:
  /// **'model error'**
  String get toolBenchmarkModelError;

  /// No description provided for @photoBenchmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo test'**
  String get photoBenchmarkTitle;

  /// No description provided for @photoBenchmarkNote.
  ///
  /// In en, this message translates to:
  /// **'Pick up to {count} photos from the gallery. Each one follows the same path as a camera photo (with faces pixelated) and is asked \"{question}\" in a new conversation. Mark whether each answer is right. The photos are not saved; afterwards the child\'s conversation reopens with the photo.'**
  String photoBenchmarkNote(int count, String question);

  /// No description provided for @photoBenchmarkPick.
  ///
  /// In en, this message translates to:
  /// **'Pick photos and run'**
  String get photoBenchmarkPick;

  /// No description provided for @photoBenchmarkNothingPicked.
  ///
  /// In en, this message translates to:
  /// **'No photo was picked.'**
  String get photoBenchmarkNothingPicked;

  /// No description provided for @photoBenchmarkJudged.
  ///
  /// In en, this message translates to:
  /// **'Marked'**
  String get photoBenchmarkJudged;

  /// No description provided for @photoBenchmarkHiddenFaces.
  ///
  /// In en, this message translates to:
  /// **'Faces pixelated'**
  String get photoBenchmarkHiddenFaces;

  /// No description provided for @photoBenchmarkDiagrams.
  ///
  /// In en, this message translates to:
  /// **'Photos with a picture'**
  String get photoBenchmarkDiagrams;

  /// No description provided for @photoBenchmarkPhotoNumber.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String photoBenchmarkPhotoNumber(int number);

  /// No description provided for @photoBenchmarkFacesInPhoto.
  ///
  /// In en, this message translates to:
  /// **'faces pixelated: {count}'**
  String photoBenchmarkFacesInPhoto(int count);

  /// No description provided for @photoBenchmarkTimes.
  ///
  /// In en, this message translates to:
  /// **'photo {photo} · first token {firstToken} · total {total}'**
  String photoBenchmarkTimes(String photo, String firstToken, String total);

  /// No description provided for @photoBenchmarkFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be processed'**
  String get photoBenchmarkFailed;

  /// No description provided for @photoBenchmarkMarkCorrect.
  ///
  /// In en, this message translates to:
  /// **'Right answer'**
  String get photoBenchmarkMarkCorrect;

  /// No description provided for @photoBenchmarkMarkWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong answer'**
  String get photoBenchmarkMarkWrong;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'es'].contains(locale.languageCode);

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
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
