// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Follow the device';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageDutch => 'Nederlands';

  @override
  String get cancel => 'Cancel';

  @override
  String get continueLabel => 'Continue';

  @override
  String get close => 'Close';

  @override
  String get remove => 'Remove';

  @override
  String get done => 'Done';

  @override
  String get retry => 'Retry';

  @override
  String get back => 'Back';

  @override
  String get leave => 'Leave';

  @override
  String get stay => 'Stay';

  @override
  String get settings => 'Settings';

  @override
  String get player => 'Player';

  @override
  String get ready => 'Ready';

  @override
  String get waitingForHost => 'Waiting for the host';

  @override
  String get nextRoundInMoment => 'Next round in a moment.';

  @override
  String get hostAGame => 'Host a game';

  @override
  String get hostAGameSubtitle => 'Pick the mode, rounds and pace';

  @override
  String get joinAGame => 'Join a game';

  @override
  String get joinAGameSubtitle => 'Scan the host\'s QR code';

  @override
  String get homeFooter =>
      'Same room, same Wi-Fi. Photos stay between players.';

  @override
  String get lastRoom => 'Last room';

  @override
  String roomLabel(String roomId) {
    return 'Room $roomId';
  }

  @override
  String get forgetRoom => 'Forget this room';

  @override
  String get howItPlays => 'How it plays';

  @override
  String get guideSetTable => 'Pick the game';

  @override
  String get guideSetTableBody => 'Mode, rounds and pace.';

  @override
  String get guideScanIn => 'Friends scan in';

  @override
  String get guideScanInBody => 'Friends join from the QR.';

  @override
  String get guidePlay => 'Play';

  @override
  String get guidePlayBody =>
      'Guess a photo, build a meme or travel through time.';

  @override
  String get heroFact => '2-12 players · Same Wi-Fi or online';

  @override
  String get heroTitle => 'Whose camera\nroll is this?';

  @override
  String get heroSubtitle =>
      'One photo at a time. Everyone guesses whose it is.';

  @override
  String get onlineRelayUsed =>
      'Online relay is used up today. Use the same Wi-Fi to keep playing.';

  @override
  String get guessWhosePhoto => 'Guess whose photo it is';

  @override
  String get onboardingTagline =>
      'One photo. One guess. Tap who you think took it.';

  @override
  String get onboardingFreeTitle => 'Same Wi-Fi is always free';

  @override
  String get onboardingFreeBody =>
      'Play Anywhere is optional, for friends on mobile data or another Wi-Fi. It comes with the Party Pass.';

  @override
  String get yourName => 'Your name';

  @override
  String get acceptTerms =>
      'I agree to the Terms of use and Community rules, including zero tolerance for objectionable content or abuse.';

  @override
  String get termsLink => 'Terms and community rules';

  @override
  String get privacy => 'Privacy';

  @override
  String get onboardingPhotoNote =>
      'Photos are only read when a match starts. You can keep private albums out of every game in Settings.';

  @override
  String get pickNameError => 'Pick a name your friends will recognise.';

  @override
  String get acceptTermsError => 'Agree to the terms before you continue.';

  @override
  String get joinAMatch => 'Join a match';

  @override
  String get connectingToHost => 'Connecting to the host';

  @override
  String get pasteInvite => 'Or paste an invite link';

  @override
  String get useThisLink => 'Use this link';

  @override
  String get cameraUnavailable =>
      'Camera unavailable. Allow access or paste a link below.';

  @override
  String get joiningAs => 'Joining as';

  @override
  String get nameShownAtTable => 'Shown to everyone at the table';

  @override
  String get joinTheRoom => 'Join the room';

  @override
  String get joining => 'Joining';

  @override
  String joinRoomTitle(String roomId) {
    return 'Join $roomId';
  }

  @override
  String get invalidInvite =>
      'That invite is not valid. Scan the QR code again.';

  @override
  String get chooseGame => 'Choose the game';

  @override
  String get chooseGameSubtitle => 'Pick a single mode or mix your favorites.';

  @override
  String get nextRounds => 'Next: rounds';

  @override
  String get howManyRounds => 'How many rounds?';

  @override
  String get roundsSubtitle =>
      'Short and sharp. You can always add five more at the podium.';

  @override
  String get nextPace => 'Next: pick the pace';

  @override
  String get quickGame => 'Quick game';

  @override
  String get partySize => 'Party size';

  @override
  String get longTable => 'Long table';

  @override
  String get allNighter => 'All nighter';

  @override
  String get pickPace => 'Pick the pace';

  @override
  String get openRoom => 'Open the room';

  @override
  String get couldNotOpenRoom => 'Could not open the room.';

  @override
  String stepOf(int step) {
    return 'Step $step of 3';
  }

  @override
  String get hostAGameTitle => 'Host a game';

  @override
  String roundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String get paceClassicSubtitle =>
      'How long does everyone get to guess each photo?';

  @override
  String get paceCaptionSubtitle =>
      'How long does everyone get to write a caption?';

  @override
  String get paceTimelineSubtitle =>
      'How long does everyone get to choose a date?';

  @override
  String get paceMixedSubtitle => 'Each mode keeps its own clock.';

  @override
  String get paceFastClassic => 'Snap decisions.';

  @override
  String get paceNormalClassic => 'The party standard.';

  @override
  String get paceSlowClassic => 'For the big table.';

  @override
  String get paceFastCaption => 'A quick caption.';

  @override
  String get paceNormalCaption => 'Time to be funny.';

  @override
  String get paceSlowCaption => 'No rush, make it good.';

  @override
  String get paceFastTimeline => 'A quick date.';

  @override
  String get paceNormalTimeline => 'Think it through.';

  @override
  String get paceSlowTimeline => 'For the history buffs.';

  @override
  String get paceFastMixed => 'Every mode at its fast clock.';

  @override
  String get paceNormalMixed => 'Every mode at its normal clock.';

  @override
  String get paceSlowMixed => 'Every mode at its slow clock.';

  @override
  String get paceZoomSubtitle => 'Fifteen seconds. One detail.';

  @override
  String get paceSabotageSubtitle => 'Draw, swap and submit.';

  @override
  String get paceFastZoom => 'Early eyes, big points.';

  @override
  String get paceNormalZoom => 'The detail zooms out.';

  @override
  String get paceSlowZoom => 'Every second counts.';

  @override
  String get paceFastSabotage => 'A quick doodle.';

  @override
  String get paceNormalSabotage => 'Time for one good joke.';

  @override
  String get paceSlowSabotage => 'No rush, sabotage it.';

  @override
  String get mixed => 'Mixed';

  @override
  String secondsShort(int seconds) {
    return '${seconds}s';
  }

  @override
  String paceSemantic(String pace, String detail, String blurb) {
    return '$pace, $detail. $blurb';
  }

  @override
  String get paceFast => 'Fast';

  @override
  String get paceNormal => 'Normal';

  @override
  String get paceSlow => 'Slow';

  @override
  String get rejoin => 'Rejoin';

  @override
  String get yourRoom => 'Your room';

  @override
  String get lobby => 'Lobby';

  @override
  String get leaveMatch => 'Leave match';

  @override
  String get scanToJoin => 'Scan to join';

  @override
  String get scanToJoinBody =>
      'Point any camera at the code. No app download needed to join.';

  @override
  String get showRoomQr => 'Show room QR';

  @override
  String get roomQrShareText => 'Join my WhoTook room';

  @override
  String roomCode(String roomId) {
    return 'ROOM $roomId';
  }

  @override
  String get sameWifi => 'Same Wi-Fi';

  @override
  String get online => 'Online';

  @override
  String get onlineWifiHint =>
      'If everyone joins the same Wi-Fi, it is faster and your photos stay on your network.';

  @override
  String get shareInviteLink => 'Share invite link';

  @override
  String get hostStartsPhotoCheck =>
      'The host starts the photo check when everyone is here.';

  @override
  String get waitingForHostToStart => 'Waiting for the host to start';

  @override
  String get matchInProgressTitle => 'Match in progress';

  @override
  String get matchInProgressBody =>
      'You are in the room. As soon as this round finishes, you automatically join the next round.';

  @override
  String get watchingLive => 'Live from the table';

  @override
  String watchingRound(int current, int total) {
    return 'Watching round $current of $total';
  }

  @override
  String playersJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players joined',
      one: '1 player joined',
    );
    return '$_temp0';
  }

  @override
  String get waitingFirstFriend => 'Waiting for the first friend';

  @override
  String get waitingFirstFriendBody =>
      'The QR code above is the only thing they need.';

  @override
  String get editAction => 'Edit';

  @override
  String get editGameBody =>
      'Changes reach everyone in the room. You can edit again until the photo check starts.';

  @override
  String get tonightsGame => 'Tonight\'s game';

  @override
  String get modeLabel => 'Mode';

  @override
  String get roundsLabel => 'Rounds';

  @override
  String get paceLabel => 'Pace';

  @override
  String removePlayerTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removePlayerLobbyBody =>
      'They leave this room. They can join again with the QR code.';

  @override
  String get inviteLink => 'Invite link';

  @override
  String get copied => 'Copied';

  @override
  String get copyLink => 'Copy link';

  @override
  String get playerOptions => 'Player options';

  @override
  String get removeFromRoom => 'Remove from room';

  @override
  String get startPhotoCheck => 'Start photo check';

  @override
  String get hostLabel => 'Host';

  @override
  String get choosing => 'Choosing';

  @override
  String get modeClassic => 'Classic';

  @override
  String get modeCaptionThis => 'Caption This';

  @override
  String get modeTimeTraveler => 'Time Traveler';

  @override
  String get modeMixedParty => 'Mixed Party';

  @override
  String get modeZoomOut => 'Zoom-Out';

  @override
  String get modePhotoSabotage => 'Foto-Sabotage';

  @override
  String get rerollAll => 'Reroll all';

  @override
  String get waitingForPlayersButton => 'Waiting for players';

  @override
  String get forceStartMatch => 'Force start match';

  @override
  String get checkYourPhotos => 'Check your photos';

  @override
  String photosAllHere(int count) {
    return 'All $count photos for this match are here. Reroll all for a different set.';
  }

  @override
  String photosPartial(int count, int needed) {
    return 'You have $count of $needed. Reroll all to fill the set.';
  }

  @override
  String get photosReading => 'Reading the photos for this match.';

  @override
  String photosTooFew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Only $count usable photos found. Add photos or allow more albums in Settings, then reroll. You can still continue with this set.',
      one: 'Only 1 usable photo found. Add photos or allow more albums in Settings, then reroll. You can still continue with this set.',
    );
    return '$_temp0';
  }

  @override
  String get noUsablePhotos => 'No usable photos found';

  @override
  String get noUsablePhotosBody =>
      'Allow photo access, or add a few photos to your gallery. Photos are only read from albums you allow.';

  @override
  String get photoSettings => 'Photo settings';

  @override
  String get secretPhotoPlanted => 'Secret photo planted';

  @override
  String get plantSecretPhoto => 'Plant one secret photo';

  @override
  String get plantSecretPhotoBody =>
      'One per match. It quietly replaces one of your approved photos.';

  @override
  String get couldNotReadAlbums => 'Could not read your albums.';

  @override
  String get couldNotReadAlbum => 'Could not read this album.';

  @override
  String get couldNotReadPhoto => 'That photo could not be read. Try another.';

  @override
  String get couldNotSharePhoto =>
      'That photo could not be shared. Try another.';

  @override
  String get pickPhotoToPlant => 'Pick the photo to plant';

  @override
  String get pickPhotoToPlantBody =>
      'Any photo from your albums. One per match, and nobody learns which one it was until the podium.';

  @override
  String get readingAlbums => 'Reading your albums';

  @override
  String get albumsUnavailable => 'Albums are not available';

  @override
  String get albumsUnavailableBody =>
      'Photo access may be off. Allow it and try again.';

  @override
  String get noPhotosToPlant => 'No photos to plant';

  @override
  String get noPhotosToPlantBody =>
      'No approved photos are available on this device yet.';

  @override
  String get fromApprovedPhotos => 'From your approved photos';

  @override
  String roundOf(int round, int total) {
    return 'Round $round of $total';
  }

  @override
  String get whoTookThis => 'Who took this';

  @override
  String screenshotBy(String name) {
    return '$name took a screenshot';
  }

  @override
  String get lockedInWaiting => 'Locked in, waiting for the others.';

  @override
  String get getReady => 'Get ready';

  @override
  String get tapWhoTook => 'Tap who took the photo as soon as it appears';

  @override
  String get tapNameToLock => 'Tap a name to lock in';

  @override
  String get noAnswer => 'No answer.';

  @override
  String yourPhotoYouGotIt(int points) {
    return 'Your photo. You got it. +$points';
  }

  @override
  String youGotIt(int points) {
    return 'You got it. +$points';
  }

  @override
  String get yourPhotoWrongGuess => 'Your photo. Wrong guess.';

  @override
  String get wrongGuess => 'Wrong guess.';

  @override
  String playersFooled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players fooled',
      one: '1 player fooled',
    );
    return '$_temp0';
  }

  @override
  String playersDidNotAnswer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count did not answer',
      one: '1 did not answer',
    );
    return '$_temp0';
  }

  @override
  String get everyoneGotItRight => 'Everyone got it right';

  @override
  String shotBy(String name) {
    return 'Shot by $name';
  }

  @override
  String get whoTookIt => 'Who took it?';

  @override
  String fastestAward(String name, String seconds) {
    return 'Fastest: $name ${seconds}s';
  }

  @override
  String get nobodyGuessed => 'Nobody guessed it';

  @override
  String get everyoneNailedIt => 'Everyone nailed it';

  @override
  String get writeFunniestCaption => 'Write the funniest caption';

  @override
  String get captionSentWaiting => 'Caption sent. Waiting for the others.';

  @override
  String get yourCaption => 'Your caption';

  @override
  String get makeItWeird => 'Make it weird.';

  @override
  String get waitingForOthers => 'Waiting for the others';

  @override
  String get sendCaption => 'Send caption';

  @override
  String votesIn(int votes, int total) {
    return '$votes of $total votes in. The reveal starts when everyone has voted.';
  }

  @override
  String get tapOneCaption => 'Tap one caption. You cannot pick your own.';

  @override
  String get voteLockedWaiting => 'Vote locked. Waiting for the table.';

  @override
  String get revealNow => 'Reveal now';

  @override
  String get noCaptions => 'No captions';

  @override
  String get thisRoundMovesOn => 'This round will move on.';

  @override
  String get tableHasSpoken => 'The table has spoken';

  @override
  String photoBy(String name) {
    return 'Photo by $name';
  }

  @override
  String get yourCaptionZero => 'No votes this round.';

  @override
  String yourCaptionVotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your caption got $count votes.',
      one: 'Your caption got 1 vote.',
    );
    return '$_temp0';
  }

  @override
  String get zeroVotes => 'Zero votes';

  @override
  String get groupMenace => 'Group menace';

  @override
  String get topCaption => 'Top caption';

  @override
  String voteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '1 vote',
    );
    return '$_temp0';
  }

  @override
  String captionAuthorBadge(String author, String badge) {
    return '$author · $badge';
  }

  @override
  String get whenWasThisTaken => 'When was this taken?';

  @override
  String get guessYearMonth => 'Guess the year and month';

  @override
  String lockedDate(String date) {
    return 'Locked: $date';
  }

  @override
  String lockInDate(String date) {
    return 'Lock in $date';
  }

  @override
  String get timeLord => 'Time Lord';

  @override
  String get mostDelusional => 'Most delusional';

  @override
  String get noGuess => 'No guess';

  @override
  String get exact => 'exact';

  @override
  String offBy(String distance) {
    return 'off by $distance';
  }

  @override
  String monthCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String yearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get matchAwards => 'Match awards';

  @override
  String get oneMoreRound => 'One more round (5)';

  @override
  String get backToLobby => 'Back to lobby';

  @override
  String points(int score) {
    return '$score pts';
  }

  @override
  String get quickestDraw => 'Quickest draw';

  @override
  String get longestStreak => 'Longest streak';

  @override
  String get masterOfMystery => 'Unguessable Photo';

  @override
  String awardWrongGuesses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wrong guesses',
      one: '1 wrong guess',
    );
    return '$_temp0';
  }

  @override
  String itWasPhotoOf(String name) {
    return 'It was $name\'s photo!';
  }

  @override
  String guessedWrong(String name) {
    return 'Guessed $name';
  }

  @override
  String get guessedCorrectly => 'Guessed right';

  @override
  String get noGuessMade => 'No guess';

  @override
  String get tapToZoom => 'Tap to zoom';

  @override
  String get tapToZoomBody => 'Pinch to inspect the details';

  @override
  String get paparazzi => 'Paparazzi';

  @override
  String get smoothPlanter => 'Smooth planter';

  @override
  String awardSeconds(String seconds) {
    return '${seconds}s';
  }

  @override
  String awardStreak(int count) {
    return '${count}x';
  }

  @override
  String awardPoints(int count) {
    return '$count pts';
  }

  @override
  String awardFrames(int count) {
    return '$count screenshots';
  }

  @override
  String awardFooled(int count) {
    return 'fooled $count';
  }

  @override
  String moreRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more rounds',
      one: '1 more round',
    );
    return '$_temp0';
  }

  @override
  String get swapBeforeTimer => 'Swap anything you like before the timer ends.';

  @override
  String get pickingExtraPhotos => 'Picking extra photos';

  @override
  String get freshFrames =>
      'Fresh frames are coming from your albums. This stays on your device.';

  @override
  String get approve => 'Approve';

  @override
  String get reviewDemo => 'Game demo';

  @override
  String get closeDemo => 'Close demo';

  @override
  String get tryDemo => 'Try the demo';

  @override
  String get tryDemoBody =>
      'Play the real game with three bots and twelve bundled photos.';

  @override
  String get demoIntroTitle => 'A real game, without the setup';

  @override
  String get demoIntroBody =>
      'This demo runs the same host, rules and screens as a live room. Three bots join with twelve bundled photos. Your gallery, camera and network are not used.';

  @override
  String get demoIntroNotice =>
      'Everything here is simulated. Nothing leaves this phone.';

  @override
  String get demoLineup => 'Your table';

  @override
  String get demoBotRoles =>
      'You are the host. Lotte, Sam and Noor answer automatically, but you still get to play every round.';

  @override
  String get demoTryModes =>
      'Pick a mode here, or change it in the lobby before the photo check.';

  @override
  String get startDemo => 'Start demo';

  @override
  String get demoLobbyTitle => 'Your demo table';

  @override
  String get demoLobbyBody =>
      'Three bots are ready. Start the photo check when you want to play.';

  @override
  String get demoPreparing => 'Setting up the demo table';

  @override
  String get demoFailed => 'The demo could not start. Close it and try again.';

  @override
  String get endDemoTitle => 'End demo?';

  @override
  String get endDemoBody =>
      'The bots and this room will be removed. Your real rooms are not affected.';

  @override
  String get endDemo => 'End demo';

  @override
  String get demoEndedTitle => 'Demo ended';

  @override
  String get demoEndedBody =>
      'You can close this screen and start a real room, or play the demo again.';

  @override
  String get placeFirst => '1st';

  @override
  String get placeSecond => '2nd';

  @override
  String get placeThird => '3rd';

  @override
  String placeNth(int place) {
    return '${place}th';
  }

  @override
  String get lockedIn => 'Locked in';

  @override
  String get podium => 'Podium';

  @override
  String get champion => 'Champion';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get nameLabel => 'Name';

  @override
  String get nameHelper => 'Shown to other players';

  @override
  String get avatar => 'Avatar';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Follow the device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get privateAlbums => 'Private albums';

  @override
  String excludedCount(int count) {
    return '$count excluded';
  }

  @override
  String get privateAlbumsBody =>
      'Optional. Excluded albums are never drawn from in any match.';

  @override
  String get albumListUnavailable => 'Album list unavailable';

  @override
  String get albumListUnavailableBody =>
      'Photo access was not granted. Allow it and try again.';

  @override
  String get noAlbums => 'No albums found';

  @override
  String get noAlbumsBody =>
      'Allow photo access to choose private albums. Photos are only read when a match starts.';

  @override
  String get allowPhotoAccess => 'Allow photo access';

  @override
  String photosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get onlineRelay => 'Online relay';

  @override
  String get onlineRelayBody =>
      'Local play never uses a server. Online play uses a small relay for friends elsewhere.';

  @override
  String get selfHostedRelay => 'Self-hosted relay';

  @override
  String get selfHostedRelayBody =>
      'Point the app at your own signaling and TURN server';

  @override
  String get signalingUrl => 'Signaling URL';

  @override
  String signalingUrlHelper(String url) {
    return 'Default: $url';
  }

  @override
  String get customTurnUrl => 'TURN URI';

  @override
  String get customTurnHelper => 'Optional, e.g. turn:turn.example.org:3478';

  @override
  String get turnUsername => 'Username';

  @override
  String get turnCredential => 'Password';

  @override
  String get resetToDefault => 'Reset to default';

  @override
  String get saveRelay => 'Save relay';

  @override
  String get helpAndLegal => 'Help and legal';

  @override
  String get reportContent => 'Report content or a player';

  @override
  String reportBody(String email) {
    return 'Send the room code and what happened to $email';
  }

  @override
  String get reportIssue => 'Report this issue';

  @override
  String reportIssueBody(String email) {
    return 'Send diagnostics and recent errors to $email';
  }

  @override
  String get reportBodyIntro =>
      'What went wrong? (Type your explanation above)';

  @override
  String get reportDiagnostics => 'Diagnostics (do not remove)';

  @override
  String get reportRecentLogs => 'Recent logs';

  @override
  String reportNoMailApp(String email) {
    return 'No mail app found. The report was copied to the clipboard. Mail it to $email.';
  }

  @override
  String get reportCopyFailed =>
      'Could not open a mail app or copy the report.';

  @override
  String get reportEmailAction => 'Email with diagnostics';

  @override
  String get reportEmailBody => 'A short report that fits in any mail app';

  @override
  String get reportShareAction => 'Share log file';

  @override
  String get reportShareBody =>
      'The full report as a text file, to send as an attachment';

  @override
  String reportShareMessage(String email) {
    return 'WhoTook diagnostics for $email. The full report is attached as a text file.';
  }

  @override
  String get reportCopyAction => 'Copy report';

  @override
  String get reportCopied => 'Report copied to the clipboard.';

  @override
  String get reportShareFailed => 'Could not share the log file.';

  @override
  String get demoTakingLong => 'This is taking longer than expected.';

  @override
  String get demoRetry => 'Try again';

  @override
  String get termsAndRules => 'Terms and community rules';

  @override
  String get openSource =>
      'Open source under the AGPLv3. Photos stay on your phone.';

  @override
  String get trademark => 'WhoTook™ is a trademark of the project owner.';

  @override
  String get relaySignalingSchemeError =>
      'Signaling URL must start with https://, http://, wss:// or ws://';

  @override
  String get relayTurnSchemeError => 'TURN URL must start with turn: or turns:';

  @override
  String get relaySaved => 'Relay saved';

  @override
  String get relayDefault => 'Back to the default relay';

  @override
  String get about => 'About';

  @override
  String get support => 'Support';

  @override
  String avatarOption(int number) {
    return 'Avatar $number';
  }

  @override
  String get yourPhotoAvatar => 'Your photo avatar';

  @override
  String get pickAnAvatar => 'Pick an avatar';

  @override
  String get photoAvatarStored =>
      'Stored on this phone and shared only in the room.';

  @override
  String get avatarChoices =>
      'A selfie, a photo from your gallery, or an icon.';

  @override
  String get takeSelfie => 'Take a selfie';

  @override
  String get choosePhoto => 'Choose a photo';

  @override
  String get useIcon => 'Use an icon';

  @override
  String get cropTitle => 'Your photo';

  @override
  String get cropHint => 'Pinch to zoom and drag to centre your face.';

  @override
  String get savingPhoto => 'Saving photo';

  @override
  String get useThisPhoto => 'Use this photo';

  @override
  String get hostControls => 'Host controls';

  @override
  String get skipRound => 'Skip round';

  @override
  String get removePlayer => 'Remove player';

  @override
  String get skipRoundTitle => 'Skip this round?';

  @override
  String get skipRoundBody =>
      'The current screen ends now and the next round starts.';

  @override
  String get skipButton => 'Skip';

  @override
  String get removeAPlayer => 'Remove a player';

  @override
  String get removePlayerMatchBody =>
      'They leave this match. Their photo rounds stay in the game.';

  @override
  String get differentVersions => 'Different app versions';

  @override
  String versionWarningBody(
    String latestVersion,
    int latestBuild,
    String ownVersion,
    int ownBuild,
  ) {
    return 'Someone is on $latestVersion. You are on $ownVersion. Update so rounds and photos stay in sync.';
  }

  @override
  String get getUpdate => 'Get the update';

  @override
  String get keepPlaying => 'Keep playing';

  @override
  String get connectionLost => 'Connection lost';

  @override
  String reconnectingIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds left.',
      one: '1 second left.',
    );
    return 'Trying to reconnect. $_temp0';
  }

  @override
  String get leaveRoom => 'Leave room';

  @override
  String get leaveRoomTitle => 'Leave this room?';

  @override
  String get leaveRoomHostBody => 'The room closes for everyone.';

  @override
  String get leaveRoomGuestBody =>
      'You leave the room and can rejoin with the QR code.';

  @override
  String streakLabel(int count) {
    return 'Streak $count';
  }

  @override
  String get modeClassicBlurb => 'Guess who took it.';

  @override
  String get modeCaptionThisBlurb => 'Write the funniest caption.';

  @override
  String get modeTimeTravelerBlurb => 'Guess the year and month.';

  @override
  String get modeMixedPartyBlurb => 'All 6 games, shuffled.';

  @override
  String get modeZoomOutBlurb => 'Guess the photo as it zooms out.';

  @override
  String get modePhotoSabotageBlurb =>
      'Edit the same photo with markers and stickers.';

  @override
  String get mixedModesMinimum => 'Keep at least two modes in Mixed Party.';

  @override
  String modeSemantic(String label, String blurb) {
    return '$label. $blurb';
  }

  @override
  String get errorNoDatedPhotos =>
      'No photos with a date found. Allow another album or pick a different mode.';

  @override
  String get errorNeedAnotherPlayer =>
      'One more player has to scan the QR code before the match starts';

  @override
  String get errorPlayersNotReady => 'Everyone has to tap Ready first';

  @override
  String get errorPhotoAccessHost =>
      'Photo access is off. Allow photos in Settings, then start the photo check.';

  @override
  String get errorPhotoAccessClient =>
      'Photo access is off. Allow photos in Settings, then tap Reroll all.';

  @override
  String get errorOpenRoom => 'Could not open the room. Try again.';

  @override
  String get errorInvalidInvite =>
      'That invite is not valid. Scan the QR code again.';

  @override
  String get errorRelayLimit =>
      'Online relay is used up for today. Join the same Wi-Fi or a hotspot to keep playing.';

  @override
  String get errorReachHost =>
      'Could not reach the host. Check that you are on the same Wi-Fi or hotspot.';

  @override
  String get errorHostEnded =>
      'The host ended the room. Scan a new QR or host your own game.';

  @override
  String get errorRoomStarted =>
      'That room already started. Ask the host to open the lobby again.';

  @override
  String get errorRemovedByHost => 'The host removed you from the room.';

  @override
  String get errorSomethingWentWrong => 'Something went wrong. Try again.';

  @override
  String get errorNoPhotos => 'The host did not receive your photos';

  @override
  String get countdown => 'Countdown';

  @override
  String countdownSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String get syncingVaults => 'Syncing vaults';

  @override
  String syncingVaultsProgress(int received, int total) {
    return '$received of $total photos ready';
  }

  @override
  String get loadingStartingMatch => 'Starting match';

  @override
  String get loadingReadingPhotos => 'Reading your photos';

  @override
  String get loadingJoining => 'Joining match';

  @override
  String get errorPlantUsed => 'This photo plant is once per game.';

  @override
  String get errorNotReady => 'Tap Ready before planting a photo.';

  @override
  String get errorNotPlanter =>
      'Only the chosen player can plant a photo this game.';

  @override
  String get errorWrongOwner => 'That photo is not yours.';

  @override
  String get errorNoUnplayedPhoto =>
      'Every approved photo has already been shown.';

  @override
  String get errorEmptyCaption => 'Write something first.';

  @override
  String get errorCaptionTooLong => 'Keep the caption under 80 characters.';

  @override
  String get errorAlreadyGuessed => 'Your guess is already locked.';

  @override
  String get errorAlreadyVoted => 'Your vote is already locked.';

  @override
  String get errorAlreadyCaptioned => 'Your caption is already locked.';

  @override
  String secondsLeftShort(String seconds) {
    return '$seconds s left';
  }

  @override
  String get roundsUnit => 'rounds';

  @override
  String get youreIn => 'You\'re in';

  @override
  String get swap => 'Swap';

  @override
  String get revealing => 'Revealing...';

  @override
  String get yours => 'Yours';

  @override
  String get couldNotOpenLink => 'Could not open this link.';

  @override
  String get you => 'You';

  @override
  String get advancedSettings => 'Advanced settings';

  @override
  String get advancedSettingsBody => 'Relay, TURN and self-hosting.';

  @override
  String get modeMakeItMeme => 'Make It Meme';

  @override
  String get modeMakeItMemeBlurb => 'Make a meme from a friend\'s photo.';

  @override
  String get paceMemeSubtitle => 'How long does everyone get to build a meme?';

  @override
  String get paceFastMeme => 'A quick meme.';

  @override
  String get paceNormalMeme => 'Time to build the joke.';

  @override
  String get paceSlowMeme => 'No rush, make it good.';

  @override
  String get memeVaultTitle => 'Your photos.';

  @override
  String get memeVaultBody =>
      'Reroll the whole set if something should not be in the game.';

  @override
  String get memeVaultOnly => 'Only these photos enter the game.';

  @override
  String get memeVaultReady => 'Ready';

  @override
  String get memeVaultReroll => 'Reroll all';

  @override
  String get memeWritingLabel => 'Build the meme';

  @override
  String get memeRoundSwaps => 'Round swaps';

  @override
  String get memeTemplate => 'Template';

  @override
  String get memeTemplateClassic => 'Classic';

  @override
  String get memeTemplatePov => 'POV';

  @override
  String get memeTemplateBreaking => 'Breaking';

  @override
  String get memeTemplateLive => 'Live';

  @override
  String get memeTemplatePoster => 'Poster';

  @override
  String get memeTemplateSnap => 'Snap bar';

  @override
  String get memeTemplateSplit => 'Split';

  @override
  String get memeTopLine => 'Top line';

  @override
  String get memeBottomLine => 'Bottom line';

  @override
  String get memeHeader => 'Header';

  @override
  String get memeHeadline => 'Headline';

  @override
  String get memeReaction => 'Reaction';

  @override
  String get memeTitle => 'Title';

  @override
  String get memeSubtitle => 'Subtitle';

  @override
  String get memeBarText => 'Bar text';

  @override
  String get memeTopPanel => 'Top panel';

  @override
  String get memeBottomPanel => 'Bottom label';

  @override
  String get memeWritePrompt => 'Make the joke.';

  @override
  String get memeSend => 'Send meme';

  @override
  String get memeSentWaiting => 'Meme sent. Waiting for the others.';

  @override
  String get memeSwapPhoto => 'Swap photo';

  @override
  String memeSwapsLeft(int count) {
    return '$count left';
  }

  @override
  String get memeSwapsRoundWide =>
      '5 swaps every round. Swapped photos go back into the pool.';

  @override
  String get memeVoteTitle => 'Vote on this meme.';

  @override
  String get memeVoteSubtitle =>
      'Upvote, Meh or Downvote. You cannot vote for your own meme.';

  @override
  String get memeUpvote => 'Upvote';

  @override
  String get memeMeh => 'Meh';

  @override
  String get memeDownvote => 'Downvote';

  @override
  String get memeAnonymous => 'Anonymous until the reveal';

  @override
  String get memeYourMeme => 'Your meme';

  @override
  String get memeVoteLocked => 'Vote locked.';

  @override
  String get memeTapToVote => 'Tap one to vote.';

  @override
  String get memeRoundWinner => 'Round winner';

  @override
  String get memeCreatorPoints => 'Creator points';

  @override
  String get memeTopMemes => 'Top 3 memes';

  @override
  String get memeDownload => 'Save meme';

  @override
  String get memeSaved => 'Meme saved.';

  @override
  String get memeSaveFailed => 'Could not save the meme.';

  @override
  String memePhotoFrom(Object name) {
    return 'Photo from $name';
  }

  @override
  String memePoints(int score) {
    return '$score pts';
  }

  @override
  String get memeVotesUp => 'Upvotes';

  @override
  String get memeVotesMeh => 'Meh';

  @override
  String get memeVotesDown => 'Down';

  @override
  String get memeWriteSomething => 'Write something first.';

  @override
  String get music => 'Music';

  @override
  String get musicBody => 'Party loop for the lobby and rounds';

  @override
  String get soundEffects => 'Sound effects';

  @override
  String get soundEffectsBody => 'Buttons, votes and reveals';

  @override
  String get memeHaptics => 'Haptics';

  @override
  String get memeHapticsBody => 'A tap when a vote lands';

  @override
  String get photoLoading => 'Loading photo...';

  @override
  String roundBadge(int current, int total) {
    return 'ROUND $current/$total';
  }

  @override
  String waitingForVotes(int voted, int eligible) {
    return 'Waiting for votes: $voted/$eligible voted';
  }

  @override
  String get endVoting => 'End voting / Skip AFK';

  @override
  String get votesAreIn => 'Votes are in!';

  @override
  String get countingVotes => 'Counting the votes...';

  @override
  String get nextRound => 'Next Round';

  @override
  String get waitingForHostToContinue => 'Waiting for host to continue...';

  @override
  String get winningMemeTitle => 'Winning meme of the match';

  @override
  String memeVoteTally(int up, int meh, int down) {
    return '$up up · $meh meh · $down down';
  }

  @override
  String get selfieStickerTitle => 'Your sticker';

  @override
  String get selfieStickerBody => 'Snap a quick selfie or pick a cartoon face.';

  @override
  String get playerVoted => 'Voted';

  @override
  String get pickDecade => 'Pick a decade';

  @override
  String get pickYear => 'Pick a year';

  @override
  String get pickMonth => 'Pick a month';

  @override
  String get actualDate => 'Actual date';

  @override
  String get yourGuess => 'Your guess';

  @override
  String averageMiss(String distance) {
    return 'Average miss: $distance';
  }

  @override
  String get ownerLabel => 'OWNER';

  @override
  String get breakingNews => 'BREAKING NEWS';

  @override
  String get liveBadge => '● LIVE';

  @override
  String get gameFeel => 'Game feel';

  @override
  String get finalTable => 'Final table';

  @override
  String get memeNoMemes => 'No memes this round.';

  @override
  String get partyPassTitle => 'WhoTook Party Pass';

  @override
  String get partyPassSubtitle => 'One payment. Every party feature, forever.';

  @override
  String get partyPassPerkRelayTitle => 'Play Anywhere';

  @override
  String get partyPassPerkRelayBody =>
      'Friends on mobile data or another Wi-Fi join through our encrypted relay. Same Wi-Fi is always free. The relay has a daily limit.';

  @override
  String get partyPassPerkSoundboardTitle => 'Live soundboard';

  @override
  String get partyPassPerkSoundboardBody =>
      'Drop Airhorn, Vine Boom and more during rounds. Everyone in the room hears it.';

  @override
  String get partyPassPerkThemesTitle => 'Shared room themes';

  @override
  String get partyPassPerkThemesBody =>
      'Pick a premium theme and every friend\'s phone switches with you for the whole match.';

  @override
  String partyPassUnlockButton(String price) {
    return 'Unlock Forever, $price';
  }

  @override
  String get partyPassRestore => 'Restore purchases';

  @override
  String get partyPassRestoreHint =>
      'Already bought it? Restore it on this device.';

  @override
  String get partyPassActiveBadge => 'Party Pass Active';

  @override
  String get partyPassActiveBody =>
      'Play Anywhere, the soundboard and shared themes are unlocked on this device.';

  @override
  String partyPassFairUse(int remaining, int limit) {
    return '$remaining of $limit relay matches left today';
  }

  @override
  String get partyPassStoreUnavailable =>
      'The store is not available in this build. Install WhoTook from the App Store or Google Play to buy or restore the Party Pass.';

  @override
  String get partyPassStoreButton => 'Get the store version';

  @override
  String get partyPassPaddleUnavailable =>
      'Online checkout is unavailable right now. You can still enter a license key.';

  @override
  String get partyPassLicenseButton => 'I have a license key';

  @override
  String get partyPassLicenseTitle => 'Enter your Party Pass license';

  @override
  String get partyPassLicenseHint =>
      'WT-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX';

  @override
  String get partyPassLicenseApply => 'Unlock Party Pass';

  @override
  String get partyPassRestoreHintPaddle =>
      'Already bought it? Restore the purchase or enter the license key.';

  @override
  String get partyPassCustomTurn => 'Use your own TURN server';

  @override
  String get partyPassPurchasePending => 'Waiting for the purchase to confirm…';

  @override
  String get partyPassErrorCanceled =>
      'Purchase canceled. Nothing was charged.';

  @override
  String get partyPassErrorUnavailable =>
      'The store is not available right now. Try again in a moment.';

  @override
  String get partyPassErrorProduct =>
      'The Party Pass product is not available in this store yet.';

  @override
  String get partyPassErrorRestoreEmpty =>
      'No previous Party Pass purchase was found on this account.';

  @override
  String get partyPassErrorRevoked =>
      'This Party Pass is no longer valid. Restore purchases, or contact support if you think this is a mistake.';

  @override
  String get partyPassErrorGeneric =>
      'Something went wrong. Try again, or restore purchases.';

  @override
  String get partyPassErrorInvalidLicense =>
      'That license key is not valid. Check the key and try again.';

  @override
  String get partyPassErrorLicenseMissing =>
      'The purchase completed, but the license was not returned. Restore the purchase or contact support.';

  @override
  String get partyPassErrorPurchaseExpired =>
      'This checkout expired. Start a new purchase.';

  @override
  String get partyPassErrorPurchaseNotFound =>
      'No pending purchase was found. Start a new purchase.';

  @override
  String get partyPassErrorRateLimited =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get partyPassErrorCheckoutUnavailable =>
      'Checkout is not available right now. Try again later.';

  @override
  String get partyPassErrorCheckoutOpenFailed =>
      'The checkout page could not open. Try again, or enter your license key.';

  @override
  String get partyPassErrorNetwork =>
      'Could not reach the purchase service. Check your connection and try again.';

  @override
  String get partyPassRelayError =>
      'The relay could not verify this purchase right now. Direct play still works.';

  @override
  String get partyPassTerms => 'Terms';

  @override
  String get partyPassPrivacy => 'Privacy';

  @override
  String partyPassLobbyButton(String price) {
    return 'Party Pass ($price)';
  }

  @override
  String get partyPassLobbyActive => 'Party Pass Active';

  @override
  String get partyPassLoading => 'Checking your pass…';

  @override
  String get roomThemePickerTitle => 'Room theme';

  @override
  String get roomThemePickerBody =>
      'The theme applies to every phone in this lobby for the whole match.';

  @override
  String get roomThemeClassicParty => 'Classic Party';

  @override
  String get roomThemeMidnightArcade => 'Midnight Arcade';

  @override
  String get roomThemeCyberNeon => 'Cyber Neon';

  @override
  String get roomThemeRetroPolaroid => 'Retro Polaroid 90s';

  @override
  String get roomThemePubKroeg => 'Pub / Kroeg Mode';

  @override
  String get roomThemePremium => 'Party Pass';

  @override
  String get roomThemeSelected => 'Selected';

  @override
  String get roomThemeLocked => 'Unlock the Party Pass to share this theme';

  @override
  String get lobbyThemeLabel => 'Theme';

  @override
  String get lobbySoundboardLabel => 'Soundboard';

  @override
  String get lobbyRelayLabel => 'Relay';

  @override
  String get lobbySoundboardOn => 'Ready';

  @override
  String get lobbySoundboardOff => 'Optional';

  @override
  String get relayStatusLocal => 'Same Wi-Fi';

  @override
  String get relayStatusDirect => 'Direct P2P';

  @override
  String get relayStatusRelay => 'Online relay';

  @override
  String get relayStatusCustom => 'Custom TURN';

  @override
  String get relayStatusOffline => 'Offline mode';

  @override
  String get soundboardTitle => 'Soundboard';

  @override
  String get soundboardHint => 'Tap a sound. Everyone hears it.';

  @override
  String get soundboardCollapse => 'Hide soundboard';

  @override
  String get soundboardExpand => 'Show soundboard';

  @override
  String soundboardCooldown(int seconds) {
    return 'Wait ${seconds}s';
  }

  @override
  String get soundboardLocked =>
      'The live soundboard is part of the Party Pass.';

  @override
  String get soundVineBoom => 'Vine Boom';

  @override
  String get soundAirhorn => 'Airhorn';

  @override
  String get soundCrickets => 'Crickets';

  @override
  String get soundSadTrombone => 'Sad Trombone';

  @override
  String get soundDrumroll => 'Drumroll';

  @override
  String get soundLaughTrack => 'Laugh Track';

  @override
  String soundPlayedToast(String name, String sound) {
    return '$name played $sound';
  }

  @override
  String get firewallTitle => 'Could not connect directly';

  @override
  String get firewallBody => 'Pick how you want to join this room:';

  @override
  String get firewallFreeBadge => 'FREE';

  @override
  String get firewallWifiCardTitle => 'Same Wi-Fi or hotspot';

  @override
  String get firewallWifiCardBody =>
      'Join the same Wi-Fi or a friend\'s hotspot, then tap Try again.';

  @override
  String get firewallWifiAction => 'Try again';

  @override
  String get firewallOptionalBadge => 'OPTIONAL';

  @override
  String get firewallPassCardTitle => 'Play from anywhere';

  @override
  String get firewallPassCardBody =>
      'On mobile data or another Wi-Fi? Party Pass lets you join online.';

  @override
  String get firewallUnlockAction => 'Get Party Pass';

  @override
  String get firewallRelayDownTitle => 'Could not reach the relay';

  @override
  String get firewallRelayDownBody =>
      'Your Party Pass is active, but the server did not respond. Check your internet and try again, or use the same Wi-Fi.';

  @override
  String get firewallRetryAction => 'Try again';

  @override
  String get firewallUseWifiAction => 'Use same Wi-Fi';

  @override
  String get settingsPartyPassTitle => 'WhoTook Party Pass';

  @override
  String get settingsPartyPassActive => 'Active on this device';

  @override
  String get settingsPartyPassInactive =>
      'Play Anywhere, soundboard and shared themes';

  @override
  String get errorRelayUnavailable =>
      'The relay is unavailable right now. Direct play still works.';

  @override
  String get roomThemeFree => 'Free for everyone';

  @override
  String get roomThemePreviewHint =>
      'Tap a theme to preview it live on the lobby.';

  @override
  String roomThemePreviewing(String theme) {
    return 'Previewing \"$theme\"';
  }

  @override
  String get roomThemeApply => 'Apply Theme to Room';

  @override
  String roomThemeUnlockPass(String price) {
    return 'Unlock Party Pass ($price) to use in match';
  }

  @override
  String get roomThemeRevert => 'Revert';

  @override
  String get roomThemeApplied => 'Theme applied to the room';

  @override
  String get firewallQuotaTitle => 'Daily online limit reached';

  @override
  String get firewallQuotaBody =>
      'Your daily Party Pass relay limit is used up. Play for free on the same Wi-Fi or hotspot, or try again later.';

  @override
  String get firewallVerificationTitle => 'Could not verify Party Pass';

  @override
  String get firewallVerificationBody =>
      'Restore your purchase in the Party Pass menu, or join on the same Wi-Fi for free.';

  @override
  String firewallQuotaReset(String time) {
    return 'Next allowance: $time';
  }

  @override
  String get firewallBusyTitle => 'Server is busy';

  @override
  String get firewallBusyBody =>
      'Too many connection attempts from this network. Wait a moment and try again, or use the same Wi-Fi.';

  @override
  String firewallBusyReset(String time) {
    return 'Try again after $time';
  }

  @override
  String get firewallRetryNow => 'Retry now';

  @override
  String get errorHostStarting =>
      'The host is still opening the room. Try again in a moment.';

  @override
  String get errorInviteExpired =>
      'This invite has expired. Ask the host for a new QR code.';

  @override
  String get roomThemePreviewBadge => 'PREVIEW';

  @override
  String get gamePhoto => 'Game photo';

  @override
  String zoomPotential(int points) {
    return '+$points pts';
  }

  @override
  String zoomLockedIn(String scale) {
    return 'Locked in at $scale!';
  }

  @override
  String get zoomWrongLocked => 'Wrong! Locked out';

  @override
  String zoomEagleEye(String name, String scale) {
    return 'Eagle Eye: $name at $scale!';
  }

  @override
  String get zoomNoEagleEye => 'No eagle eyes this round.';

  @override
  String get zoomFullPhoto => 'The full photo';

  @override
  String get sabotageDrawTitle => 'Sabotage the photo';

  @override
  String sabotageDrawHint(String name) {
    return 'Draw on $name\'s photo.';
  }

  @override
  String get sabotageDrawFirst => 'Draw something first.';

  @override
  String get sabotagePreparing => 'Getting your photo...';

  @override
  String get sabotageUndo => 'Undo';

  @override
  String get sabotageColor1 => 'Black';

  @override
  String get sabotageColor2 => 'White';

  @override
  String get sabotageColor3 => 'Red';

  @override
  String get sabotageColor4 => 'Yellow';

  @override
  String get sabotageColor5 => 'Green';

  @override
  String get sabotageClear => 'Clear';

  @override
  String get sabotageSend => 'Send sabotage';

  @override
  String get sabotageSent => 'Sabotage sent. Waiting for the others.';

  @override
  String get sabotageVoteTitle => 'Which sabotage wins?';

  @override
  String sabotageWaitingVotes(int current, int total) {
    return 'Waiting for votes: $current/$total';
  }

  @override
  String get sabotageNoSubmissions => 'No sabotages this round.';

  @override
  String get sabotageRevealTitle => 'The sabotage revealed';

  @override
  String get topCreations => 'Top 3 memes & sabotages';

  @override
  String get winningSabotage => 'WINNING SABOTAGE';

  @override
  String get sabotageSave => 'Save sabotage';

  @override
  String get sabotageColor6 => 'Blue';

  @override
  String get sabotageColor7 => 'Pink';

  @override
  String get sabotageColor8 => 'Orange';

  @override
  String get crowdFavorite => 'Crowd favorite';

  @override
  String awardUpvotes(int count) {
    return '$count upvotes';
  }

  @override
  String get sabotageBrushSize => 'Brush size';

  @override
  String get sabotageStickers => 'Stickers';

  @override
  String get sabotageStickerEyes => 'Eyes';

  @override
  String get sabotageStickerMustache => 'Mustache';

  @override
  String get sabotageStickerCrown => 'Crown';

  @override
  String get sabotageStickerShades => 'Shades';

  @override
  String get sabotageStickerCensor => 'Censor';

  @override
  String get sabotageStickerHeart => 'Heart';

  @override
  String get sabotageHoldToCompare => 'Hold photo to compare original';

  @override
  String get sabotagePrompt1 => 'Turn this photo into a cringe dating profile';

  @override
  String get sabotagePrompt2 =>
      'Expose their secret inner thoughts with a speech bubble';

  @override
  String get sabotagePrompt3 => 'Headline for a tabloid gossip magazine';

  @override
  String get sabotagePrompt4 => 'Secret undercover villain disguise';

  @override
  String get sabotagePrompt5 => 'Point out the biggest red flag in this photo';

  @override
  String get sabotagePrompt6 => 'Caught doing something wildly illegal';

  @override
  String get sabotagePrompt7 => 'Breaking news disaster happening right here';

  @override
  String get sabotagePrompt8 => 'Ruin the vibe with chaos, emojis and text';

  @override
  String get standingsLabel => 'Final standings';

  @override
  String get finalRoundDoubleBadge => '2X FINAL ROUND';

  @override
  String get memeYourOwn => 'Your own sabotage. Waiting for votes.';

  @override
  String get partyPassUnlockNoPrice => 'Unlock Forever';

  @override
  String waitingPlayersNextGame(int count) {
    return '$count waiting for the next game';
  }

  @override
  String get roomSafetyMenu => 'Safety and options';

  @override
  String get reportContentOrPlayer => 'Report content or player';

  @override
  String get blockAPlayer => 'Block a player';

  @override
  String blockPlayerNamed(String name) {
    return 'Block $name';
  }

  @override
  String unblockPlayerNamed(String name) {
    return 'Unblock $name';
  }

  @override
  String get unblockPlayer => 'Unblock';

  @override
  String get blockedBadge => 'Blocked';

  @override
  String get blockedPlayersTitle => 'Blocked players';

  @override
  String blockedPlayersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count blocked',
      one: '1 blocked',
      zero: 'None blocked',
    );
    return '$_temp0';
  }

  @override
  String get noBlockedPlayersTitle => 'No blocked players';

  @override
  String get noBlockedPlayersBody =>
      'Players you block are hidden immediately from photos, memes and avatars on this device.';

  @override
  String get contentHiddenBlocked => 'Hidden from a blocked or reported player';

  @override
  String get reportTargetLabel => 'What are you reporting?';

  @override
  String get reportTargetCurrentPhoto => 'Current photo or creation';

  @override
  String get reportTargetGeneral => 'General safety or abuse issue';

  @override
  String get reportReasonLabel => 'Reason';

  @override
  String get safetyReasonInappropriate => 'Inappropriate or explicit';

  @override
  String get safetyReasonHarassment => 'Harassment or bullying';

  @override
  String get safetyReasonHateSpeech => 'Hate speech or discrimination';

  @override
  String get safetyReasonNonConsensual => 'Shared without consent';

  @override
  String get safetyReasonOther => 'Other rule violation';

  @override
  String get reportDetailsHint => 'Optional details (max 500 characters)';

  @override
  String get hideAndBlockToggle => 'Hide content and block player now';

  @override
  String get removeFromRoomToggle => 'Also remove player from this room';

  @override
  String get submitReport => 'Send report';

  @override
  String get reportSubmittedTitle => 'Report received';

  @override
  String get reportSubmittedBody =>
      'Any selected content is hidden on your device now. We review safety reports within 24 hours.';

  @override
  String openSupportEmail(String email) {
    return 'Email support ($email)';
  }

  @override
  String get sabotageStickerClownNose => 'Clown nose';

  @override
  String get sabotageStickerDevilHorns => 'Devil horns';

  @override
  String get sabotageStickerHalo => 'Halo';

  @override
  String get sabotageStickerPartyHat => 'Party hat';

  @override
  String get sabotageStickerSmaller => 'Smaller';

  @override
  String get sabotageStickerLarger => 'Larger';

  @override
  String get sabotageStickerDelete => 'Remove sticker';

  @override
  String get partyPassLobbyOptionalTitle =>
      'Optional: Play online & soundboard';

  @override
  String get partyPassLobbyOptionalBody =>
      'Same Wi-Fi or hotspot is always free.';

  @override
  String get onboardingOfflineTitle => 'Play anywhere, even completely offline';

  @override
  String get onboardingOfflineBody =>
      'On a plane, in the mountains, or on vacation with zero 4G or Wi-Fi? You only need the phones in the room.';

  @override
  String get onboardingHotspotTitle => 'Hotspot trick, no internet needed';

  @override
  String get onboardingHotspotBody =>
      'One person simply turns on a personal hotspot without mobile data or Wi-Fi. Everyone connects to it so the phones talk directly to each other.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingPrivacyTitle => '100% open-source & private';

  @override
  String get onboardingPrivacyDirectTitle => 'Phone-to-phone, zero servers';

  @override
  String get onboardingPrivacyDirectBody =>
      'On the same Wi-Fi or hotspot, photos and choices travel straight between players\' phones and nowhere else.';

  @override
  String get onboardingPrivacyNoDataTitle => 'No data or photos collected';

  @override
  String get onboardingPrivacyNoDataBody =>
      'No accounts, no tracking, and zero photos stored online. Even online games use direct P2P with only brief signaling.';

  @override
  String get onboardingPrivacyOpenSourceTitle => 'Fully open-source';

  @override
  String get onboardingPrivacyOpenSourceBody =>
      'Anyone can inspect the entire app code on GitHub to verify how it works.';

  @override
  String get onboardingViewSource => 'View source on GitHub';

  @override
  String get hostMigratingTitle => 'Handing over host...';

  @override
  String hostMigratingBody(int seconds) {
    return 'Original host is gone. Joining the new host (${seconds}s left).';
  }

  @override
  String get hostMigratedSelfNotice =>
      'Original host left, so you are the host now. All scores were kept.';

  @override
  String hostMigratedNotice(String name) {
    return '$name is the host now. All scores were kept.';
  }

  @override
  String get roundStandingsTitle => 'Standings';

  @override
  String waitingOnPlayers(String names) {
    return 'Waiting on: $names';
  }

  @override
  String revealCorrectCount(int correct, int total) {
    return '$correct of $total guessed right';
  }

  @override
  String get countdownHintZoomOut => 'Guess early while the photo zooms out';

  @override
  String get countdownHintMakeItMeme => 'Write the funniest meme for the photo';

  @override
  String get countdownHintPhotoSabotage =>
      'Sabotage the photo with text, emojis and markers';

  @override
  String get countdownHintCaptionThis =>
      'Write the funniest caption for the photo';

  @override
  String get countdownHintTimeTraveler =>
      'Guess the month and year this photo was taken';

  @override
  String get templateDating => 'Dating';

  @override
  String get memeDatingTopLabel => 'Opening line / Name';

  @override
  String get memeDatingBottomLabel => 'Bio / Tagline';

  @override
  String get sabotageAddTextOrEmoji => 'Text / Emoji';

  @override
  String get sabotageAddTextTitle => 'Add speech bubble or emoji';

  @override
  String get sabotageAddTextHint => 'Type a funny line or pick any emoji...';

  @override
  String get sabotageStickerCustomText => 'Speech bubble';

  @override
  String get sabotageStickerEmoji => 'Emoji';

  @override
  String get resumeHostedRoom => 'Previous hosted room';

  @override
  String get resumeRoom => 'Resume';

  @override
  String get youTag => 'You';

  @override
  String get datingDistance => '2 km away';

  @override
  String get modeCaptionMatch => 'Caption Match';

  @override
  String get modeCaptionMatchBlurb => 'Pick the funniest photo for the prompt.';

  @override
  String get countdownHintCaptionMatch =>
      'Pick the best photo from your hand for the prompt';

  @override
  String get paceCaptionMatchSubtitle => 'Pick the best match from 4 photos.';

  @override
  String get paceFastCaptionMatch => 'Instant instinct.';

  @override
  String get paceNormalCaptionMatch => 'Enough time to zoom and compare.';

  @override
  String get paceSlowCaptionMatch => 'Examine every pixel.';

  @override
  String get captionMatchSplash1 => 'Which photo fits best?';

  @override
  String get captionMatchSplash2 => 'Find the perfect match!';

  @override
  String get captionMatchSplash3 => 'Caption Match time!';

  @override
  String get captionMatchBadge => 'CAPTION';

  @override
  String get captionMatchLockIn => 'Lock in photo';

  @override
  String captionMatchWaitingCount(int done, int total) {
    return 'Waiting for players: $done/$total';
  }

  @override
  String get captionMatchSubmitted =>
      'Photo locked in! Waiting for the rest...';

  @override
  String get captionMatchPreparing => 'Dealing 4 secret photos to your hand...';

  @override
  String get captionMatchZoomTooltip => 'Zoom photo';

  @override
  String get winningCaptionMatchTitle => 'BEST MATCH';

  @override
  String get captionMatchSave => 'Save combo';

  @override
  String get captionMatchVoteSubtitle => 'Upvote, Meh or Downvote each match.';

  @override
  String mixedPartyCountBlurb(int count) {
    return '$count games shuffled';
  }

  @override
  String customizeMixedModes(int selected, int total) {
    return 'Customize ($selected/$total)';
  }

  @override
  String get mixedModesSheetTitle => 'Customize Mixed Party';

  @override
  String get mixedModesSheetSubtitle =>
      'Choose which modes join the shuffle (minimum 2).';

  @override
  String get modeNewBadge => 'NEW';

  @override
  String get captionSpiceLabel => 'Caption vibe';

  @override
  String get captionSpiceHint => 'Pick how bold the Caption Match prompts get.';

  @override
  String get captionSpiceFamily => 'Family';

  @override
  String get captionSpiceFamilyBlurb => 'Clean & safe';

  @override
  String get captionSpiceParty => 'Party';

  @override
  String get captionSpicePartyBlurb => 'Wild & chaotic';

  @override
  String get captionSpiceSpicy => '18+';

  @override
  String get captionSpiceSpicyBlurb => 'Bold & cheeky';

  @override
  String get captionMatchSwapHand => 'New 4 photos';

  @override
  String get captionMatchPrompt0 =>
      'POV: you accidentally sent this to the family group chat';

  @override
  String get captionMatchPrompt1 => 'My last brain cell trying to concentrate';

  @override
  String get captionMatchPrompt2 =>
      'The real reason I showed up ten minutes late';

  @override
  String get captionMatchPrompt3 =>
      'When someone says: \'just act totally normal\'';

  @override
  String get captionMatchPrompt4 => 'My LinkedIn photo vs. how I actually look';

  @override
  String get captionMatchPrompt5 =>
      'Expectation vs. reality of my holiday deal';

  @override
  String get captionMatchPrompt6 =>
      'Live footage from inside my head during a quiz';

  @override
  String get captionMatchPrompt7 =>
      'Me acting surprised when old gossip comes up';

  @override
  String get captionMatchPrompt8 =>
      'When someone snaps a photo before you are ready';

  @override
  String get captionMatchPrompt9 =>
      'Me pretending to listen while completely zoned out';

  @override
  String get captionMatchPrompt10 => 'How my diet is going after two days';

  @override
  String get captionMatchPrompt11 => 'My energy level every Monday at 09:00';

  @override
  String get captionMatchPrompt12 =>
      'Me waiting at the window for food delivery';

  @override
  String get captionMatchPrompt13 =>
      'When a friend says \'trust me, I know a shortcut\'';

  @override
  String get captionMatchPrompt14 => 'My bank account right after paying rent';

  @override
  String get captionMatchPrompt15 =>
      'The photo my friends print on my birthday card';

  @override
  String get captionMatchPrompt16 =>
      'How I mentally leave every boring meeting';

  @override
  String get captionMatchPrompt17 =>
      'POV: you spot someone you know at the supermarket';

  @override
  String get captionMatchPrompt18 =>
      'When you open the front camera by accident';

  @override
  String get captionMatchPrompt19 => 'This requires zero further explanation';

  @override
  String get captionMatchPrompt20 => 'Me telling myself just one more episode';

  @override
  String get captionMatchPrompt21 =>
      'How my posture looks after six hours on the sofa';

  @override
  String get captionMatchPrompt22 =>
      'Me trying to find my phone while holding it';

  @override
  String get captionMatchPrompt23 =>
      'What my alarm clock has to look at every morning';

  @override
  String get captionMatchPrompt24 =>
      'Me checking who took the last slice of pizza';

  @override
  String get captionMatchPrompt25 =>
      'When the Wi-Fi drops right before winning';

  @override
  String get captionMatchPrompt26 => 'The calm right before a terrible idea';

  @override
  String get captionMatchPrompt27 =>
      'POV: you dropped your phone straight onto your nose';

  @override
  String get captionMatchPrompt28 => 'My weekend summed up in a single picture';

  @override
  String get captionMatchPrompt29 =>
      'How I look when someone says \'smile naturally\'';

  @override
  String get captionMatchPrompt30 =>
      'The photo I definitely did not give permission for';

  @override
  String get captionMatchPrompt31 =>
      'Top 10 moments captured one second before chaos';

  @override
  String get captionMatchPrompt32 =>
      'Frame this masterpiece and hang it in a museum';

  @override
  String get captionMatchPrompt33 =>
      'What the webcam witness sees while I type';

  @override
  String get captionMatchPrompt34 =>
      'Proof that aliens skipped our neighborhood';

  @override
  String get captionMatchPrompt35 =>
      'What happens after \'let us grab just one quick drink\'';

  @override
  String get captionMatchPrompt36 =>
      'My Uber driver after this exact trip: 1 star';

  @override
  String get captionMatchPrompt37 =>
      'POV: you open your camera roll on Sunday morning';

  @override
  String get captionMatchPrompt38 =>
      'Why nobody trusts me with the auxiliary cable anymore';

  @override
  String get captionMatchPrompt39 =>
      'My biggest red flag captured in high definition';

  @override
  String get captionMatchPrompt40 =>
      'The last thing my ex saw before getting blocked';

  @override
  String get captionMatchPrompt41 =>
      'What I text at 2 AM vs. what I regret at 10 AM';

  @override
  String get captionMatchPrompt42 =>
      'This belongs in the court case against me';

  @override
  String get captionMatchPrompt43 =>
      'How our polite dinner ended at 4 in the morning';

  @override
  String get captionMatchPrompt44 =>
      'POV: your friends found your finsta account';

  @override
  String get captionMatchPrompt45 =>
      'The vibe when someone says \'shots are on me\'';

  @override
  String get captionMatchPrompt46 =>
      'My guardian angel giving up on me right here';

  @override
  String get captionMatchPrompt47 =>
      'Why my name is whispered in the quiet group chat';

  @override
  String get captionMatchPrompt48 =>
      'Me trying to act sober in front of security';

  @override
  String get captionMatchPrompt49 =>
      'The exact face I make when someone pays a round';

  @override
  String get captionMatchPrompt50 =>
      'What the dating app algorithm refuses to show you';

  @override
  String get captionMatchPrompt51 =>
      'Zero survival instincts, pure main-character delusion';

  @override
  String get captionMatchPrompt52 =>
      'Album cover for the most questionable year of my life';

  @override
  String get captionMatchPrompt53 =>
      'The moment you realize it was sent to \'All Contacts\'';

  @override
  String get captionMatchPrompt54 =>
      'How I explain my Saturday night to human resources';

  @override
  String get captionMatchPrompt55 =>
      'Me ignoring every single warning label in life';

  @override
  String get captionMatchPrompt56 =>
      'POV: the bartender takes away your water glass';

  @override
  String get captionMatchPrompt57 =>
      'The reason we are no longer welcome at that karaoke bar';

  @override
  String get captionMatchPrompt58 =>
      'My dating profile headline if I stopped lying';

  @override
  String get captionMatchPrompt59 =>
      'When someone asks \'so what did you two do last night?\'';

  @override
  String get captionMatchPrompt60 => 'This photo radiates bad life choices';

  @override
  String get captionMatchPrompt61 =>
      'Me trying to read the bill after bottomless brunch';

  @override
  String get captionMatchPrompt62 =>
      'What \'going home early\' actually looked like';

  @override
  String get captionMatchPrompt63 => 'POV: your screen time report goes public';

  @override
  String get captionMatchPrompt64 =>
      'The look of someone who definitely did not stop at two';

  @override
  String get captionMatchPrompt65 =>
      'Why my neighbors silently judge my Sunday mornings';

  @override
  String get captionMatchPrompt66 =>
      'Me defending a friend who is completely in the wrong';

  @override
  String get captionMatchPrompt67 =>
      'When the party lights turn on and reality hits';

  @override
  String get captionMatchPrompt68 =>
      'True definition of zero shame and questionable pride';

  @override
  String get captionMatchPrompt69 => 'Here is my official alibi, your honor';

  @override
  String get captionMatchPrompt70 =>
      'POV: walking home at 7 AM in last night\'s outfit';

  @override
  String get captionMatchPrompt71 =>
      'What my partner sees at the worst possible angle';

  @override
  String get captionMatchPrompt72 =>
      'The vibe that got me ghosted before dessert';

  @override
  String get captionMatchPrompt73 =>
      'My honest reaction to \'come over, nobody is home\'';

  @override
  String get captionMatchPrompt74 =>
      'Proof my browser history should stay encrypted forever';

  @override
  String get captionMatchPrompt75 =>
      'When you accidentally swipe right on your own friend';

  @override
  String get captionMatchPrompt76 =>
      'The energy I bring after three tequila shots and no dinner';

  @override
  String get captionMatchPrompt77 =>
      'POV: checking who stayed over before brushing your teeth';

  @override
  String get captionMatchPrompt78 =>
      'This picture alone would shock my therapist';

  @override
  String get captionMatchPrompt79 =>
      'When someone says \'I usually do not do this\'';

  @override
  String get captionMatchPrompt80 =>
      'My toxic trait summed up as a visual warning';

  @override
  String get captionMatchPrompt81 =>
      'What \'we just cuddled and talked\' actually looked like';

  @override
  String get captionMatchPrompt82 =>
      'The look right before making an unforgivable booty call';

  @override
  String get captionMatchPrompt83 =>
      'Why my dating profile gets reported for chaos';

  @override
  String get captionMatchPrompt84 =>
      'POV: you find your match\'s real height in person';

  @override
  String get captionMatchPrompt85 =>
      'Me regretting every spicy text from 3:14 AM';

  @override
  String get captionMatchPrompt86 =>
      'What happens when the hotel key stops working at midnight';

  @override
  String get captionMatchPrompt87 => 'Instant turn-off caught on camera';

  @override
  String get captionMatchPrompt88 =>
      'The photo I definitely cropped my ex out of';

  @override
  String get captionMatchPrompt89 =>
      'When \'Netflix and chill\' actually includes zero Netflix';

  @override
  String get captionMatchPrompt90 =>
      'My last ounce of dignity quietly leaving the chat';

  @override
  String get captionMatchPrompt91 =>
      'POV: hearing footsteps while sneaking out early';

  @override
  String get captionMatchPrompt92 =>
      'Why I only date people who do not know my backstory';

  @override
  String get captionMatchPrompt93 =>
      'Me reading a thirsty DM twice just to be sure';

  @override
  String get captionMatchPrompt94 =>
      'The exact mood after bad flirting still somehow worked';

  @override
  String get captionMatchPrompt95 => 'Warning: zero morals left after midnight';

  @override
  String get captionMatchPrompt96 =>
      'When your situationship asks \'what are we?\'';

  @override
  String get captionMatchPrompt97 =>
      'This image smells like cheap perfume and bad decisions';

  @override
  String get captionMatchPrompt98 =>
      'POV: unlocking the hidden album by mistake';

  @override
  String get captionMatchPrompt99 =>
      'What my camera roll looks like to a detective';

  @override
  String get captionMatchPrompt100 =>
      'Me pretending that was totally part of the foreplay';

  @override
  String get captionMatchPrompt101 =>
      'The look you give across a crowded bar at last call';

  @override
  String get captionMatchPrompt102 =>
      'Proof that my type is strictly red flags';

  @override
  String get captionMatchPrompt103 =>
      'When the Uber arrives right in the middle of drama';

  @override
  String get captionMatchPrompt104 => 'If my wildest secret had a cover photo';

  @override
  String get roomThemeClassicPartyBlurb => 'Warm & playful';

  @override
  String get roomThemeMidnightArcadeBlurb => 'Dark & cyan glow';

  @override
  String get roomThemeCyberNeonBlurb => 'Hot pink & violet';

  @override
  String get roomThemeRetroPolaroidBlurb => 'Cream & vintage film';

  @override
  String get roomThemePubKroegBlurb => 'Amber & pub glow';

  @override
  String get roomThemeInspectFull => 'Full screen';

  @override
  String get roomThemeShowList => 'Show themes';

  @override
  String get soundboardPreviewHint =>
      'Preview mode: tap a pad to hear it locally. With Party Pass everyone hears it live.';

  @override
  String get soundboardPreviewBadge => 'PREVIEW';

  @override
  String get soundboardLobbyTitle => 'Live Soundboard';

  @override
  String soundboardUnlockButton(String price) {
    return 'Unlock with Party Pass ($price)';
  }
}
