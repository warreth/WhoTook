// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get language => 'Taal';

  @override
  String get languageSystem => 'Zelfde als toestel';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageDutch => 'Nederlands';

  @override
  String get cancel => 'Annuleren';

  @override
  String get continueLabel => 'Doorgaan';

  @override
  String get close => 'Sluiten';

  @override
  String get remove => 'Verwijderen';

  @override
  String get done => 'Klaar';

  @override
  String get retry => 'Opnieuw proberen';

  @override
  String get back => 'Terug';

  @override
  String get leave => 'Verlaten';

  @override
  String get stay => 'Blijven';

  @override
  String get settings => 'Instellingen';

  @override
  String get player => 'Speler';

  @override
  String get ready => 'Klaar';

  @override
  String get waitingForHost => 'Wachten op de host';

  @override
  String get nextRoundInMoment => 'Volgende ronde begint zo.';

  @override
  String get hostAGame => 'Start een spel';

  @override
  String get hostAGameSubtitle => 'Kies de modus, rondes en tempo';

  @override
  String get joinAGame => 'Doe mee met een spel';

  @override
  String get joinAGameSubtitle => 'Scan de QR-code van de host';

  @override
  String get homeFooter => 'Foto\'s blijven bij de spelers.';

  @override
  String get lastRoom => 'Vorige ruimte';

  @override
  String roomLabel(String roomId) {
    return 'Ruimte $roomId';
  }

  @override
  String get forgetRoom => 'Deze ruimte vergeten';

  @override
  String get howItPlays => 'Zo werkt het';

  @override
  String get guideSetTable => 'Kies het spel';

  @override
  String get guideSetTableBody => 'Modus, rondes en tempo.';

  @override
  String get guideScanIn => 'Vrienden scannen in';

  @override
  String get guideScanInBody => 'Vrienden komen binnen via de QR.';

  @override
  String get guidePlay => 'Spelen';

  @override
  String get guidePlayBody =>
      'Raad een foto, maak een meme of reis door de tijd.';

  @override
  String get heroFact => '2-12 spelers · Zelfde wifi of online';

  @override
  String get heroTitle => 'Wiens foto\'s\nzijn dit?';

  @override
  String get heroSubtitle => 'Eén foto per keer. Iedereen raadt wie hem nam.';

  @override
  String get onlineRelayUsed =>
      'De online relay is vandaag op. Speel verder op dezelfde wifi.';

  @override
  String get guessWhosePhoto => 'Raad van wie de foto is';

  @override
  String get onboardingTagline =>
      'Eén foto. Eén gok. Tik op wie volgens jou de foto nam.';

  @override
  String get onboardingFreeTitle => 'Op dezelfde wifi is het altijd gratis';

  @override
  String get onboardingFreeBody =>
      'Speel overal is optioneel, voor vrienden op mobiele data of een ander wifi-netwerk. Het zit bij de Party Pass.';

  @override
  String get yourName => 'Je naam';

  @override
  String get acceptTerms =>
      'Ik ga akkoord met de voorwaarden en spelregels, inclusief nultolerantie voor ongepaste inhoud of misbruik.';

  @override
  String get termsLink => 'Voorwaarden en spelregels';

  @override
  String get privacy => 'Privacy';

  @override
  String get onboardingPhotoNote =>
      'Foto\'s worden pas gelezen als een spel start. Je kunt privéalbums in Instellingen buiten elk spel houden.';

  @override
  String get pickNameError => 'Kies een naam die je vrienden herkennen.';

  @override
  String get acceptTermsError =>
      'Ga akkoord met de voorwaarden voor je doorgaat.';

  @override
  String get joinAMatch => 'Doe mee met een spel';

  @override
  String get connectingToHost => 'Verbinden met de host';

  @override
  String get pasteInvite => 'Of plak een uitnodigingslink';

  @override
  String get useThisLink => 'Deze link gebruiken';

  @override
  String get cameraUnavailable =>
      'Camera niet beschikbaar. Geef toegang of plak hieronder een link.';

  @override
  String get joiningAs => 'Je doet mee als';

  @override
  String get nameShownAtTable => 'Zichtbaar voor iedereen aan tafel';

  @override
  String get joinTheRoom => 'Meedoen';

  @override
  String get joining => 'Deelnemen';

  @override
  String joinRoomTitle(String roomId) {
    return 'Deelnemen aan ruimte $roomId';
  }

  @override
  String get invalidInvite =>
      'Die uitnodiging is niet geldig. Scan de QR-code opnieuw.';

  @override
  String get chooseGame => 'Kies het spel';

  @override
  String get chooseGameSubtitle => 'Kies één spelmodus of mix je favorieten.';

  @override
  String get nextRounds => 'Volgende: rondes';

  @override
  String get howManyRounds => 'Hoeveel rondes?';

  @override
  String get roundsSubtitle =>
      'Bij het podium kun je er altijd vijf rondes bij doen.';

  @override
  String get nextPace => 'Volgende: kies het tempo';

  @override
  String get quickGame => 'Snel spel';

  @override
  String get partySize => 'Voor een feestje';

  @override
  String get longTable => 'Lange tafel';

  @override
  String get allNighter => 'De hele nacht';

  @override
  String get pickPace => 'Kies het tempo';

  @override
  String get openRoom => 'Open de ruimte';

  @override
  String get couldNotOpenRoom => 'De ruimte kon niet worden geopend.';

  @override
  String stepOf(int step) {
    return 'Stap $step van 3';
  }

  @override
  String get hostAGameTitle => 'Start een spel';

  @override
  String roundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rondes',
      one: '1 ronde',
    );
    return '$_temp0';
  }

  @override
  String get paceClassicSubtitle =>
      'Hoeveel tijd krijgt iedereen om elke foto te raden?';

  @override
  String get paceCaptionSubtitle =>
      'Hoeveel tijd krijgt iedereen om een bijschrift te schrijven?';

  @override
  String get paceTimelineSubtitle =>
      'Hoeveel tijd krijgt iedereen om een datum te kiezen?';

  @override
  String get paceMixedSubtitle => 'Elke modus houdt zijn eigen klok.';

  @override
  String get paceFastClassic => 'Snel beslissen.';

  @override
  String get paceNormalClassic => 'Het feesttempo.';

  @override
  String get paceSlowClassic => 'Voor de grote tafel.';

  @override
  String get paceFastCaption => 'Snel een bijschrift.';

  @override
  String get paceNormalCaption => 'Tijd om grappig te zijn.';

  @override
  String get paceSlowCaption => 'Geen haast, maak het goed.';

  @override
  String get paceFastTimeline => 'Snel een datum.';

  @override
  String get paceNormalTimeline => 'Denk er rustig over na.';

  @override
  String get paceSlowTimeline => 'Voor de geschiedenisfans.';

  @override
  String get paceFastMixed => 'Elke modus op snel tempo.';

  @override
  String get paceNormalMixed => 'Elke modus op normaal tempo.';

  @override
  String get paceSlowMixed => 'Elke modus op rustig tempo.';

  @override
  String get paceZoomSubtitle => 'Vijftien seconden. Eén detail.';

  @override
  String get paceSabotageSubtitle => 'Teken, wissel en stuur in.';

  @override
  String get paceFastZoom => 'Vroege ogen, veel punten.';

  @override
  String get paceNormalZoom => 'Het detail zoomt uit.';

  @override
  String get paceSlowZoom => 'Elke seconde telt.';

  @override
  String get paceFastSabotage => 'Een snelle krabbel.';

  @override
  String get paceNormalSabotage => 'Tijd voor één goede grap.';

  @override
  String get paceSlowSabotage => 'Geen haast, saboteer het.';

  @override
  String get mixed => 'Gemengd';

  @override
  String secondsShort(int seconds) {
    return '${seconds}s';
  }

  @override
  String paceSemantic(String pace, String detail, String blurb) {
    return '$pace, $detail. $blurb';
  }

  @override
  String get paceFast => 'Snel';

  @override
  String get paceNormal => 'Normaal';

  @override
  String get paceSlow => 'Rustig';

  @override
  String get rejoin => 'Opnieuw deelnemen';

  @override
  String get yourRoom => 'Jouw ruimte';

  @override
  String get lobby => 'Lobby';

  @override
  String get leaveMatch => 'Spel verlaten';

  @override
  String get scanToJoin => 'Scan om mee te doen';

  @override
  String get scanToJoinBody =>
      'Richt een camera op de code. Je hebt geen app nodig om mee te doen.';

  @override
  String get showRoomQr => 'Toon QR-code';

  @override
  String get roomQrShareText => 'Doe mee met mijn WhoTook-room';

  @override
  String roomCode(String roomId) {
    return 'RUIMTE $roomId';
  }

  @override
  String get sameWifi => 'Zelfde wifi';

  @override
  String get online => 'Online';

  @override
  String get onlineWifiHint =>
      'Als iedereen op dezelfde wifi zit, is het sneller en blijven je foto\'s op je netwerk.';

  @override
  String get shareInviteLink => 'Deel de uitnodigingslink';

  @override
  String get hostStartsPhotoCheck =>
      'De host start de fotocheck zodra iedereen er is.';

  @override
  String get waitingForHostToStart => 'Wachten tot de host start';

  @override
  String get matchInProgressTitle => 'Spel is bezig';

  @override
  String get matchInProgressBody =>
      'Je zit in de room. Zodra deze ronde klaar is, speel je vanaf de volgende ronde automatisch mee.';

  @override
  String get watchingLive => 'Live vanaf tafel';

  @override
  String watchingRound(int current, int total) {
    return 'Je kijkt naar ronde $current van $total';
  }

  @override
  String playersJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spelers doen mee',
      one: '1 speler doet mee',
    );
    return '$_temp0';
  }

  @override
  String get waitingFirstFriend => 'Wachten op de eerste vriend';

  @override
  String get waitingFirstFriendBody =>
      'De QR-code hierboven is alles wat ze nodig hebben.';

  @override
  String get editAction => 'Wijzigen';

  @override
  String get editGameBody => 'Iedereen in de ruimte ziet je wijzigingen.';

  @override
  String get tonightsGame => 'Het spel van vanavond';

  @override
  String get modeLabel => 'Modus';

  @override
  String get roundsLabel => 'Rondes';

  @override
  String get paceLabel => 'Tempo';

  @override
  String removePlayerTitle(String name) {
    return '$name verwijderen?';
  }

  @override
  String get removePlayerLobbyBody =>
      'Die persoon verlaat deze ruimte en kan met de QR-code opnieuw deelnemen.';

  @override
  String get inviteLink => 'Uitnodigingslink';

  @override
  String get copied => 'Gekopieerd';

  @override
  String get copyLink => 'Link kopiëren';

  @override
  String get playerOptions => 'Speleropties';

  @override
  String get removeFromRoom => 'Uit de ruimte verwijderen';

  @override
  String get startPhotoCheck => 'Start de fotocheck';

  @override
  String get hostLabel => 'Host';

  @override
  String get choosing => 'Nog niet klaar';

  @override
  String get modeClassic => 'Klassiek';

  @override
  String get modeCaptionThis => 'Bijschrift';

  @override
  String get modeTimeTraveler => 'Tijdreiziger';

  @override
  String get modeMixedParty => 'Feestmix';

  @override
  String get modeZoomOut => 'Zoom-Out';

  @override
  String get modePhotoSabotage => 'Foto-Sabotage';

  @override
  String get rerollAll => 'Nieuwe foto\'s';

  @override
  String get waitingForPlayersButton => 'Wachten';

  @override
  String get forceStartMatch => 'Start toch';

  @override
  String get checkYourPhotos => 'Controleer je foto\'s';

  @override
  String photosAllHere(int count) {
    return 'Alle $count foto\'s voor dit spel staan klaar. Tik op Nieuwe foto\'s voor een andere set.';
  }

  @override
  String photosPartial(int count, int needed) {
    return 'Je hebt $count van $needed. Tik op Nieuwe foto\'s om de set aan te vullen.';
  }

  @override
  String get photosReading => 'De foto\'s voor dit spel worden gelezen.';

  @override
  String photosTooFew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Slechts $count bruikbare foto\'s gevonden. Voeg foto\'s toe of sta meer albums toe in Instellingen en kies opnieuw. Je kunt ook doorgaan met deze set.',
      one: 'Slechts 1 bruikbare foto gevonden. Voeg foto\'s toe of sta meer albums toe in Instellingen en kies opnieuw. Je kunt ook doorgaan met deze set.',
    );
    return '$_temp0';
  }

  @override
  String get noUsablePhotos => 'Geen bruikbare foto\'s gevonden';

  @override
  String get noUsablePhotosBody =>
      'Geef toegang tot je foto\'s of voeg wat foto\'s toe aan je galerij. Foto\'s worden alleen uit toegestane albums gelezen.';

  @override
  String get photoSettings => 'Foto-instellingen';

  @override
  String get secretPhotoPlanted => 'Geheime foto geplant';

  @override
  String get plantSecretPhoto => 'Plant één geheime foto';

  @override
  String get plantSecretPhotoBody =>
      'Eén per spel. Het vervangt stilletjes een van je goedgekeurde foto\'s.';

  @override
  String get couldNotReadAlbums => 'Je albums konden niet worden gelezen.';

  @override
  String get couldNotReadAlbum => 'Dit album kon niet worden gelezen.';

  @override
  String get couldNotReadPhoto =>
      'Die foto kon niet worden gelezen. Probeer een andere.';

  @override
  String get couldNotSharePhoto =>
      'Die foto kon niet worden gedeeld. Probeer een andere.';

  @override
  String get pickPhotoToPlant => 'Kies de foto om te planten';

  @override
  String get pickPhotoToPlantBody =>
      'Een foto uit je albums. Eén per spel en niemand weet welke tot het podium.';

  @override
  String get readingAlbums => 'Je albums worden gelezen';

  @override
  String get albumsUnavailable => 'Albums zijn niet beschikbaar';

  @override
  String get albumsUnavailableBody =>
      'Toegang tot foto\'s staat misschien uit. Geef toegang en probeer opnieuw.';

  @override
  String get noPhotosToPlant => 'Geen foto\'s om te planten';

  @override
  String get noPhotosToPlantBody =>
      'Er zijn nog geen goedgekeurde foto\'s op dit toestel.';

  @override
  String get fromApprovedPhotos => 'Uit je goedgekeurde foto\'s';

  @override
  String roundOf(int round, int total) {
    return 'Ronde $round van $total';
  }

  @override
  String get whoTookThis => 'Wie nam deze?';

  @override
  String screenshotBy(String name) {
    return '$name nam een schermafbeelding';
  }

  @override
  String get lockedInWaiting => 'Vastgelegd, wachten op de anderen.';

  @override
  String get getReady => 'Maak je klaar';

  @override
  String get tapWhoTook => 'Tik op wie de foto nam zodra hij verschijnt';

  @override
  String get tapNameToLock => 'Tik een naam aan om te gokken.';

  @override
  String get noAnswer => 'Geen antwoord.';

  @override
  String yourPhotoYouGotIt(int points) {
    return 'Jouw foto. Juist geraden. +$points';
  }

  @override
  String youGotIt(int points) {
    return 'Juist geraden. +$points';
  }

  @override
  String get yourPhotoWrongGuess => 'Jouw foto. Fout geraden.';

  @override
  String get wrongGuess => 'Fout geraden.';

  @override
  String playersFooled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spelers erin getrapt',
      one: '1 speler erin getrapt',
    );
    return '$_temp0';
  }

  @override
  String playersDidNotAnswer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spelers gaven geen antwoord',
      one: '1 speler gaf geen antwoord',
    );
    return '$_temp0';
  }

  @override
  String get everyoneGotItRight => 'Iedereen had het juist';

  @override
  String shotBy(String name) {
    return 'Foto van $name';
  }

  @override
  String get whoTookIt => 'Wie nam de foto?';

  @override
  String fastestAward(String name, String seconds) {
    return 'Snelste: $name ${seconds}s';
  }

  @override
  String get nobodyGuessed => 'Niemand had het juist';

  @override
  String get everyoneNailedIt => 'Allemaal juist';

  @override
  String get writeFunniestCaption => 'Schrijf het grappigste bijschrift';

  @override
  String get captionSentWaiting =>
      'Bijschrift verstuurd. Wachten op de anderen.';

  @override
  String get yourCaption => 'Jouw bijschrift';

  @override
  String get makeItWeird => 'Maak het raar.';

  @override
  String get waitingForOthers => 'Wachten op de anderen';

  @override
  String get sendCaption => 'Bijschrift versturen';

  @override
  String votesIn(int votes, int total) {
    return '$votes van $total stemmen binnen. De onthulling start zodra iedereen heeft gestemd.';
  }

  @override
  String get tapOneCaption =>
      'Tik op één bijschrift. Je kunt niet op je eigen bijschrift stemmen.';

  @override
  String get voteLockedWaiting =>
      'Stem vastgelegd. Wachten tot de rest klaar is.';

  @override
  String get revealNow => 'Nu onthullen';

  @override
  String get noCaptions => 'Geen bijschriften';

  @override
  String get thisRoundMovesOn => 'Deze ronde gaat verder.';

  @override
  String get tableHasSpoken => 'De groep heeft gesproken';

  @override
  String photoBy(String name) {
    return 'Foto van $name';
  }

  @override
  String get yourCaptionZero => 'Geen stemmen deze ronde.';

  @override
  String yourCaptionVotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Je bijschrift kreeg $count stemmen.',
      one: 'Je bijschrift kreeg 1 stem.',
    );
    return '$_temp0';
  }

  @override
  String get zeroVotes => 'Geen stemmen';

  @override
  String get groupMenace => 'Groepsgevaar';

  @override
  String get topCaption => 'Topbijschrift';

  @override
  String voteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stemmen',
      one: '1 stem',
    );
    return '$_temp0';
  }

  @override
  String captionAuthorBadge(String author, String badge) {
    return '$author · $badge';
  }

  @override
  String get whenWasThisTaken => 'Wanneer is dit genomen?';

  @override
  String get guessYearMonth => 'Raad het jaar en de maand';

  @override
  String lockedDate(String date) {
    return 'Vastgelegd: $date';
  }

  @override
  String lockInDate(String date) {
    return '$date vastleggen';
  }

  @override
  String get timeLord => 'Tijdheer';

  @override
  String get mostDelusional => 'Meest ernaast';

  @override
  String get noGuess => 'Geen gok';

  @override
  String get exact => 'exact';

  @override
  String offBy(String distance) {
    return '$distance ernaast';
  }

  @override
  String monthCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count maanden',
      one: '1 maand',
    );
    return '$_temp0';
  }

  @override
  String yearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jaar',
      one: '1 jaar',
    );
    return '$_temp0';
  }

  @override
  String get matchAwards => 'Prijzen van het spel';

  @override
  String get oneMoreRound => '5 rondes erbij';

  @override
  String get backToLobby => 'Terug naar de lobby';

  @override
  String points(int score) {
    return '$score punten';
  }

  @override
  String get quickestDraw => 'Snelste vinger';

  @override
  String get longestStreak => 'Langste reeks';

  @override
  String get masterOfMystery => 'Onraadbare foto';

  @override
  String awardWrongGuesses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensen fout',
      one: '1 persoon fout',
    );
    return '$_temp0';
  }

  @override
  String itWasPhotoOf(String name) {
    return 'Het was de foto van $name!';
  }

  @override
  String guessedWrong(String name) {
    return 'Raadde $name';
  }

  @override
  String get guessedCorrectly => 'Goed geraden';

  @override
  String get noGuessMade => 'Geen gok';

  @override
  String get tapToZoom => 'Tik om te zoomen';

  @override
  String get tapToZoomBody => 'Knijp om de details te bekijken';

  @override
  String get paparazzi => 'Paparazzi';

  @override
  String get smoothPlanter => 'Slimme smokkelaar';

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
    return '$count punten';
  }

  @override
  String awardFrames(int count) {
    return '$count schermafbeeldingen';
  }

  @override
  String awardFooled(int count) {
    return '$count erin getrapt';
  }

  @override
  String moreRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nog $count rondes',
      one: 'Nog 1 ronde',
    );
    return '$_temp0';
  }

  @override
  String get swapBeforeTimer =>
      'Wissel zoveel als je wilt voor de timer stopt.';

  @override
  String get pickingExtraPhotos => 'Extra foto\'s kiezen';

  @override
  String get freshFrames =>
      'Er komen nieuwe foto\'s uit je albums. Dit blijft op je toestel.';

  @override
  String get approve => 'Goedkeuren';

  @override
  String get reviewDemo => 'Speldemo';

  @override
  String get closeDemo => 'Demo sluiten';

  @override
  String get tryDemo => 'Demo proberen';

  @override
  String get tryDemoBody =>
      'Speel het echte spel met drie bots en twaalf meegeleverde foto\'s.';

  @override
  String get demoIntroTitle => 'Een echt spel, zonder gedoe';

  @override
  String get demoIntroBody =>
      'Deze demo gebruikt dezelfde host, regels en schermen als een echte kamer. Drie bots doen mee met twaalf meegeleverde foto\'s. Je galerij, camera en netwerk worden niet gebruikt.';

  @override
  String get demoIntroNotice =>
      'Alles hier is gesimuleerd. Er verlaat niets je telefoon.';

  @override
  String get demoLineup => 'Jullie tafel';

  @override
  String get demoBotRoles =>
      'Jij bent de host. Lotte, Sam en Noor antwoorden automatisch, maar je speelt elke ronde zelf mee.';

  @override
  String get demoTryModes =>
      'Kies hier een modus, of wissel in de lobby voordat de fotocheck start.';

  @override
  String get startDemo => 'Demo starten';

  @override
  String get demoLobbyTitle => 'Jouw demotafel';

  @override
  String get demoLobbyBody =>
      'De drie bots staan klaar. Start de fotocheck wanneer je wilt spelen.';

  @override
  String get demoPreparing => 'Demotafel klaarzetten';

  @override
  String get demoFailed =>
      'De demo kon niet starten. Sluit hem en probeer opnieuw.';

  @override
  String get endDemoTitle => 'Demo beëindigen?';

  @override
  String get endDemoBody =>
      'De bots en deze kamer verdwijnen. Je echte kamers blijven ongewijzigd.';

  @override
  String get endDemo => 'Demo beëindigen';

  @override
  String get demoEndedTitle => 'Demo afgelopen';

  @override
  String get demoEndedBody =>
      'Je kunt dit scherm sluiten en een echte kamer starten, of de demo opnieuw spelen.';

  @override
  String get placeFirst => '1e';

  @override
  String get placeSecond => '2e';

  @override
  String get placeThird => '3e';

  @override
  String placeNth(int place) {
    return '${place}e';
  }

  @override
  String get lockedIn => 'Vastgelegd';

  @override
  String get podium => 'Podium';

  @override
  String get champion => 'Kampioen';

  @override
  String get settingsTitle => 'Instellingen';

  @override
  String get nameLabel => 'Naam';

  @override
  String get nameHelper => 'Zichtbaar voor andere spelers';

  @override
  String get avatar => 'Avatar';

  @override
  String get theme => 'Thema';

  @override
  String get themeSystem => 'Zelfde als toestel';

  @override
  String get themeLight => 'Licht';

  @override
  String get themeDark => 'Donker';

  @override
  String get privateAlbums => 'Privéalbums';

  @override
  String excludedCount(int count) {
    return '$count uitgesloten';
  }

  @override
  String get privateAlbumsBody =>
      'Optioneel. Uitgesloten albums worden nooit gebruikt in een spel.';

  @override
  String get albumListUnavailable => 'Albumlijst niet beschikbaar';

  @override
  String get albumListUnavailableBody =>
      'Toegang tot foto\'s is niet gegeven. Geef toegang en probeer opnieuw.';

  @override
  String get noAlbums => 'Geen albums gevonden';

  @override
  String get noAlbumsBody =>
      'Geef toegang tot foto\'s om privéalbums te kiezen. Foto\'s worden pas gelezen als een spel start.';

  @override
  String get allowPhotoAccess => 'Toegang tot foto\'s geven';

  @override
  String photosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto\'s',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String get onlineRelay => 'Online relay';

  @override
  String get onlineRelayBody =>
      'Lokaal spelen gebruikt nooit een server. Online spelen gebruikt een kleine relay voor vrienden elders.';

  @override
  String get selfHostedRelay => 'Eigen relay';

  @override
  String get selfHostedRelayBody =>
      'Laat de app je eigen signalerings- en TURN-server gebruiken';

  @override
  String get signalingUrl => 'Signalerings-URL';

  @override
  String signalingUrlHelper(String url) {
    return 'Standaard: $url';
  }

  @override
  String get customTurnUrl => 'TURN-URI';

  @override
  String get customTurnHelper =>
      'Optioneel, bijvoorbeeld turn:turn.example.org:3478';

  @override
  String get turnUsername => 'Gebruikersnaam';

  @override
  String get turnCredential => 'Wachtwoord';

  @override
  String get resetToDefault => 'Herstellen';

  @override
  String get saveRelay => 'Relay bewaren';

  @override
  String get helpAndLegal => 'Help en juridische info';

  @override
  String get reportContent => 'Inhoud of een speler melden';

  @override
  String reportBody(String email) {
    return 'Stuur de ruimtecode en wat er gebeurde naar $email';
  }

  @override
  String get reportIssue => 'Meld dit probleem';

  @override
  String reportIssueBody(String email) {
    return 'Stuur diagnostiek en recente fouten naar $email';
  }

  @override
  String get reportBodyIntro => 'Wat ging er mis? (Typ hierboven je uitleg)';

  @override
  String get reportDiagnostics => 'Diagnostics (Niet verwijderen)';

  @override
  String get reportRecentLogs => 'Recente logs';

  @override
  String reportNoMailApp(String email) {
    return 'Geen mail-app gevonden. Het foutrapport is naar het klembord gekopieerd. Mail het naar $email.';
  }

  @override
  String get reportCopyFailed =>
      'Kon geen mail-app openen of het rapport kopiëren.';

  @override
  String get reportEmailAction => 'E-mail met diagnose';

  @override
  String get reportEmailBody => 'Een kort rapport dat in elke mail-app past';

  @override
  String get reportShareAction => 'Deel logbestand';

  @override
  String get reportShareBody =>
      'Het volledige rapport als tekstbestand, om als bijlage te sturen';

  @override
  String reportShareMessage(String email) {
    return 'Diagnostiek van WhoTook voor $email. Het volledige rapport zit als tekstbestand bij deze mail.';
  }

  @override
  String get reportCopyAction => 'Kopieer rapport';

  @override
  String get reportCopied => 'Rapport gekopieerd naar het klembord.';

  @override
  String get reportShareFailed => 'Kon het logbestand niet delen.';

  @override
  String get demoTakingLong => 'Dit duurt langer dan verwacht.';

  @override
  String get demoRetry => 'Opnieuw proberen';

  @override
  String get termsAndRules => 'Voorwaarden en spelregels';

  @override
  String get openSource =>
      'Open source onder de AGPLv3. Foto\'s blijven op je telefoon.';

  @override
  String get trademark => 'WhoTook™ is een merk van de projecteigenaar.';

  @override
  String get relaySignalingSchemeError =>
      'De signalerings-URL moet beginnen met https://, http://, wss:// of ws://';

  @override
  String get relayTurnSchemeError =>
      'De TURN-URL moet beginnen met turn: of turns:';

  @override
  String get relaySaved => 'Relay bewaard';

  @override
  String get relayDefault => 'Standaardrelay hersteld.';

  @override
  String get about => 'Over';

  @override
  String get support => 'Ondersteuning';

  @override
  String avatarOption(int number) {
    return 'Avatar $number';
  }

  @override
  String get yourPhotoAvatar => 'Je foto-avatar';

  @override
  String get pickAnAvatar => 'Kies een avatar';

  @override
  String get photoAvatarStored =>
      'Bewaard op dit toestel en alleen in de ruimte gedeeld.';

  @override
  String get avatarChoices =>
      'Een selfie, een foto uit je galerij of een icoon.';

  @override
  String get takeSelfie => 'Neem een selfie';

  @override
  String get choosePhoto => 'Kies een foto';

  @override
  String get useIcon => 'Gebruik een icoon';

  @override
  String get cropTitle => 'Je foto';

  @override
  String get cropHint =>
      'Knijp om te zoomen en sleep om je gezicht te centreren.';

  @override
  String get savingPhoto => 'Foto bewaren';

  @override
  String get useThisPhoto => 'Deze foto gebruiken';

  @override
  String get hostControls => 'Host-opties';

  @override
  String get skipRound => 'Ronde overslaan';

  @override
  String get removePlayer => 'Speler verwijderen';

  @override
  String get skipRoundTitle => 'Deze ronde overslaan?';

  @override
  String get skipRoundBody =>
      'Deze ronde stopt nu en de volgende ronde begint.';

  @override
  String get skipButton => 'Overslaan';

  @override
  String get removeAPlayer => 'Een speler verwijderen';

  @override
  String get removePlayerMatchBody =>
      'Die persoon verlaat dit spel. De fotorondes van die speler blijven in het spel.';

  @override
  String get differentVersions => 'Verschillende appversies';

  @override
  String versionWarningBody(
    String latestVersion,
    int latestBuild,
    String ownVersion,
    int ownBuild,
  ) {
    return 'Iemand gebruikt $latestVersion. Jij gebruikt $ownVersion. Werk bij zodat rondes en foto\'s synchroon blijven.';
  }

  @override
  String get getUpdate => 'Update halen';

  @override
  String get keepPlaying => 'Blijven spelen';

  @override
  String get connectionLost => 'Verbinding verbroken';

  @override
  String reconnectingIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Nog $seconds seconden.',
      one: 'Nog 1 seconde.',
    );
    return 'Opnieuw verbinden. $_temp0';
  }

  @override
  String get leaveRoom => 'Ruimte verlaten';

  @override
  String get leaveRoomTitle => 'Deze ruimte verlaten?';

  @override
  String get leaveRoomHostBody => 'De ruimte sluit voor iedereen.';

  @override
  String get leaveRoomGuestBody =>
      'Je verlaat de ruimte en kunt opnieuw deelnemen met de QR-code.';

  @override
  String streakLabel(int count) {
    return 'Reeks $count';
  }

  @override
  String get modeClassicBlurb => 'Raad wie de foto nam.';

  @override
  String get modeCaptionThisBlurb => 'Schrijf het grappigste bijschrift.';

  @override
  String get modeTimeTravelerBlurb => 'Raad het jaar en de maand.';

  @override
  String get modeMixedPartyBlurb => 'Alle 6 spellen door elkaar.';

  @override
  String get modeZoomOutBlurb => 'Raad de foto terwijl hij uitzoomt.';

  @override
  String get modePhotoSabotageBlurb =>
      'Bewerk dezelfde foto met stiften en plakkers.';

  @override
  String get mixedModesMinimum => 'Houd minstens twee modi in Mixed Party.';

  @override
  String modeSemantic(String label, String blurb) {
    return '$label. $blurb';
  }

  @override
  String get errorNoDatedPhotos =>
      'Geen foto\'s met een datum gevonden. Sta een ander album toe of kies een andere modus.';

  @override
  String get errorNeedAnotherPlayer =>
      'Er moet nog één speler de QR-code scannen voor het spel begint';

  @override
  String get errorPlayersNotReady => 'Iedereen moet eerst op Klaar tikken';

  @override
  String get errorPhotoAccessHost =>
      'Toegang tot foto\'s staat uit. Geef toegang in Instellingen en start dan de fotocheck.';

  @override
  String get errorPhotoAccessClient =>
      'Toegang tot foto\'s staat uit. Geef toegang in Instellingen en tik dan op Nieuwe foto\'s.';

  @override
  String get errorOpenRoom =>
      'De ruimte kon niet worden geopend. Probeer het opnieuw.';

  @override
  String get errorInvalidInvite =>
      'Die uitnodiging is niet geldig. Scan de QR-code opnieuw.';

  @override
  String get errorRelayLimit =>
      'De online relay is vandaag op. Speel verder op dezelfde wifi of een hotspot.';

  @override
  String get errorReachHost =>
      'De host kon niet worden bereikt. Controleer of je op dezelfde wifi of hotspot zit.';

  @override
  String get errorHostEnded =>
      'De host heeft de ruimte beëindigd. Scan een nieuwe QR of start zelf een spel.';

  @override
  String get errorRoomStarted =>
      'Dat spel is al begonnen. Vraag de host om de lobby opnieuw te openen.';

  @override
  String get errorRemovedByHost => 'De host heeft je uit de ruimte verwijderd.';

  @override
  String get errorSomethingWentWrong => 'Er ging iets mis. Probeer opnieuw.';

  @override
  String get errorNoPhotos => 'De host heeft je foto\'s niet ontvangen';

  @override
  String get countdown => 'Aftellen';

  @override
  String countdownSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconden',
      one: '1 seconde',
    );
    return '$_temp0';
  }

  @override
  String get syncingVaults => 'Foto\'s synchroniseren';

  @override
  String syncingVaultsProgress(int received, int total) {
    return '$received van $total foto\'s klaar';
  }

  @override
  String get loadingStartingMatch => 'Spel starten';

  @override
  String get loadingReadingPhotos => 'Je foto\'s lezen';

  @override
  String get loadingJoining => 'Deelnemen';

  @override
  String get errorPlantUsed => 'Je kunt maar één foto per spel planten.';

  @override
  String get errorNotReady => 'Tik op Klaar voor je een foto plant.';

  @override
  String get errorNotPlanter =>
      'Alleen de gekozen speler kan in dit spel een foto planten.';

  @override
  String get errorWrongOwner => 'Die foto is niet van jou.';

  @override
  String get errorNoUnplayedPhoto => 'Elke goedgekeurde foto is al getoond.';

  @override
  String get errorEmptyCaption => 'Schrijf eerst iets.';

  @override
  String get errorCaptionTooLong => 'Houd het bijschrift onder 80 tekens.';

  @override
  String get errorAlreadyGuessed => 'Je gok is al vastgelegd.';

  @override
  String get errorAlreadyVoted => 'Je stem is al vastgelegd.';

  @override
  String get errorAlreadyCaptioned => 'Je bijschrift is al vastgelegd.';

  @override
  String secondsLeftShort(String seconds) {
    return '$seconds s over';
  }

  @override
  String get roundsUnit => 'rondes';

  @override
  String get youreIn => 'Je bent erbij';

  @override
  String get swap => 'Wisselen';

  @override
  String get revealing => 'Onthullen...';

  @override
  String get yours => 'Van jou';

  @override
  String get couldNotOpenLink => 'Deze link kon niet worden geopend.';

  @override
  String get you => 'Jij';

  @override
  String get advancedSettings => 'Geavanceerde instellingen';

  @override
  String get advancedSettingsBody => 'Relay, TURN en eigen hosting.';

  @override
  String get modeMakeItMeme => 'Make It Meme';

  @override
  String get modeMakeItMemeBlurb => 'Maak een meme met de foto van een vriend.';

  @override
  String get paceMemeSubtitle =>
      'Hoeveel tijd krijgt iedereen om een meme te maken?';

  @override
  String get paceFastMeme => 'Snel een meme.';

  @override
  String get paceNormalMeme => 'Tijd om de grap te bouwen.';

  @override
  String get paceSlowMeme => 'Geen haast, maak het goed.';

  @override
  String get memeVaultTitle => 'Je foto\'s.';

  @override
  String get memeVaultBody =>
      'Reroll de hele set als er iets niet in het spel mag.';

  @override
  String get memeVaultOnly => 'Alleen deze foto\'s komen in het spel.';

  @override
  String get memeVaultReady => 'Klaar';

  @override
  String get memeVaultReroll => 'Alles rerollen';

  @override
  String get memeWritingLabel => 'Bouw de meme';

  @override
  String get memeRoundSwaps => 'Swaps deze ronde';

  @override
  String get memeTemplate => 'Template';

  @override
  String get memeTemplateClassic => 'Klassiek';

  @override
  String get memeTemplatePov => 'POV';

  @override
  String get memeTemplateBreaking => 'Breaking';

  @override
  String get memeTemplateLive => 'Live';

  @override
  String get memeTemplatePoster => 'Poster';

  @override
  String get memeTemplateSnap => 'Snapbalk';

  @override
  String get memeTemplateSplit => 'Split';

  @override
  String get memeTopLine => 'Bovenste regel';

  @override
  String get memeBottomLine => 'Onderste regel';

  @override
  String get memeHeader => 'Kop';

  @override
  String get memeHeadline => 'Kop';

  @override
  String get memeReaction => 'Reactie';

  @override
  String get memeTitle => 'Titel';

  @override
  String get memeSubtitle => 'Ondertitel';

  @override
  String get memeBarText => 'Balktekst';

  @override
  String get memeTopPanel => 'Bovenpaneel';

  @override
  String get memeBottomPanel => 'Onderlabel';

  @override
  String get memeWritePrompt => 'Maak de grap.';

  @override
  String get memeSend => 'Meme versturen';

  @override
  String get memeSentWaiting => 'Meme verstuurd. Wachten op de anderen.';

  @override
  String get memeSwapPhoto => 'Foto wisselen';

  @override
  String memeSwapsLeft(int count) {
    return 'Nog $count';
  }

  @override
  String get memeSwapsRoundWide =>
      '5 swaps per ronde. Weggewisselde foto\'s gaan terug in de pool.';

  @override
  String get memeVoteTitle => 'Stem op deze meme.';

  @override
  String get memeVoteSubtitle =>
      'Upvote, Meh of Downvote. Je kunt niet op je eigen meme stemmen.';

  @override
  String get memeUpvote => 'Upvote';

  @override
  String get memeMeh => 'Meh';

  @override
  String get memeDownvote => 'Downvote';

  @override
  String get memeAnonymous => 'Anoniem tot de onthulling';

  @override
  String get memeYourMeme => 'Jouw meme';

  @override
  String get memeVoteLocked => 'Stem vastgelegd.';

  @override
  String get memeTapToVote => 'Tik om te stemmen.';

  @override
  String get memeRoundWinner => 'Rondewinnaar';

  @override
  String get memeCreatorPoints => 'Punten maker';

  @override
  String get memeTopMemes => 'Top 3 memes';

  @override
  String get memeDownload => 'Meme bewaren';

  @override
  String get memeSaved => 'Meme bewaard.';

  @override
  String get memeSaveFailed => 'De meme kon niet worden bewaard.';

  @override
  String memePhotoFrom(Object name) {
    return 'Foto van $name';
  }

  @override
  String memePoints(int score) {
    return '$score punten';
  }

  @override
  String get memeVotesUp => 'Upvotes';

  @override
  String get memeVotesMeh => 'Meh';

  @override
  String get memeVotesDown => 'Down';

  @override
  String get memeWriteSomething => 'Schrijf eerst iets.';

  @override
  String get music => 'Muziek';

  @override
  String get musicBody => 'Partyloop voor de lobby en rondes';

  @override
  String get soundEffects => 'Geluidseffecten';

  @override
  String get soundEffectsBody => 'Knoppen, stemmen en onthullingen';

  @override
  String get memeHaptics => 'Trilfeedback';

  @override
  String get memeHapticsBody => 'Een tik als er een stem binnenkomt';

  @override
  String get photoLoading => 'Foto laden...';

  @override
  String roundBadge(int current, int total) {
    return 'RONDE $current/$total';
  }

  @override
  String waitingForVotes(int voted, int eligible) {
    return 'Wachten op stemmen: $voted/$eligible gestemd';
  }

  @override
  String get endVoting => 'Stemmen sluiten / AFK overslaan';

  @override
  String get votesAreIn => 'Alle stemmen binnen!';

  @override
  String get countingVotes => 'Stemmen tellen...';

  @override
  String get nextRound => 'Volgende ronde';

  @override
  String get waitingForHostToContinue => 'Wachten tot de host verdergaat...';

  @override
  String get winningMemeTitle => 'Winnende meme van de match';

  @override
  String memeVoteTally(int up, int meh, int down) {
    return '$up op · $meh meh · $down neer';
  }

  @override
  String get selfieStickerTitle => 'Jouw sticker';

  @override
  String get selfieStickerBody =>
      'Maak een snelle selfie of kies een stripgezicht.';

  @override
  String get playerVoted => 'Gestemd';

  @override
  String get pickDecade => 'Kies een decennium';

  @override
  String get pickYear => 'Kies een jaar';

  @override
  String get pickMonth => 'Kies een maand';

  @override
  String get actualDate => 'Echte datum';

  @override
  String get yourGuess => 'Jouw gok';

  @override
  String averageMiss(String distance) {
    return 'Gemiddeld ernaast: $distance';
  }

  @override
  String get ownerLabel => 'EIGENAAR';

  @override
  String get breakingNews => 'BREAKING NIEUWS';

  @override
  String get liveBadge => '● LIVE';

  @override
  String get gameFeel => 'Gamegevoel';

  @override
  String get finalTable => 'Eindstand';

  @override
  String get memeNoMemes => 'Geen memes deze ronde.';

  @override
  String get partyPassTitle => 'WhoTook Party Pass';

  @override
  String get partyPassSubtitle =>
      'Eén betaling. Alle feestfuncties, voor altijd.';

  @override
  String get partyPassPerkRelayTitle => 'Speel overal';

  @override
  String get partyPassPerkRelayBody =>
      'Vrienden op mobiele data of een ander wifi-netwerk doen mee via onze versleutelde relay. Op dezelfde wifi is het altijd gratis. De relay heeft een dagelijkse limiet.';

  @override
  String get partyPassPerkSoundboardTitle => 'Live-soundboard';

  @override
  String get partyPassPerkSoundboardBody =>
      'Laat Airhorn, Vine Boom en meer horen tijdens rondes. Iedereen in de kamer hoort het.';

  @override
  String get partyPassPerkThemesTitle => 'Gedeelde kamerthema\'s';

  @override
  String get partyPassPerkThemesBody =>
      'Kies een premium thema en elke telefoon van je vrienden schakelt mee voor de hele wedstrijd.';

  @override
  String partyPassUnlockButton(String price) {
    return 'Voor altijd ontgrendelen, $price';
  }

  @override
  String get partyPassRestore => 'Aankopen herstellen';

  @override
  String get partyPassRestoreHint => 'Al gekocht? Herstel het op dit toestel.';

  @override
  String get partyPassActiveBadge => 'Party Pass actief';

  @override
  String get partyPassActiveBody =>
      'Speel overal, het soundboard en gedeelde thema\'s zijn op dit toestel ontgrendeld.';

  @override
  String partyPassFairUse(int remaining, int limit) {
    return '$remaining van $limit relaywedstrijden vandaag over';
  }

  @override
  String get partyPassStoreUnavailable =>
      'De winkel is niet beschikbaar in deze build. Installeer WhoTook via de App Store of Google Play om de Party Pass te kopen of te herstellen.';

  @override
  String get partyPassStoreButton => 'Haal de storeversie';

  @override
  String get partyPassPaddleUnavailable =>
      'Online betalen is nu niet beschikbaar. Je kunt wel een licentiesleutel invoeren.';

  @override
  String get partyPassLicenseButton => 'Ik heb een licentiesleutel';

  @override
  String get partyPassLicenseTitle => 'Voer je Party Pass-licentie in';

  @override
  String get partyPassLicenseHint =>
      'WT-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX';

  @override
  String get partyPassLicenseApply => 'Party Pass ontgrendelen';

  @override
  String get partyPassRestoreHintPaddle =>
      'Al gekocht? Herstel de aankoop of voer de licentiesleutel in.';

  @override
  String get partyPassCustomTurn => 'Gebruik je eigen TURN-server';

  @override
  String get partyPassPurchasePending =>
      'Wachten op bevestiging van de aankoop…';

  @override
  String get partyPassErrorCanceled =>
      'Aankoop geannuleerd. Er is niets afgeschreven.';

  @override
  String get partyPassErrorUnavailable =>
      'De winkel is nu niet beschikbaar. Probeer het zo opnieuw.';

  @override
  String get partyPassErrorProduct =>
      'Het Party Pass-product is nog niet beschikbaar in deze winkel.';

  @override
  String get partyPassErrorRestoreEmpty =>
      'Er is geen eerdere Party Pass-aankoop op dit account gevonden.';

  @override
  String get partyPassErrorRevoked =>
      'Deze Party Pass is niet meer geldig. Herstel je aankopen, of neem contact op met support als dit niet klopt.';

  @override
  String get partyPassErrorGeneric =>
      'Er ging iets mis. Probeer opnieuw of herstel je aankopen.';

  @override
  String get partyPassErrorInvalidLicense =>
      'Die licentiesleutel is niet geldig. Controleer de sleutel en probeer opnieuw.';

  @override
  String get partyPassErrorLicenseMissing =>
      'De aankoop is gelukt, maar de licentie werd niet teruggegeven. Herstel de aankoop of neem contact op met support.';

  @override
  String get partyPassErrorPurchaseExpired =>
      'Deze checkout is verlopen. Start een nieuwe aankoop.';

  @override
  String get partyPassErrorPurchaseNotFound =>
      'Er is geen openstaande aankoop gevonden. Start een nieuwe aankoop.';

  @override
  String get partyPassErrorRateLimited =>
      'Te veel pogingen. Wacht even en probeer opnieuw.';

  @override
  String get partyPassErrorCheckoutUnavailable =>
      'Betalen is nu niet beschikbaar. Probeer het later opnieuw.';

  @override
  String get partyPassErrorCheckoutOpenFailed =>
      'De betaalpagina kon niet openen. Probeer opnieuw of voer je licentiesleutel in.';

  @override
  String get partyPassErrorNetwork =>
      'Kon de betaaldienst niet bereiken. Controleer je verbinding en probeer opnieuw.';

  @override
  String get partyPassRelayError =>
      'De relay kon deze aankoop nu niet verifiëren. Direct spelen werkt nog.';

  @override
  String get partyPassTerms => 'Voorwaarden';

  @override
  String get partyPassPrivacy => 'Privacy';

  @override
  String partyPassLobbyButton(String price) {
    return 'Party Pass ($price)';
  }

  @override
  String get partyPassLobbyActive => 'Party Pass actief';

  @override
  String get partyPassLoading => 'Je pass wordt gecontroleerd…';

  @override
  String get roomThemePickerTitle => 'Kamerthema';

  @override
  String get roomThemePickerBody =>
      'Het thema geldt op elke telefoon in deze lobby, voor de hele wedstrijd.';

  @override
  String get roomThemeClassicParty => 'Klassiek feest';

  @override
  String get roomThemeMidnightArcade => 'Midnight Arcade';

  @override
  String get roomThemeCyberNeon => 'Cyber Neon';

  @override
  String get roomThemeRetroPolaroid => 'Retro Polaroid 90s';

  @override
  String get roomThemePubKroeg => 'Bruin café';

  @override
  String get roomThemePremium => 'Party Pass';

  @override
  String get roomThemeSelected => 'Geselecteerd';

  @override
  String get roomThemeLocked =>
      'Ontgrendel de Party Pass om dit thema te delen';

  @override
  String get lobbyThemeLabel => 'Thema';

  @override
  String get lobbySoundboardLabel => 'Soundboard';

  @override
  String get lobbyRelayLabel => 'Relay';

  @override
  String get lobbySoundboardOn => 'Klaar';

  @override
  String get lobbySoundboardOff => 'Optioneel';

  @override
  String get relayStatusLocal => 'Zelfde wifi';

  @override
  String get relayStatusDirect => 'Direct P2P';

  @override
  String get relayStatusRelay => 'Online relay';

  @override
  String get relayStatusCustom => 'Eigen TURN';

  @override
  String get relayStatusOffline => 'Offline modus';

  @override
  String get soundboardTitle => 'Soundboard';

  @override
  String get soundboardHint => 'Tik op een geluid. Iedereen hoort het.';

  @override
  String get soundboardCollapse => 'Soundboard verbergen';

  @override
  String get soundboardExpand => 'Soundboard tonen';

  @override
  String soundboardCooldown(int seconds) {
    return 'Wacht ${seconds}s';
  }

  @override
  String get soundboardLocked => 'Het live-soundboard hoort bij de Party Pass.';

  @override
  String get soundVineBoom => 'Vine Boom';

  @override
  String get soundAirhorn => 'Luchthoorn';

  @override
  String get soundCrickets => 'Krekels';

  @override
  String get soundSadTrombone => 'Treurige trombone';

  @override
  String get soundDrumroll => 'Tromgeroffel';

  @override
  String get soundLaughTrack => 'Lachband';

  @override
  String soundPlayedToast(String name, String sound) {
    return '$name speelde $sound';
  }

  @override
  String get firewallTitle => 'Geen directe verbinding';

  @override
  String get firewallBody => 'Kies hoe je wilt meedoen met deze kamer:';

  @override
  String get firewallFreeBadge => 'GRATIS';

  @override
  String get firewallWifiCardTitle => 'Zelfde wifi of hotspot';

  @override
  String get firewallWifiCardBody =>
      'Ga op dezelfde wifi of iemands hotspot en tik op Opnieuw proberen.';

  @override
  String get firewallWifiAction => 'Opnieuw proberen';

  @override
  String get firewallOptionalBadge => 'OPTIONEEL';

  @override
  String get firewallPassCardTitle => 'Speel op afstand';

  @override
  String get firewallPassCardBody =>
      'Zit je op 4G/5G of op een andere wifi? Met de Party Pass speel je ook online.';

  @override
  String get firewallUnlockAction => 'Party Pass bekijken';

  @override
  String get firewallRelayDownTitle => 'Kon niet online verbinden';

  @override
  String get firewallRelayDownBody =>
      'Je Party Pass is actief, maar de server reageerde niet. Check je internet en probeer opnieuw, of speel via dezelfde wifi.';

  @override
  String get firewallRetryAction => 'Opnieuw proberen';

  @override
  String get firewallUseWifiAction => 'Via dezelfde wifi';

  @override
  String get settingsPartyPassTitle => 'WhoTook Party Pass';

  @override
  String get settingsPartyPassActive => 'Actief op dit toestel';

  @override
  String get settingsPartyPassInactive =>
      'Speel overal, soundboard en gedeelde thema\'s';

  @override
  String get errorRelayUnavailable =>
      'De relay is nu niet beschikbaar. Direct spelen werkt nog.';

  @override
  String get roomThemeFree => 'Gratis voor iedereen';

  @override
  String get roomThemePreviewHint =>
      'Tik op een thema om het live in de lobby te bekijken.';

  @override
  String roomThemePreviewing(String theme) {
    return 'Voorbeeld: \"$theme\"';
  }

  @override
  String get roomThemeApply => 'Toepassen op de kamer';

  @override
  String roomThemeUnlockPass(String price) {
    return 'Ontgrendel Party Pass ($price) om dit in de wedstrijd te gebruiken';
  }

  @override
  String get roomThemeRevert => 'Terugzetten';

  @override
  String get roomThemeApplied => 'Thema toegepast op de kamer';

  @override
  String get firewallQuotaTitle => 'Daglimiet online bereikt';

  @override
  String get firewallQuotaBody =>
      'Je dagelijkse Party Pass-tegoed is even op. Speel gratis via dezelfde wifi of hotspot, of probeer later opnieuw.';

  @override
  String get firewallVerificationTitle => 'Party Pass niet kunnen controleren';

  @override
  String get firewallVerificationBody =>
      'Herstel je aankoop via het Party Pass-menu, of speel gratis via dezelfde wifi.';

  @override
  String firewallQuotaReset(String time) {
    return 'Volgende tegoed: $time';
  }

  @override
  String get firewallBusyTitle => 'Even te druk';

  @override
  String get firewallBusyBody =>
      'Te veel verbindingspogingen vanaf dit netwerk. Wacht even en probeer opnieuw, of gebruik dezelfde wifi.';

  @override
  String firewallBusyReset(String time) {
    return 'Probeer opnieuw na $time';
  }

  @override
  String get firewallRetryNow => 'Nu opnieuw';

  @override
  String get errorHostStarting =>
      'De host opent de ruimte nog. Probeer het zo meteen opnieuw.';

  @override
  String get errorInviteExpired =>
      'Deze uitnodiging is verlopen. Vraag de host om een nieuwe QR-code.';

  @override
  String get roomThemePreviewBadge => 'VOORBEELD';

  @override
  String get gamePhoto => 'Spelfoto';

  @override
  String zoomPotential(int points) {
    return '+$points pt';
  }

  @override
  String zoomLockedIn(String scale) {
    return 'Vastgeklikt op $scale!';
  }

  @override
  String get zoomWrongLocked => 'Fout! Je ligt eruit';

  @override
  String zoomEagleEye(String name, String scale) {
    return 'Adelaarsoog: $name op $scale!';
  }

  @override
  String get zoomNoEagleEye => 'Deze ronde geen adelaarsoog.';

  @override
  String get zoomFullPhoto => 'De hele foto';

  @override
  String get sabotageDrawTitle => 'Saboteer de foto';

  @override
  String sabotageDrawHint(String name) {
    return 'Teken op de foto van $name.';
  }

  @override
  String get sabotageDrawFirst => 'Teken eerst iets.';

  @override
  String get sabotagePreparing => 'Je foto wordt klaargezet...';

  @override
  String get sabotageUndo => 'Ongedaan';

  @override
  String get sabotageColor1 => 'Zwart';

  @override
  String get sabotageColor2 => 'Wit';

  @override
  String get sabotageColor3 => 'Rood';

  @override
  String get sabotageColor4 => 'Geel';

  @override
  String get sabotageColor5 => 'Groen';

  @override
  String get sabotageClear => 'Wissen';

  @override
  String get sabotageSend => 'Sabotage sturen';

  @override
  String get sabotageSent => 'Sabotage verstuurd. Wachten op de rest.';

  @override
  String get sabotageVoteTitle => 'Welke sabotage wint?';

  @override
  String sabotageWaitingVotes(int current, int total) {
    return 'Wachten op stemmen: $current/$total';
  }

  @override
  String get sabotageNoSubmissions => 'Deze ronde geen sabotages.';

  @override
  String get sabotageRevealTitle => 'De sabotage onthuld';

  @override
  String get topCreations => 'Top 3 creaties';

  @override
  String get winningSabotage => 'WINNENDE SABOTAGE';

  @override
  String get sabotageSave => 'Sabotage bewaren';

  @override
  String get sabotageColor6 => 'Blauw';

  @override
  String get sabotageColor7 => 'Roze';

  @override
  String get sabotageColor8 => 'Oranje';

  @override
  String get crowdFavorite => 'Publieksfavoriet';

  @override
  String awardUpvotes(int count) {
    return '$count duimpjes';
  }

  @override
  String get sabotageBrushSize => 'Penseeldikte';

  @override
  String get sabotageStickers => 'Plakkers';

  @override
  String get sabotageStickerEyes => 'Ogen';

  @override
  String get sabotageStickerMustache => 'Snor';

  @override
  String get sabotageStickerCrown => 'Kroon';

  @override
  String get sabotageStickerShades => 'Zonnebril';

  @override
  String get sabotageStickerCensor => 'Censuur';

  @override
  String get sabotageStickerHeart => 'Hart';

  @override
  String get sabotageHoldToCompare => 'Houd ingedrukt voor het origineel';

  @override
  String get sabotagePrompt1 => 'Maak hier een tenenkrommend datingprofiel van';

  @override
  String get sabotagePrompt2 =>
      'Onthul hun geheime gedachten met een tekstballon';

  @override
  String get sabotagePrompt3 => 'Voorpagina van een roddelblad';

  @override
  String get sabotagePrompt4 => 'Geheime undercover schurken-vermomming';

  @override
  String get sabotagePrompt5 => 'Wijs de grootste red flag op deze foto aan';

  @override
  String get sabotagePrompt6 => 'Betrapt op iets totaal illegaals';

  @override
  String get sabotagePrompt7 => 'Breaking news: complete chaos op beeld';

  @override
  String get sabotagePrompt8 => 'Verpest de sfeer met emoji\'s en tekst';

  @override
  String get standingsLabel => 'Eindstand';

  @override
  String get finalRoundDoubleBadge => '2X LAATSTE RONDE';

  @override
  String get memeYourOwn => 'Jouw eigen sabotage. Wachten op stemmen.';

  @override
  String get partyPassUnlockNoPrice => 'Voor altijd ontgrendelen';

  @override
  String waitingPlayersNextGame(int count) {
    return '$count in de wachtrij voor volgend spel';
  }

  @override
  String get roomSafetyMenu => 'Veiligheid en opties';

  @override
  String get reportContentOrPlayer => 'Inhoud of speler melden';

  @override
  String get blockAPlayer => 'Een speler blokkeren';

  @override
  String blockPlayerNamed(String name) {
    return 'Blokkeer $name';
  }

  @override
  String unblockPlayerNamed(String name) {
    return 'Deblokkeer $name';
  }

  @override
  String get unblockPlayer => 'Deblokkeren';

  @override
  String get blockedBadge => 'Geblokkeerd';

  @override
  String get blockedPlayersTitle => 'Geblokkeerde spelers';

  @override
  String blockedPlayersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count geblokkeerd',
      one: '1 geblokkeerd',
      zero: 'Niemand geblokkeerd',
    );
    return '$_temp0';
  }

  @override
  String get noBlockedPlayersTitle => 'Geen geblokkeerde spelers';

  @override
  String get noBlockedPlayersBody =>
      'Spelers die je blokkeert worden direct verborgen in foto\'s, memes en avatars op dit apparaat.';

  @override
  String get contentHiddenBlocked =>
      'Verborgen van een geblokkeerde of gemelde speler';

  @override
  String get reportTargetLabel => 'Wat wil je melden?';

  @override
  String get reportTargetCurrentPhoto => 'Huidige foto of creatie';

  @override
  String get reportTargetGeneral => 'Algemene melding of misbruik';

  @override
  String get reportReasonLabel => 'Reden';

  @override
  String get safetyReasonInappropriate => 'Ongepast of expliciet';

  @override
  String get safetyReasonHarassment => 'Intimidatie of pesten';

  @override
  String get safetyReasonHateSpeech => 'Haatzaaien of discriminatie';

  @override
  String get safetyReasonNonConsensual => 'Gedeeld zonder toestemming';

  @override
  String get safetyReasonOther => 'Andere overtreding';

  @override
  String get reportDetailsHint => 'Optionele toelichting (max 500 tekens)';

  @override
  String get hideAndBlockToggle => 'Verberg inhoud en blokkeer speler direct';

  @override
  String get removeFromRoomToggle => 'Verwijder speler ook uit deze kamer';

  @override
  String get submitReport => 'Melding versturen';

  @override
  String get reportSubmittedTitle => 'Melding ontvangen';

  @override
  String get reportSubmittedBody =>
      'De gekozen inhoud is nu direct verborgen op je apparaat. We beoordelen meldingen binnen 24 uur.';

  @override
  String openSupportEmail(String email) {
    return 'Mail support ($email)';
  }

  @override
  String get sabotageStickerClownNose => 'Clownsneus';

  @override
  String get sabotageStickerDevilHorns => 'Duivelshoorns';

  @override
  String get sabotageStickerHalo => 'Stralenkrans';

  @override
  String get sabotageStickerPartyHat => 'Feestmuts';

  @override
  String get sabotageStickerSmaller => 'Kleiner';

  @override
  String get sabotageStickerLarger => 'Groter';

  @override
  String get sabotageStickerDelete => 'Plakker verwijderen';

  @override
  String get partyPassLobbyOptionalTitle =>
      'Optioneel: speel online & soundboard';

  @override
  String get partyPassLobbyOptionalBody =>
      'Zelfde wifi of hotspot is altijd gratis.';

  @override
  String get onboardingOfflineTitle => 'Speel overal, ook helemaal offline';

  @override
  String get onboardingOfflineBody =>
      'In het vliegtuig, in de bergen of op vakantie zonder 4G of wifi? Alleen de telefoons in de kamer zijn genoeg.';

  @override
  String get onboardingHotspotTitle => 'Hotspot-tip, geen internet nodig';

  @override
  String get onboardingHotspotBody =>
      'Eén persoon zet gewoon een persoonlijke hotspot aan zonder 4G of wifi. Iedereen verbindt daarmee zodat alle telefoons direct met elkaar praten.';

  @override
  String get onboardingNext => 'Volgende';

  @override
  String get onboardingPrivacyTitle => '100% open-source & privé';

  @override
  String get onboardingPrivacyDirectTitle =>
      'Telefoon-naar-telefoon zonder server';

  @override
  String get onboardingPrivacyDirectBody =>
      'Via wifi of hotspot gaan foto\'s en keuzes direct van telefoon naar telefoon en langs geen enkele server.';

  @override
  String get onboardingPrivacyNoDataTitle => 'Geen data of foto\'s verzameld';

  @override
  String get onboardingPrivacyNoDataBody =>
      'Geen accounts, geen tracking en geen opgeslagen foto\'s. Ook online verloopt alles direct P2P.';

  @override
  String get onboardingPrivacyOpenSourceTitle => 'Volledig open-source';

  @override
  String get onboardingPrivacyOpenSourceBody =>
      'De volledige broncode van de app staat openbaar op GitHub zodat iedereen kan meekijken.';

  @override
  String get onboardingViewSource => 'Bekijk code op GitHub';

  @override
  String get hostMigratingTitle => 'Host overdragen...';

  @override
  String hostMigratingBody(int seconds) {
    return 'De host is weggevallen. Verbinden met de nieuwe host (${seconds}s).';
  }

  @override
  String get hostMigratedSelfNotice =>
      'De vorige host is weggevallen, dus jij bent nu de host. Alle punten zijn bewaard.';

  @override
  String hostMigratedNotice(String name) {
    return '$name is nu de nieuwe host. Alle punten zijn bewaard.';
  }

  @override
  String get roundStandingsTitle => 'Tussenstand';

  @override
  String waitingOnPlayers(String names) {
    return 'Wachten op: $names';
  }

  @override
  String revealCorrectCount(int correct, int total) {
    return '$correct van $total goed geraden';
  }

  @override
  String get countdownHintZoomOut =>
      'Raad zo snel mogelijk terwijl de foto uitzoomt';

  @override
  String get countdownHintMakeItMeme => 'Verzin de grappigste meme bij de foto';

  @override
  String get countdownHintPhotoSabotage =>
      'Saboteer de foto met tekst, emoji\'s en stiften';

  @override
  String get countdownHintCaptionThis =>
      'Schrijf het grappigste bijschrift bij de foto';

  @override
  String get countdownHintTimeTraveler =>
      'Raad in welke maand en welk jaar de foto werd genomen';

  @override
  String get templateDating => 'Dating';

  @override
  String get memeDatingTopLabel => 'Openingszin / Naam';

  @override
  String get memeDatingBottomLabel => 'Bio / Ondertitel';

  @override
  String get sabotageAddTextOrEmoji => 'Tekst / Emoji';

  @override
  String get sabotageAddTextTitle => 'Tekstballon of emoji toevoegen';

  @override
  String get sabotageAddTextHint => 'Typ een grappige zin of kies een emoji...';

  @override
  String get sabotageStickerCustomText => 'Tekstballon';

  @override
  String get sabotageStickerEmoji => 'Emoji';

  @override
  String get resumeHostedRoom => 'Vorige gehoste kamer';

  @override
  String get resumeRoom => 'Hervatten';

  @override
  String get youTag => 'Jij';

  @override
  String get datingDistance => '2 km';

  @override
  String get modeCaptionMatch => 'Caption Match';

  @override
  String get modeCaptionMatchBlurb => 'Kies de grappigste foto bij de tekst.';

  @override
  String get countdownHintCaptionMatch =>
      'Kies de foto die het best bij de tekst past';

  @override
  String get paceCaptionMatchSubtitle => 'Kies de beste match uit 4 foto\'s.';

  @override
  String get paceFastCaptionMatch => 'Op gevoel klikken.';

  @override
  String get paceNormalCaptionMatch => 'Tijd om rustig te kiezen.';

  @override
  String get paceSlowCaptionMatch => 'Elke pixel vergelijken.';

  @override
  String get captionMatchSplash1 => 'Welke foto past het best?';

  @override
  String get captionMatchSplash2 => 'Zoek de perfecte match!';

  @override
  String get captionMatchSplash3 => 'Tijd voor Caption Match!';

  @override
  String get captionMatchBadge => 'CAPTION';

  @override
  String get captionMatchLockIn => 'Bevestig keuze';

  @override
  String captionMatchWaitingCount(int done, int total) {
    return 'Wachten op spelers: $done/$total';
  }

  @override
  String get captionMatchSubmitted => 'Keuze staat vast! Wachten op de rest...';

  @override
  String get captionMatchPreparing => '4 geheime foto\'s worden gedeeld...';

  @override
  String get captionMatchZoomTooltip => 'Foto vergroten';

  @override
  String get winningCaptionMatchTitle => 'BESTE MATCH';

  @override
  String get captionMatchSave => 'Combi bewaren';

  @override
  String get captionMatchVoteSubtitle =>
      'Stem Upvote, Meh of Downvote op elke match.';

  @override
  String mixedPartyCountBlurb(int count) {
    return '$count spellen door elkaar';
  }

  @override
  String customizeMixedModes(int selected, int total) {
    return 'Aanpassen ($selected/$total)';
  }

  @override
  String get mixedModesSheetTitle => 'Feestmix aanpassen';

  @override
  String get mixedModesSheetSubtitle =>
      'Kies welke spellen meedoen in de mix (minstens 2).';

  @override
  String get modeNewBadge => 'NIEUW';

  @override
  String get captionSpiceLabel => 'Stijl van de captions';

  @override
  String get captionSpiceHint => 'Kies hoe braaf of fout de captions worden.';

  @override
  String get captionSpiceFamily => 'Familie';

  @override
  String get captionSpiceFamilyBlurb => 'Braaf & veilig';

  @override
  String get captionSpiceParty => 'Feestje';

  @override
  String get captionSpicePartyBlurb => 'Fout & chaotisch';

  @override
  String get captionSpiceSpicy => '18+';

  @override
  String get captionSpiceSpicyBlurb => 'Pikant & grof';

  @override
  String get captionMatchSwapHand => 'Nieuwe 4 foto\'s';

  @override
  String get captionMatchPrompt0 =>
      'POV: je stuurde dit per ongeluk naar de familiegroep';

  @override
  String get captionMatchPrompt1 =>
      'Mijn laatste hersencel die nog probeert te focussen';

  @override
  String get captionMatchPrompt2 =>
      'De echte reden waarom ik tien minuten te laat was';

  @override
  String get captionMatchPrompt3 =>
      'Als iemand zegt: \'doe eens gewoon normaal\'';

  @override
  String get captionMatchPrompt4 =>
      'Mijn LinkedIn-foto vs. hoe ik er in het echt uitzie';

  @override
  String get captionMatchPrompt5 =>
      'Verwachting vs. realiteit van de goedkoopste boeking';

  @override
  String get captionMatchPrompt6 =>
      'Livebeelden uit mijn hoofd tijdens een moeilijk examen';

  @override
  String get captionMatchPrompt7 =>
      'Ik die heel verbaasd doe bij roddels die ik al wist';

  @override
  String get captionMatchPrompt8 =>
      'Wanneer iemand afdrukt nog voor je klaar bent';

  @override
  String get captionMatchPrompt9 =>
      'Ik die knik alsof ik luister terwijl ik allang weg ben';

  @override
  String get captionMatchPrompt10 =>
      'Hoe mijn goede voornemens er na twee dagen uitzien';

  @override
  String get captionMatchPrompt11 => 'Mijn energieniveau elke maandag om 09:00';

  @override
  String get captionMatchPrompt12 =>
      'Zo sta ik aan het raam te wachten op mijn pakje';

  @override
  String get captionMatchPrompt13 =>
      'Als je maat zegt: \'vertrouw mij, ik ken een kortere weg\'';

  @override
  String get captionMatchPrompt14 =>
      'Mijn zichtrekening de dag nadat de huur is betaald';

  @override
  String get captionMatchPrompt15 =>
      'De foto die vrienden op mijn verjaardagskaart zetten';

  @override
  String get captionMatchPrompt16 =>
      'Hoe ik mentaal uit een saaie meeting ontsnap';

  @override
  String get captionMatchPrompt17 =>
      'POV: je komt plots een bekende tegen in de supermarkt';

  @override
  String get captionMatchPrompt18 =>
      'Wanneer je per ongeluk de selfiecamera opent';

  @override
  String get captionMatchPrompt19 =>
      'Hier valt echt geen enkel excuus meer voor te bedenken';

  @override
  String get captionMatchPrompt20 =>
      'Ik die zeg: nog één aflevering en dan ga ik slapen';

  @override
  String get captionMatchPrompt21 =>
      'Mijn zithouding na zes uur in de zetel te hangen';

  @override
  String get captionMatchPrompt22 =>
      'Ik die mijn gsm aan het zoeken ben terwijl ik hem vastheb';

  @override
  String get captionMatchPrompt23 =>
      'Wat mijn wekker elke ochtend te zien krijgt';

  @override
  String get captionMatchPrompt24 =>
      'Ik die uitzoek wie het laatste stuk pizza heeft genomen';

  @override
  String get captionMatchPrompt25 =>
      'Als het internet uitvalt vlak voor je ging winnen';

  @override
  String get captionMatchPrompt26 =>
      'De stilte vlak voor een compleet mislukt plan';

  @override
  String get captionMatchPrompt27 =>
      'POV: je laat je gsm recht op je neus vallen';

  @override
  String get captionMatchPrompt28 =>
      'Mijn volledige weekend samengevat in één beeld';

  @override
  String get captionMatchPrompt29 =>
      'Hoe ik kijk als iemand zegt: \'lach eens spontaan\'';

  @override
  String get captionMatchPrompt30 =>
      'De foto waar ik nooit mijn akkoord voor gegeven heb';

  @override
  String get captionMatchPrompt31 =>
      'Top 10 momenten één seconde voor totale chaos';

  @override
  String get captionMatchPrompt32 =>
      'Kader dit meesterwerk in en hang het in het museum';

  @override
  String get captionMatchPrompt33 =>
      'Wat de camera op mijn laptop ziet als ik werk';

  @override
  String get captionMatchPrompt34 =>
      'Het bewijs dat buitenaards leven onze straat overslaat';

  @override
  String get captionMatchPrompt35 =>
      'Wat er gebeurt na \'kom, we drinken er rap eentje\'';

  @override
  String get captionMatchPrompt36 =>
      'De taxichauffeur na deze rit: één ster zonder twijfel';

  @override
  String get captionMatchPrompt37 =>
      'POV: op zondagochtend vol angst je filmrol openen';

  @override
  String get captionMatchPrompt38 =>
      'Waarom niemand mij nog de muziek laat kiezen op café';

  @override
  String get captionMatchPrompt39 =>
      'Mijn grootste red flag haarscherp op camera';

  @override
  String get captionMatchPrompt40 =>
      'Het laatste beeld voor mijn ex mij blokkeerde';

  @override
  String get captionMatchPrompt41 =>
      'Wat ik om 02:00 stuur vs. waar ik om 10:00 spijt van heb';

  @override
  String get captionMatchPrompt42 =>
      'Dit belandt vroeg of laat in mijn rechtszaak';

  @override
  String get captionMatchPrompt43 =>
      'Hoe een \'rustig etentje\' om 04:00 \'s nachts eindigde';

  @override
  String get captionMatchPrompt44 =>
      'POV: je vrienden hebben je geheime account gevonden';

  @override
  String get captionMatchPrompt45 =>
      'De sfeer zodra iemand roept: \'rondje is van mij!\'';

  @override
  String get captionMatchPrompt46 =>
      'Mijn beschermengel die het precies op dit moment opgeeft';

  @override
  String get captionMatchPrompt47 =>
      'Waarom mijn naam in stilte valt in de groepschat';

  @override
  String get captionMatchPrompt48 =>
      'Ik die heel nuchter probeer te stappen langs de buitenwipper';

  @override
  String get captionMatchPrompt49 =>
      'Mijn exacte blik wanneer er een plateau shots aankomt';

  @override
  String get captionMatchPrompt50 =>
      'Wat het algoritme van datingapps jou probeert te besparen';

  @override
  String get captionMatchPrompt51 =>
      'Nul overlevingsinstinct, pure zelfoverschatting';

  @override
  String get captionMatchPrompt52 =>
      'De albumhoes van het meest chaotische jaar uit mijn leven';

  @override
  String get captionMatchPrompt53 =>
      'Het besef dat je dat berichtje naar de verkeerde chat stuurde';

  @override
  String get captionMatchPrompt54 =>
      'Hoe ik mijn zaterdagavond op maandag aan mijn baas uitleg';

  @override
  String get captionMatchPrompt55 =>
      'Ik die elke mogelijke waarschuwing vrolijk negeer';

  @override
  String get captionMatchPrompt56 =>
      'POV: zelfs de barman op café neemt nu je glas water af';

  @override
  String get captionMatchPrompt57 =>
      'De reden waarom ze ons niet meer binnenlaten in de karaoke';

  @override
  String get captionMatchPrompt58 =>
      'Mijn Tinderprofiel als ik voor één keer volledig eerlijk was';

  @override
  String get captionMatchPrompt59 =>
      'Wanneer iemand vraagt: \'en, was het gisteren plezant?\'';

  @override
  String get captionMatchPrompt60 =>
      'Deze foto schreeuwt gewoon om betere levenskeuzes';

  @override
  String get captionMatchPrompt61 =>
      'Ik die de rekening probeer te snappen na zes pintjes';

  @override
  String get captionMatchPrompt62 =>
      'Hoe \'ik ga vanavond op tijd naar huis\' echt is afgelopen';

  @override
  String get captionMatchPrompt63 =>
      'POV: je schermtijd en browser worden voorgelezen';

  @override
  String get captionMatchPrompt64 =>
      'De blik van iemand die duidelijk niet na twee glazen is gestopt';

  @override
  String get captionMatchPrompt65 =>
      'Waarom mijn buren mij elke zondag heel raar bekijken';

  @override
  String get captionMatchPrompt66 =>
      'Ik die een maat verdedig terwijl hij honderd procent fout zit';

  @override
  String get captionMatchPrompt67 =>
      'Wanneer de lichten in de zaal aangaan en de realiteit binnenkomt';

  @override
  String get captionMatchPrompt68 =>
      'De definitie van nul schaamte en heel foute trots';

  @override
  String get captionMatchPrompt69 =>
      'Dit is mijn officiële alibi, meneer de rechter';

  @override
  String get captionMatchPrompt70 =>
      'POV: om 07:00 de walk of shame terugstappen in dezelfde kleren';

  @override
  String get captionMatchPrompt71 =>
      'Wat mijn bedpartner ziet vanuit de slechtst mogelijke hoek';

  @override
  String get captionMatchPrompt72 =>
      'De uitstraling waardoor ik nog voor het dessert werd geghost';

  @override
  String get captionMatchPrompt73 =>
      'Mijn eerlijke reactie op \'kom af, er is niemand thuis\'';

  @override
  String get captionMatchPrompt74 =>
      'Het bewijs dat mijn browsergeschiedenis geheim moet blijven';

  @override
  String get captionMatchPrompt75 =>
      'Als je per ongeluk naar rechts swipet op iemand uit je eigen kring';

  @override
  String get captionMatchPrompt76 =>
      'De energie die ik breng na drie tequila zonder te eten';

  @override
  String get captionMatchPrompt77 =>
      'POV: stiekem checken wie er naast je ligt voor je tanden poetst';

  @override
  String get captionMatchPrompt78 =>
      'Deze ene foto alleen al zou mijn therapeut doen schrikken';

  @override
  String get captionMatchPrompt79 =>
      'Wanneer iemand fluistert: \'normaal doe ik zoiets echt nooit\'';

  @override
  String get captionMatchPrompt80 =>
      'Mijn meest toxische kantje samengevat in één beeld';

  @override
  String get captionMatchPrompt81 =>
      'Hoe \'we hebben echt alleen wat gepraat en geknuffeld\' eruitzag';

  @override
  String get captionMatchPrompt82 =>
      'De blik vlak voor een heel fout nachtelijk berichtje';

  @override
  String get captionMatchPrompt83 =>
      'Waarom mijn datingprofiel om de haverklap gerapporteerd wordt';

  @override
  String get captionMatchPrompt84 =>
      'POV: je ontdekt hoe groot je Tinder-date in het echt is';

  @override
  String get captionMatchPrompt85 =>
      'Ik die spijt heb van elk pikant berichtje om 03:14 uur';

  @override
  String get captionMatchPrompt86 =>
      'Wat er gebeurt als het kaartje van de hotelkamer blokkeert';

  @override
  String get captionMatchPrompt87 =>
      'De allergrootste afknapper live op camera vastgelegd';

  @override
  String get captionMatchPrompt88 =>
      'De foto waar ik mijn ex heel netjes heb uitgesneden';

  @override
  String get captionMatchPrompt89 =>
      'Wanneer \'Netflix en chill\' letterlijk nul seconden Netflix betekent';

  @override
  String get captionMatchPrompt90 =>
      'Mijn laatste restje waardigheid dat stilletjes vertrekt';

  @override
  String get captionMatchPrompt91 =>
      'POV: voetstappen op de trap terwijl je vroeg probeert weg te sluipen';

  @override
  String get captionMatchPrompt92 =>
      'Waarom ik alleen date met mensen die mijn verleden niet kennen';

  @override
  String get captionMatchPrompt93 =>
      'Ik die een veel te stoute DM twee keer lees voor de zekerheid';

  @override
  String get captionMatchPrompt94 =>
      'Het gevoel wanneer een ongelooflijk foute versierzin toch werkte';

  @override
  String get captionMatchPrompt95 =>
      'Opgelet: na middernacht is elk greintje fatsoen verdwenen';

  @override
  String get captionMatchPrompt96 =>
      'Als je vlam na weken plots vraagt: \'wat zijn wij eigenlijk?\'';

  @override
  String get captionMatchPrompt97 =>
      'Dit beeld ruikt naar goedkope parfum en slechte beslissingen';

  @override
  String get captionMatchPrompt98 =>
      'POV: je opent per ongeluk je verborgen fotomap terwijl iemand meekijkt';

  @override
  String get captionMatchPrompt99 =>
      'Hoe mijn filmrol eruitziet voor een onderzoeksrechter';

  @override
  String get captionMatchPrompt100 =>
      'Ik die doe alsof dat helemaal deel van het voorspel was';

  @override
  String get captionMatchPrompt101 =>
      'De blik over het café heen vijf minuten voor sluitingstijd';

  @override
  String get captionMatchPrompt102 =>
      'Het bewijs dat ik altijd maar weer op grote red flags val';

  @override
  String get captionMatchPrompt103 =>
      'Wanneer je taxi net midden in het drama aankomt';

  @override
  String get captionMatchPrompt104 =>
      'Als mijn wildste geheim één foto op de voorpagina kreeg';

  @override
  String get roomThemeClassicPartyBlurb => 'Warm & speels';

  @override
  String get roomThemeMidnightArcadeBlurb => 'Donker & cyaan';

  @override
  String get roomThemeCyberNeonBlurb => 'Neonroze & paars';

  @override
  String get roomThemeRetroPolaroidBlurb => 'Crème & vintage';

  @override
  String get roomThemePubKroegBlurb => 'Goud & cafélicht';

  @override
  String get roomThemeInspectFull => 'Volledig scherm';

  @override
  String get roomThemeShowList => 'Thema\'s tonen';

  @override
  String get soundboardPreviewHint =>
      'Voorbeeldweergave: tik om te beluisteren. Met een Party Pass hoort iedereen ze live.';

  @override
  String get soundboardPreviewBadge => 'VOORBEELD';

  @override
  String get soundboardLobbyTitle => 'Live-soundboard';

  @override
  String soundboardUnlockButton(String price) {
    return 'Ontgrendel met Party Pass ($price)';
  }
}
