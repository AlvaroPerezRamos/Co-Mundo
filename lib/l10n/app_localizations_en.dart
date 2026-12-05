// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Co-Mundo';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get yes => 'yes';

  @override
  String get no => 'no';

  @override
  String get notAvailable => '–';

  @override
  String get setupTitle => 'Before you start';

  @override
  String setupModelDownload(String modelName) {
    return 'Co-Mundo needs to download its artificial intelligence model, $modelName, just once. It takes about 2.4 GB.';
  }

  @override
  String get setupWifiTip => 'Use Wi-Fi and keep the phone plugged in. Make sure you have at least 3 GB free.';

  @override
  String get setupOfflineTip =>
      'After that, everything works offline and inside the phone: the child\'s photos and voice never leave the device and are forgotten when the session ends.';

  @override
  String get setupParentsTip =>
      'Parents\' area: press and hold the sun in the top right corner for 3 seconds and enter your PIN.';

  @override
  String setupProgress(int percent, String downloaded, String total) {
    return '$percent %  ·  $downloaded of $total GB';
  }

  @override
  String get setupBackgroundTip => 'You can leave the app in the background: the download will continue.';

  @override
  String get setupDownload => 'Download (2.4 GB)';

  @override
  String get setupRetry => 'Try again';

  @override
  String get setupDownloadFailed =>
      'The download could not be completed. It will resume automatically when Wi-Fi is back, from where it stopped. Check that about 3 GB are free.';

  @override
  String get parentsTitle => 'Parents\' area';

  @override
  String get parentsSectionVoice => 'Voice';

  @override
  String get parentsSpeechRate => 'Speech rate';

  @override
  String get parentsSpeechRateSlow => 'Slow';

  @override
  String get parentsSpeechRateNormal => 'Normal';

  @override
  String get parentsSpeechRateFast => 'Fast';

  @override
  String get parentsLanguage => 'Language';

  @override
  String get parentsVoiceTitle => 'Character voice';

  @override
  String get parentsVoiceAutomatic => 'Automatic (best installed)';

  @override
  String parentsVoiceName(String position) {
    String _temp0 = intl.Intl.selectLogic(position, {
      'voice0': 'Cloud',
      'voice1': 'Sunny',
      'voice2': 'Breeze',
      'voice3': 'Coral',
      'voice4': 'Comet',
      'voice5': 'Rainbow',
      'voice6': 'Clover',
      'voice7': 'Wave',
      'voice8': 'Pine',
      'voice9': 'Rain',
      'other': 'Voice',
    });
    return '$_temp0';
  }

  @override
  String parentsVoiceNumbered(int number) {
    return 'Voice $number';
  }

  @override
  String get parentsVoiceHighQuality => 'high quality';

  @override
  String get parentsVoiceListen => 'Listen to the voice';

  @override
  String get parentsVoiceNone => 'No offline voices for this language: the system voice is used.';

  @override
  String get parentsVoiceInstallHint =>
      'Only voices that work offline are offered. To get more, download them in the Android settings, under \"Text-to-speech output\".';

  @override
  String get parentsSectionLook => 'Character';

  @override
  String get parentsLookSubtitle => 'Choose with the child how their buddy looks.';

  @override
  String get parentsLookBackground => 'Background';

  @override
  String get parentsLookColor => 'Color';

  @override
  String get parentsLookAntenna => 'Antenna';

  @override
  String lookBackgroundName(String background) {
    String _temp0 = intl.Intl.selectLogic(background, {
      'daySky': 'Daytime sky',
      'sunset': 'Sunset',
      'night': 'Night',
      'forest': 'Forest',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String lookColorName(String color) {
    String _temp0 = intl.Intl.selectLogic(color, {
      'sunny': 'Yellow',
      'mint': 'Mint',
      'berry': 'Raspberry',
      'lavender': 'Lavender',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String lookAntennaName(String antennaTip) {
    String _temp0 = intl.Intl.selectLogic(antennaTip, {
      'ball': 'Ball',
      'star': 'Star',
      'heart': 'Heart',
      'flower': 'Flower',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String get parentsSectionListening => 'Listening';

  @override
  String get parentsHandsFreeTitle => 'Hands-free: \"take the photo!\"';

  @override
  String get parentsHandsFreeSubtitle =>
      'After each answer, it listens for a few seconds in case the child asks for a photo by voice.';

  @override
  String get parentsAlwaysAudioTitle => 'Always send the audio to the model';

  @override
  String get parentsAlwaysAudioSubtitle =>
      'By default the phone\'s own speech recognition is used, which is faster. Turn this on if the character does not understand the child well.';

  @override
  String get parentsSectionPrivacy => 'Privacy';

  @override
  String get parentsSaveMemoriesTitle => 'Save memories';

  @override
  String get parentsSaveMemoriesSubtitle => 'Saves photos and conversations only on this phone.';

  @override
  String parentsSavedMemoriesCount(int count) {
    return 'Saved now: $count.';
  }

  @override
  String get parentsSaveMemoriesOffNote => 'Off: everything is forgotten when the session ends.';

  @override
  String get parentsClearHistoryTitle => 'Clear history';

  @override
  String get parentsClearHistorySubtitle => 'Deletes the current photo, the conversation and the saved memories.';

  @override
  String get parentsClearHistoryConfirmTitle => 'Clear the history?';

  @override
  String get parentsClearHistoryConfirmBody => 'The current conversation and all saved memories will be deleted.';

  @override
  String get parentsHistoryCleared => 'History cleared';

  @override
  String get parentsConfirmDelete => 'Yes, delete';

  @override
  String get parentsPermissionsTitle => 'Camera and microphone permissions';

  @override
  String get parentsPermissionsSubtitle => 'Opens the system settings if they were denied.';

  @override
  String get parentsSectionModel => 'Model';

  @override
  String parentsModelOnDevice(String modelName) {
    return '$modelName (on the device)';
  }

  @override
  String get parentsModelSubtitle => 'About 2.4 GB. Deleting it frees up space; it will have to be downloaded again.';

  @override
  String get parentsDeleteModelConfirmTitle => 'Delete the model?';

  @override
  String get parentsDeleteModelConfirmBody => 'About 2.4 GB will have to be downloaded again.';

  @override
  String get parentsDiagnosticsSubtitle => 'Response times and details of each turn.';

  @override
  String get parentsPrivacyFooter =>
      'Everything is processed on the device. No photo, audio or conversation is sent to the internet. Only Google\'s face detector sends anonymous usage statistics, without images.';

  @override
  String get diagnosticsTitle => 'Diagnostics';

  @override
  String get diagnosticsClearTraces => 'Clear traces';

  @override
  String get diagnosticsModel => 'Model';

  @override
  String get diagnosticsVoice => 'Voice';

  @override
  String get diagnosticsHearing => 'Hearing';

  @override
  String get diagnosticsCurrentPhoto => 'Current photo';

  @override
  String get diagnosticsNoPhoto => 'no photo';

  @override
  String get diagnosticsContextUsed => 'Context used';

  @override
  String diagnosticsTokens(String count) {
    return '$count tokens';
  }

  @override
  String get diagnosticsTurns => 'Turns';

  @override
  String get diagnosticsMedianReaction => 'Reaction (median)';

  @override
  String get diagnosticsMedianTranscript => 'Text ready (median)';

  @override
  String get diagnosticsMedianFirstToken => 'First token (median)';

  @override
  String get diagnosticsMedianFirstWord => 'First word (median)';

  @override
  String get diagnosticsMedianTotal => 'Total (median)';

  @override
  String get diagnosticsMedianPhotoPreparation => 'Photo to model (median)';

  @override
  String get diagnosticsTypedTestTitle => 'Test with text (same path as voice)';

  @override
  String get diagnosticsTypedTestHint => 'What is this?';

  @override
  String get diagnosticsNoTurns => 'No turns yet. Take a photo or ask something.';

  @override
  String get diagnosticsMemoryNote =>
      'This data lives only in the phone\'s memory and is deleted when the app is closed.';

  @override
  String get diagnosticsEngineTitle => 'Model engine';

  @override
  String get diagnosticsEngineNote =>
      'Each change reloads the model and sends it the photo again. Clear the traces before measuring another combination.';

  @override
  String get diagnosticsEngineText => 'Text';

  @override
  String get diagnosticsEnginePhoto => 'Photo';

  @override
  String get diagnosticsFullPrecisionTitle => 'Full precision (fp32)';

  @override
  String get diagnosticsFullPrecisionSubtitle =>
      'GPU only. Prevents corrupted text on some GPUs; loads more slowly and uses more memory.';

  @override
  String get diagnosticsLoadingModel => 'Loading the model…';

  @override
  String diagnosticsEngineSummary(String textUnit, String photoUnit) {
    return 'text $textUnit · photo $photoUnit';
  }

  @override
  String diagnosticsTraceTimes(String reaction, String firstWord, String total) {
    return 'reaction $reaction · 1st word $firstWord · total $total';
  }

  @override
  String get diagnosticsTraceEngine => 'Engine';

  @override
  String get diagnosticsTraceFacesHidden => 'Faces hidden';

  @override
  String get diagnosticsTraceDetectorError => 'detector error';

  @override
  String get diagnosticsTraceHeardBy => 'Heard by';

  @override
  String get diagnosticsTraceTranscriptReady => 'Text ready';

  @override
  String get diagnosticsTracePhotoWait => 'Wait for photo';

  @override
  String get diagnosticsTraceFirstToken => 'First token';

  @override
  String get diagnosticsTraceTranscript => 'What it heard';

  @override
  String get diagnosticsTraceImageSent => 'Photo sent';

  @override
  String get diagnosticsTraceNewConversation => 'New conversation';

  @override
  String get diagnosticsTraceContextBefore => 'Context before';

  @override
  String get diagnosticsTracePrompt => 'Prompt to the model';

  @override
  String get diagnosticsTraceRawAnswer => 'Model answer';

  @override
  String get diagnosticsTraceSpokenAnswer => 'Said to the child';

  @override
  String get diagnosticsTraceBlocked => 'Blocked';

  @override
  String get turnKindPhoto => 'photo';

  @override
  String get turnKindPhotoPreparation => 'photo to model';

  @override
  String get turnKindVoice => 'voice';

  @override
  String get turnKindTyped => 'text';

  @override
  String get turnOutcomeInProgress => 'in progress';

  @override
  String get turnOutcomeCorrect => 'correct';

  @override
  String get turnOutcomeInterrupted => 'interrupted';

  @override
  String get turnOutcomeModelError => 'model error';

  @override
  String get turnOutcomeCameraError => 'camera error';

  @override
  String get turnOutcomePressTooShort => 'press too short';

  @override
  String get turnOutcomeNotHeard => 'not heard';

  @override
  String get turnOutcomePhotoCommand => 'photo command';

  @override
  String get turnOutcomeCancelled => 'cancelled';

  @override
  String get hearingMethodOnDevice => 'on-device recognizer';

  @override
  String get hearingMethodAudio => 'audio to the model';

  @override
  String get hearingMethodTyped => 'typed text';

  @override
  String get semanticsStop => 'Stop';

  @override
  String get semanticsEar => 'Ear: press and hold to talk';

  @override
  String get semanticsEye => 'Eye: take a photo';

  @override
  String get semanticsParentGate => 'Parents\' area: press and hold for three seconds';

  @override
  String get next => 'Next';

  @override
  String get check => 'Check';

  @override
  String get parentSetupTitle => 'Set up for adults';

  @override
  String get parentSetupIntro =>
      'Before the child uses Co-Mundo, tell us their age and choose a PIN that only adults know. The model keeps downloading in the meantime.';

  @override
  String get parentSetupAgeQuestion => 'How old is the child?';

  @override
  String get parentSetupAgeHelp =>
      'Answers adapt their words and length to this age: a 4-year-old does not understand the same words as a 10-year-old. You can change it later in the parents\' area.';

  @override
  String get pinCreateTitle => 'Choose a 4-digit PIN';

  @override
  String get pinCreateHelp =>
      'It protects the parents\' area. Do not use your phone\'s unlock code or easy sequences such as 1234.';

  @override
  String get pinConfirmTitle => 'Enter the PIN again';

  @override
  String get pinConfirmHelp => 'To make sure there are no typos.';

  @override
  String get pinTooObvious => 'That PIN is too easy to guess. Choose another one.';

  @override
  String get pinMismatch => 'The PINs do not match. Start again.';

  @override
  String get pinSaved => 'PIN saved';

  @override
  String get pinEnterTitle => 'Enter the parents\' PIN';

  @override
  String pinWrong(int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: 'Wrong PIN. $remaining attempts left.',
      one: 'Wrong PIN. 1 attempt left.',
    );
    return '$_temp0';
  }

  @override
  String pinLocked(int seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get pinForgot => 'Forgot the PIN?';

  @override
  String get pinChallengeTitle => 'Adults only';

  @override
  String pinChallengeQuestion(int left, int right) {
    return 'To create a new PIN, work out: $left × $right';
  }

  @override
  String get pinChallengeHint => 'Result';

  @override
  String get pinChallengeWrong => 'That is not the right result.';

  @override
  String get parentsSectionChild => 'Child';

  @override
  String get parentsChildAgeTitle => 'Child\'s age';

  @override
  String get parentsChildAgeSubtitle => 'Answers adapt their words and length to this age.';

  @override
  String get parentsChangePinTitle => 'Change PIN';

  @override
  String get parentsChangePinSubtitle => 'The PIN protects this area.';

  @override
  String semanticsPinDigits(int entered, int total) {
    return '$entered of $total digits entered';
  }

  @override
  String get semanticsDeleteDigit => 'Delete digit';

  @override
  String semanticsChildAge(int age) {
    return '$age years old';
  }

  @override
  String get tutorialSkip => 'Skip';

  @override
  String get tutorialBack => 'Back';

  @override
  String get tutorialListenAgain => 'Listen again';

  @override
  String get tutorialFinish => 'We did it together';

  @override
  String get tutorialAdultTitle => 'Do it together';

  @override
  String get tutorialAdultBody =>
      'Sit next to the child for this short tutorial (about two minutes). Co-Mundo will explain out loud how to use it, and how to use it responsibly. Turn up the volume and press Next.';

  @override
  String get tutorialEyeTitle => 'My eye';

  @override
  String get tutorialEyeBody =>
      'Press my eye to take a photo of something you want to discover. I will count to three before taking it.';

  @override
  String get tutorialPhotoTitle => 'Photos I understand';

  @override
  String get tutorialPhotoBody =>
      'So I know what it is, take the photo of just one thing, in the middle, with good light and from close up.';

  @override
  String get photoTipGood => 'Like this!';

  @override
  String get photoTipDark => 'Too dark';

  @override
  String get photoTipCluttered => 'Too many things';

  @override
  String get photoTipFar => 'Too far';

  @override
  String get tutorialEarTitle => 'My ear';

  @override
  String get tutorialEarBody => 'Hold my ear down while you ask me your question, and let go when you finish.';

  @override
  String get tutorialPeopleTitle => 'People';

  @override
  String get tutorialPeopleBody =>
      'Do not take photos of people without asking them first. If someone appears in a photo, I will cover their face.';

  @override
  String get tutorialDangerTitle => 'Careful!';

  @override
  String get tutorialDangerBody =>
      'If you see something dangerous, like plugs, fire or medicines, do not touch it and tell a grown-up.';

  @override
  String get tutorialStopTitle => 'Stop me';

  @override
  String get tutorialStopBody => 'If I am talking and you want to ask something else, tap me or hold my ear again.';

  @override
  String get tutorialDoneTitle => 'All set!';

  @override
  String get tutorialDoneBody =>
      'Remember: Co-Mundo works without internet, and photos are forgotten when the session ends unless you turn on memories. You can repeat this tutorial from the parents\' area.';

  @override
  String get parentsTutorialTitle => 'Repeat the tutorial';

  @override
  String get parentsTutorialSubtitle => 'Go through it again together with the child.';

  @override
  String semanticsTutorialPage(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get diagramPlantParts => 'Parts of a plant';

  @override
  String get diagramWaterCycle => 'The water cycle';

  @override
  String get diagramInsectParts => 'Parts of an insect';

  @override
  String get diagramButterflyLifeCycle => 'How a butterfly grows';

  @override
  String get diagramBirdParts => 'Parts of a bird';

  @override
  String get diagramDayAndNight => 'Day and night';

  @override
  String get diagnosticsTraceDiagram => 'Picture shown';

  @override
  String get diagnosticsTraceNoDiagram => 'none';

  @override
  String semanticsDiagram(String name) {
    return 'Picture: $name. Tap to see it bigger';
  }

  @override
  String get diagramLabelFlower => 'Flower';

  @override
  String get diagramLabelLeaves => 'Leaves';

  @override
  String get diagramLabelStem => 'Stem';

  @override
  String get diagramLabelRoots => 'Roots';

  @override
  String get diagramLabelSun => 'Sun';

  @override
  String get diagramLabelVapour => 'Vapour';

  @override
  String get diagramLabelCloud => 'Cloud';

  @override
  String get diagramLabelRain => 'Rain';

  @override
  String get diagramLabelRiver => 'River';

  @override
  String get diagramLabelSea => 'Sea';

  @override
  String get diagramLabelAntennae => 'Antennae';

  @override
  String get diagramLabelHead => 'Head';

  @override
  String get diagramLabelThorax => 'Thorax';

  @override
  String get diagramLabelAbdomen => 'Abdomen';

  @override
  String get diagramLabelLegs => 'Legs';

  @override
  String get diagramLabelEgg => 'Eggs';

  @override
  String get diagramLabelCaterpillar => 'Caterpillar';

  @override
  String get diagramLabelChrysalis => 'Chrysalis';

  @override
  String get diagramLabelButterfly => 'Butterfly';

  @override
  String get diagramLabelBeak => 'Beak';

  @override
  String get diagramLabelWing => 'Wing';

  @override
  String get diagramLabelTail => 'Tail';

  @override
  String get diagramLabelFeet => 'Feet';

  @override
  String get diagramLabelDay => 'Day';

  @override
  String get diagramLabelNight => 'Night';

  @override
  String get diagramLabelEarthTurns => 'Earth turns';

  @override
  String get semanticsCloseDiagram => 'Close the picture';

  @override
  String get toolBenchmarkTitle => 'Tool calling test';

  @override
  String toolBenchmarkNote(int count) {
    return 'Asks $count written questions, each in a new conversation without a photo, and checks whether the right picture is shown. It takes a few minutes; afterwards the child\'s conversation reopens with the photo.';
  }

  @override
  String get toolBenchmarkRun => 'Run test';

  @override
  String get toolBenchmarkCopy => 'Copy results';

  @override
  String get toolBenchmarkCopied => 'Results copied. Paste them into a spreadsheet or the report.';

  @override
  String toolBenchmarkProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get toolBenchmarkAccuracy => 'Accuracy';

  @override
  String toolBenchmarkAccuracyValue(int correct, int total, String percent) {
    return '$correct of $total ($percent %)';
  }

  @override
  String get toolBenchmarkDiagramWhenExpected => 'Right picture when it should';

  @override
  String get toolBenchmarkDiagramWhenNotExpected => 'Picture when it should not';

  @override
  String toolBenchmarkCountValue(int count, int total) {
    return '$count of $total';
  }

  @override
  String get toolBenchmarkMedianDiagram => 'Time to picture (median)';

  @override
  String toolBenchmarkExpectedGot(String expected, String got) {
    return 'expected: $expected · got: $got';
  }

  @override
  String get toolBenchmarkModelError => 'model error';

  @override
  String get photoBenchmarkTitle => 'Photo test';

  @override
  String photoBenchmarkNote(int count, String question) {
    return 'Pick up to $count photos from the gallery. Each one follows the same path as a camera photo (with faces pixelated) and is asked \"$question\" in a new conversation. Mark whether each answer is right. The photos are not saved; afterwards the child\'s conversation reopens with the photo.';
  }

  @override
  String get photoBenchmarkPick => 'Pick photos and run';

  @override
  String get photoBenchmarkNothingPicked => 'No photo was picked.';

  @override
  String get photoBenchmarkJudged => 'Marked';

  @override
  String get photoBenchmarkHiddenFaces => 'Faces pixelated';

  @override
  String get photoBenchmarkDiagrams => 'Photos with a picture';

  @override
  String photoBenchmarkPhotoNumber(int number) {
    return 'Photo $number';
  }

  @override
  String photoBenchmarkFacesInPhoto(int count) {
    return 'faces pixelated: $count';
  }

  @override
  String photoBenchmarkTimes(String photo, String firstToken, String total) {
    return 'photo $photo · first token $firstToken · total $total';
  }

  @override
  String get photoBenchmarkFailed => 'The photo could not be processed';

  @override
  String get photoBenchmarkMarkCorrect => 'Right answer';

  @override
  String get photoBenchmarkMarkWrong => 'Wrong answer';
}
