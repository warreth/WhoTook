import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/audio/game_audio_service.dart';
import '../../core/avatars.dart';
import '../../core/constants.dart';
import '../../core/distribution.dart';
import '../../core/links.dart';
import '../../core/media/photo_service.dart';
import '../../core/models/models.dart';
import '../../core/storage/profile_stats_service.dart';
import '../../core/theme/whotook_theme.dart';
import '../widgets/game_widgets.dart';
import '../../l10n/l10n.dart';
import '../../state/providers.dart';
import '../widgets/avatar_editor.dart';
import '../widgets/common.dart';
import '../widgets/game_background.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/safety_controls.dart';
import 'advanced_settings_screen.dart';
import 'demo_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const Duration _nameDebounceDelay = Duration(milliseconds: 300);

  final TextEditingController _name = TextEditingController();
  late final AppSettingsController _settings;
  Timer? _nameDebounce;
  String? _pendingName;
  List<AlbumSummary>? _albums;
  bool _albumError = false;
  int _aboutTaps = 0;

  @override
  void initState() {
    super.initState();
    _settings = ref.read(appSettingsProvider.notifier);
    unawaited(_loadSettings());
    unawaited(_loadAlbums());
  }

  /// The provider is still loading on the first frame, so the fields are filled
  /// once the stored values arrive instead of showing an empty box.
  Future<void> _loadSettings() async {
    final settings = await ref.read(appSettingsProvider.future);
    if (!mounted) return;
    _name.text = settings.nickname;
  }

  Future<void> _saveName(String value) async {
    _nameDebounce?.cancel();
    _nameDebounce = null;
    _pendingName = null;
    final name = value.trim();
    if (name.isEmpty) return;
    await _settings.apply((current) => current.copyWith(nickname: name));
  }

  /// Typing saves on its own; the field never depends on the keyboard submit.
  void _onNameChanged(String value) {
    _pendingName = value;
    _nameDebounce?.cancel();
    _nameDebounce = Timer(
      _nameDebounceDelay,
      () => unawaited(_saveName(value)),
    );
  }

  @override
  void dispose() {
    _nameDebounce?.cancel();
    final pending = _pendingName;
    if (pending != null) {
      final name = pending.trim();
      if (name.isNotEmpty) {
        unawaited(
          _settings.apply((current) => current.copyWith(nickname: name)),
        );
      }
    }
    _name.dispose();
    super.dispose();
  }

  void _openDemo() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const DemoScreen()));
  }

  Future<void> _loadAlbums({bool reset = false}) async {
    if (reset) {
      setState(() {
        _albumError = false;
        _albums = null;
      });
    }
    try {
      final albums = await ref.read(photoLibraryProvider).listAlbums();
      if (!mounted) return;
      setState(() => _albums = albums);
    } on Object {
      if (!mounted) return;
      setState(() => _albumError = true);
    }
  }

  /// Asks for photo access again before reloading, which is the only way a
  /// limited selection can be widened after onboarding.
  Future<void> _retryAlbums() async {
    final permission = await ref.read(photoLibraryProvider).requestPermission();
    if (!permission.hasAccess) {
      try {
        await PhotoManager.openSetting();
      } on Object {
        // Ignore on test hosts without photo_manager platform channels.
      }
      return;
    }
    await _loadAlbums(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final settings = ref.watch(appSettingsProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        backgroundColor: colors.bg,
        surfaceTintColor: Colors.transparent,
      ),
      body: GameBackdrop(
        mode: GameMode.classic,
        lobby: true,
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.s20),
            children: <Widget>[
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.nameLabel,
                  helperText: l10n.nameHelper,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.rControl),
                  ),
                ),
                onChanged: _onNameChanged,
                onSubmitted: (value) => unawaited(_saveName(value)),
              ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.avatar),
              AvatarEditor(
                avatar: normalizeAvatar(settings?.avatar),
                photoBase64: settings?.avatarPhoto,
                onChanged: (avatar, photo) => unawaited(
                  _settings.apply(
                    (current) => current.copyWith(
                      avatar: avatar,
                      avatarPhoto: photo,
                      clearAvatarPhoto: photo == null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              const _ProfileStatsCard(),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.theme),
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (final preference in ThemePreference.values)
                      ListTile(
                        minTileHeight: 56,
                        title: Text(switch (preference) {
                          ThemePreference.system => l10n.themeSystem,
                          ThemePreference.light => l10n.themeLight,
                          ThemePreference.dark => l10n.themeDark,
                        }, style: const TextStyle(fontSize: 14)),
                        trailing: Icon(
                          (settings?.themePreference ??
                                      ThemePreference.system) ==
                                  preference
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          size: 18,
                          color: colors.ink2,
                        ),
                        onTap: () => unawaited(
                          _settings.apply(
                            (current) =>
                                current.copyWith(themePreference: preference),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.gameFeel),
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      value: settings?.musicEnabled ?? false,
                      onChanged: (value) {
                        unawaited(
                          _settings.apply(
                            (current) => current.copyWith(musicEnabled: value),
                          ),
                        );
                        unawaited(
                          GameAudioService.instance.setMusicEnabled(value),
                        );
                      },
                      title: Text(
                        l10n.music,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        l10n.musicBody,
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    SwitchListTile(
                      value: settings?.soundEnabled ?? true,
                      onChanged: (value) {
                        unawaited(
                          _settings.apply(
                            (current) => current.copyWith(soundEnabled: value),
                          ),
                        );
                        GameAudioService.instance.isSfxMuted = !value;
                        if (value) {
                          unawaited(GameAudioService.instance.tapUp());
                        }
                      },
                      title: Text(
                        l10n.soundEffects,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        l10n.soundEffectsBody,
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    SwitchListTile(
                      value: settings?.hapticsEnabled ?? true,
                      onChanged: (value) {
                        unawaited(
                          _settings.apply(
                            (current) =>
                                current.copyWith(hapticsEnabled: value),
                          ),
                        );
                        GameHaptics.instance.enabled = value;
                        if (value) unawaited(GameHaptics.instance.selection());
                      },
                      title: Text(
                        l10n.memeHaptics,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        l10n.memeHapticsBody,
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    SwitchListTile(
                      value: settings?.enhancedAnimations ?? true,
                      onChanged: (value) => unawaited(
                        _settings.apply(
                          (current) =>
                              current.copyWith(enhancedAnimations: value),
                        ),
                      ),
                      title: Text(
                        l10n.betterAnimations,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        l10n.betterAnimationsBody,
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.language),
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (final language in AppLanguage.values)
                      ListTile(
                        minTileHeight: 56,
                        title: Text(switch (language) {
                          AppLanguage.system => l10n.languageSystem,
                          AppLanguage.english => l10n.languageEnglish,
                          AppLanguage.dutch => l10n.languageDutch,
                        }, style: const TextStyle(fontSize: 14)),
                        trailing: Icon(
                          (settings?.language ?? AppLanguage.system) == language
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          size: 18,
                          color: colors.ink2,
                        ),
                        onTap: () => unawaited(
                          _settings.apply(
                            (current) => current.copyWith(language: language),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(
                l10n.privateAlbums,
                trailing: Text(
                  l10n.excludedCount(settings?.excludedAlbumIds.length ?? 0),
                  style: tabularFigures(
                    TextStyle(fontSize: 12, color: colors.ink3),
                  ),
                ),
              ),
              Text(
                l10n.privateAlbumsBody,
                style: TextStyle(fontSize: 13, color: colors.ink2, height: 1.4),
              ),
              const SizedBox(height: AppSpacing.s12),
              if (_albumError)
                SurfaceCard(
                  child: EmptyState(
                    title: l10n.albumListUnavailable,
                    body: l10n.albumListUnavailableBody,
                    actionLabel: l10n.retry,
                    onAction: () => unawaited(_retryAlbums()),
                  ),
                )
              else if (_albums == null)
                SurfaceCard(
                  child: Row(
                    children: <Widget>[
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.ink3,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Text(l10n.readingAlbums),
                    ],
                  ),
                )
              else if (_albums!.isEmpty)
                SurfaceCard(
                  child: EmptyState(
                    title: l10n.noAlbums,
                    body: l10n.noAlbumsBody,
                    actionLabel: l10n.allowPhotoAccess,
                    onAction: () => unawaited(_retryAlbums()),
                  ),
                )
              else
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ListTile(
                        minTileHeight: 60,
                        leading: const Icon(
                          Icons.photo_library_outlined,
                          size: 20,
                        ),
                        title: Text(
                          l10n.managePrivateAlbums,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          '${l10n.albumsTotalCount(_albums!.length)} · ${l10n.excludedCount(settings?.excludedAlbumIds.length ?? 0)}',
                          style: TextStyle(fontSize: 12, color: colors.ink2),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        onTap: () => unawaited(
                          _openPrivateAlbumsSheet(context, _albums!),
                        ),
                      ),
                      if ((settings?.excludedAlbumIds ?? const <String>{})
                          .isNotEmpty) ...<Widget>[
                        Divider(height: 1, color: colors.hairline),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s16,
                            AppSpacing.s12,
                            AppSpacing.s16,
                            AppSpacing.s12,
                          ),
                          child: Builder(
                            builder: (context) {
                              final excludedIds = settings!.excludedAlbumIds;
                              final matched = _albums!
                                  .where((a) => excludedIds.contains(a.id))
                                  .toList(growable: false);
                              final shown = matched.take(5).toList();
                              final extraCount =
                                  excludedIds.length - shown.length;
                              return Wrap(
                                spacing: AppSpacing.s8,
                                runSpacing: AppSpacing.s8,
                                children: <Widget>[
                                  for (final album in shown)
                                    InputChip(
                                      label: Text(
                                        album.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      onDeleted: () => unawaited(
                                        _settings.apply((current) {
                                          final next = Set<String>.of(
                                            current.excludedAlbumIds,
                                          )..remove(album.id);
                                          return current.copyWith(
                                            excludedAlbumIds: next,
                                          );
                                        }),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  if (extraCount > 0)
                                    ActionChip(
                                      label: Text(
                                        '+$extraCount',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      onPressed: () => unawaited(
                                        _openPrivateAlbumsSheet(
                                          context,
                                          _albums!,
                                        ),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.onlineRelay),
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  minTileHeight: 64,
                  leading: const Icon(Icons.tune, size: 20),
                  title: Text(
                    l10n.advancedSettings,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    l10n.advancedSettingsBody,
                    style: TextStyle(fontSize: 12, color: colors.ink2),
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => unawaited(
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdvancedSettingsScreen(),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.helpAndLegal),
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    const ReportIssueButton(tile: true),
                    Divider(height: 1, color: colors.hairline),
                    ListTile(
                      minTileHeight: 56,
                      leading: const Icon(Icons.outlined_flag, size: 20),
                      title: Text(
                        l10n.reportContent,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        l10n.reportBody(kSupportEmail),
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                      onTap: () => unawaited(showReportBlockSheet(context)),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    ListTile(
                      minTileHeight: 56,
                      leading: const Icon(Icons.block_outlined, size: 20),
                      title: Text(
                        l10n.blockedPlayersTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        l10n.blockedPlayersCount(
                          settings?.blockedPlayerNames.length ?? 0,
                        ),
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () => unawaited(showBlockedPlayersSheet(context)),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    ListTile(
                      minTileHeight: 56,
                      leading: const Icon(Icons.mail_outline, size: 20),
                      title: Text(
                        l10n.support,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        kSupportEmail,
                        style: TextStyle(fontSize: 12, color: colors.ink2),
                      ),
                      onTap: () => unawaited(openSupport(context)),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    ListTile(
                      minTileHeight: 56,
                      leading: const Icon(Icons.gavel_outlined, size: 20),
                      title: Text(
                        l10n.termsAndRules,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onTap: () => unawaited(openExternal(context, kTermsUrl)),
                    ),
                    Divider(height: 1, color: colors.hairline),
                    ListTile(
                      minTileHeight: 56,
                      leading: const Icon(Icons.privacy_tip_outlined, size: 20),
                      title: Text(
                        l10n.privacy,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onTap: () =>
                          unawaited(openExternal(context, kPrivacyUrl)),
                    ),
                    if (isDirectBuild) ...<Widget>[
                      Divider(height: 1, color: colors.hairline),
                      ListTile(
                        minTileHeight: 56,
                        leading: Icon(
                          Icons.favorite_outline,
                          size: 20,
                          color: colors.accent,
                        ),
                        title: Text(
                          l10n.supportDevelopment,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          l10n.supportDevelopmentBody,
                          style: TextStyle(fontSize: 12, color: colors.ink2),
                        ),
                        trailing: const Icon(Icons.open_in_new, size: 16),
                        onTap: () =>
                            unawaited(openExternal(context, kSponsorsUrl)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              SectionLabel(l10n.about),
              Divider(color: colors.hairline, height: 1),
              const SizedBox(height: AppSpacing.s12),
              Text(
                l10n.openSource,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.ink2,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              GestureDetector(
                onTap: () {
                  _aboutTaps += 1;
                  if (_aboutTaps >= 7) {
                    _aboutTaps = 0;
                    _openDemo();
                  }
                },
                child: Text(
                  l10n.trademark,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.ink3,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatsCard extends StatefulWidget {
  const _ProfileStatsCard();

  @override
  State<_ProfileStatsCard> createState() => _ProfileStatsCardState();
}

class _ProfileStatsCardState extends State<_ProfileStatsCard> {
  ProfileStats? _stats;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final loaded = await ProfileStatsService.instance.load();
    if (!mounted) return;
    setState(() => _stats = loaded);
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final stats = _stats ?? const ProfileStats();
    final fastest = stats.fastestGuessMs == null
        ? '—'
        : '${(stats.fastestGuessMs! / 1000).toStringAsFixed(1)}s';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionLabel(l10n.profileStatsTitle),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatPill(
                      label: l10n.statGames,
                      value: '${stats.gamesPlayed}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: _StatPill(
                      label: l10n.statWins,
                      value: '${stats.wins}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: _StatPill(
                      label: l10n.statFastest,
                      value: fastest,
                    ),
                  ),
                ],
              ),
              if (stats.bestScore > 0 || stats.longestStreak >= 2) ...<Widget>[
                const SizedBox(height: AppSpacing.s8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _StatPill(
                        label: l10n.statBestScore,
                        value: '${stats.bestScore}',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: _StatPill(
                        label: l10n.longestStreak,
                        value: l10n.awardStreak(stats.longestStreak),
                      ),
                    ),
                  ],
                ),
              ],
              if (stats.unlockedBadges.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.s12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final badge in stats.unlockedBadges.toList()..sort())
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: GamePalette.gold.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: GamePalette.goldInk,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          switch (badge) {
                            'champion' => l10n.champion,
                            'quickestDraw' => l10n.quickestDraw,
                            'unstoppable' => l10n.longestStreak,
                            'masterOfMystery' => l10n.masterOfMystery,
                            'paparazzi' => l10n.paparazzi,
                            'smoothPlanter' => l10n.smoothPlanter,
                            'crowdFavorite' => l10n.crowdFavorite,
                            _ => badge,
                          },
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: colors.raised,
        borderRadius: BorderRadius.circular(AppRadii.rControl),
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: colors.ink2),
          ),
        ],
      ),
    );
  }
}

Future<void> _openPrivateAlbumsSheet(
  BuildContext context,
  List<AlbumSummary> albums,
) {
  final container = ProviderScope.containerOf(context, listen: false);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: _PrivateAlbumsSheet(albums: albums),
    ),
  );
}

class _PrivateAlbumsSheet extends ConsumerStatefulWidget {
  const _PrivateAlbumsSheet({required this.albums});

  final List<AlbumSummary> albums;

  @override
  ConsumerState<_PrivateAlbumsSheet> createState() =>
      _PrivateAlbumsSheetState();
}

class _PrivateAlbumsSheetState extends ConsumerState<_PrivateAlbumsSheet> {
  final TextEditingController _search = TextEditingController();
  bool _excludedOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final settingsCtrl = ref.read(appSettingsProvider.notifier);
    final excluded =
        ref.watch(appSettingsProvider).value?.excludedAlbumIds ??
        const <String>{};
    final query = _search.text.trim().toLowerCase();

    final filtered = widget.albums.where((album) {
      if (_excludedOnly && !excluded.contains(album.id)) return false;
      if (query.isNotEmpty && !album.name.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final aEx = excluded.contains(a.id);
        final bEx = excluded.contains(b.id);
        if (aEx != bEx) return aEx ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SizedBox(
      height: maxHeight,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s20,
                0,
                AppSpacing.s12,
                AppSpacing.s8,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.privateAlbums,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (excluded.isNotEmpty)
                    TextButton(
                      onPressed: () => unawaited(
                        settingsCtrl.apply(
                          (current) =>
                              current.copyWith(excludedAlbumIds: <String>{}),
                        ),
                      ),
                      child: Text(l10n.clearExcludedAlbums),
                    ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 22),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchAlbumsHint,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.close,
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear, size: 18),
                        ),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.rControl),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s20,
                AppSpacing.s8,
                AppSpacing.s20,
                AppSpacing.s8,
              ),
              child: Wrap(
                spacing: AppSpacing.s8,
                children: <Widget>[
                  ChoiceChip(
                    label: Text(
                      '${l10n.allAlbumsFilter} (${widget.albums.length})',
                    ),
                    selected: !_excludedOnly,
                    onSelected: (_) => setState(() => _excludedOnly = false),
                  ),
                  ChoiceChip(
                    label: Text(
                      '${l10n.excludedAlbumsOnly} (${excluded.length})',
                    ),
                    selected: _excludedOnly,
                    onSelected: (_) => setState(() => _excludedOnly = true),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.hairline),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s24),
                        child: Text(
                          l10n.noMatchingAlbums,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: colors.ink2),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final album = filtered[index];
                        final checked = excluded.contains(album.id);
                        return CheckboxListTile(
                          value: checked,
                          onChanged: (value) {
                            unawaited(
                              settingsCtrl.apply((current) {
                                final next = Set<String>.of(
                                  current.excludedAlbumIds,
                                );
                                if (value ?? false) {
                                  next.add(album.id);
                                } else {
                                  next.remove(album.id);
                                }
                                return current.copyWith(excludedAlbumIds: next);
                              }),
                            );
                          },
                          title: Text(
                            album.name,
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            l10n.photosCount(album.assetCount),
                            style: TextStyle(fontSize: 12, color: colors.ink3),
                          ),
                          controlAffinity: ListTileControlAffinity.trailing,
                          dense: true,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
