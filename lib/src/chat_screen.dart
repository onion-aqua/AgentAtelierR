import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';

import 'app_audio_player.dart';
import 'android_companion_runtime.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:spine_flutter/spine_flutter.dart' hide Color;

import 'ai_services.dart';
import 'qwen_tts_config.dart';
import 'fish_mcp_protocol.dart';
import 'fish_mcp_service.dart';
import 'fish_mcp_sentence_timing.dart';
import 'continuous_asmr_page.dart';
import 'auxiliary_llm_tasks.dart';
import 'performance_planner.dart';
import 'independent_performance_tools.dart';
import 'motion_recipe.dart';
import 'motion_playback_timing.dart';
import 'speech_planner.dart';
import 'speech_performance_dispatch.dart';
import 'app_controller.dart';
import 'conversation_collection_store.dart';
import 'conversation_motion_policy.dart';
import 'swipe_collection_selection.dart';
import 'voice_playback_progress.dart';
import 'narration_composer_fields.dart';
import 'npc_messages_page.dart';
import 'npc_chat_contacts.dart';
import 'npc_contact_requests.dart';
import 'app_theme.dart';
import 'app_localization.dart';
import 'dialogue_language_guard.dart';
import 'attachment_thumbnail_store.dart';
import 'image_food_invitation.dart';
import 'image_generation_intent.dart';
import 'image_generation_prompt.dart';
import 'image_generation_config.dart';
import 'image_generation_manager_page.dart';
import 'image_generation_service.dart';
import 'image_generation_store.dart';
import 'audio_envelope.dart';
import 'realtime_call/call_session.dart';
import 'realtime_call/call_page.dart';
import 'realtime_call/call_settings.dart';
import 'realtime_call/call_audio_priority.dart';
import 'realtime_call/main_chat_voice_panel.dart';
import 'platform_capabilities.dart';
import 'virtual_phone_wallpaper_image.dart';
import 'speech_envelope_loader.dart';
import 'speech_media_probe.dart';
import 'speech_file_playback.dart';
import 'speech_loudness.dart';
import 'tts_spatial_settings.dart';
import 'character_speech_driver.dart';
import 'character_startup_sleep.dart';
import 'character_status_panel.dart';
import 'status_numeric_edit_gate.dart';
import 'character_status_silhouette.dart';
import 'body_sensitivity.dart';
import 'character_wake_performance.dart';
import 'cold_start_wake_button.dart';
import 'character_resource_behavior.dart';
import 'character_lipsync.dart';
import 'character_motion_dynamics.dart';
import 'character_motion_layers.dart';
import 'character_motion_semantics.dart';
import 'character_track_transition.dart';
import 'character_idle_behavior.dart';
import 'character_posture.dart';
import 'memory_refresh_gate.dart';
import 'mimo_tts_client.dart';
import 'protected_character_assets.dart';
import 'device_agent_tools.dart';
import 'character_appearance.dart';
import 'character_runtime_profile.dart';
import 'local_skin_store.dart';
import 'llm_dialogue_signal.dart';
import 'character_catalog.dart';
import 'character_camera.dart';
import 'character_expression.dart';
import 'character_gaze.dart';
import 'scene_backdrop_bounds.dart';
import 'character_performance.dart';
import 'character_performance_queue.dart';
import 'chat_segments.dart';
import 'chat_bubble.dart';
import 'chat_bubble_menu.dart';
import 'chat_glass_surface.dart';
import 'chat_long_message.dart';
import 'chat_message_edge_transition.dart';
import 'frame_rate_controller.dart';
import 'glass_ui.dart';
import 'local_save_dialog.dart';
import 'relay/relay_chat_page.dart';
import 'relay/relay_service.dart';
import 'shop_screen.dart';
import 'world_map_screen.dart';
import 'alchemy_screen.dart';
import 'mission_screen.dart';
import 'alarm_screen.dart';
import 'settings_screen.dart';
import 'stage_environment_catalog.dart';
import 'runtime_log.dart';
import 'ryza_loading_indicator.dart';
import 'tap_reaction.dart';
import 'tts_text_normalizer.dart';
import 'tts_duration_guard.dart';
import 'tts_audio_quality.dart';
import 'speech_preparation.dart';
import 'local_tts_client.dart';
import 'local_tts_models.dart';
import 'appearance_picker_page.dart';
import 'character_spine_view.dart';
import 'character_face_pull_rig.dart';
import 'character_touch_physics_rig.dart';
import 'virtual_phone.dart';
import 'virtual_phone_wallpaper_page.dart';
import 'update/update_runtime.dart';
import 'update/resource_resolver.dart';
import 'update/resource_audio.dart';

extension SceneTimeIcon on SceneTime {
  IconData get icon => switch (this) {
    SceneTime.morning => Icons.wb_twilight_outlined,
    SceneTime.afternoon => Icons.light_mode_outlined,
    SceneTime.evening => Icons.wb_twilight,
    SceneTime.night => Icons.dark_mode_outlined,
  };
}

String _mimeTypeForFile(String name) {
  final extension = name.split('.').last.toLowerCase();
  return switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'pdf' => 'application/pdf',
    'txt' => 'text/plain',
    'md' => 'text/markdown',
    'csv' => 'text/csv',
    'json' => 'application/json',
    'doc' => 'application/msword',
    'docx' =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls' => 'application/vnd.ms-excel',
    'xlsx' =>
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt' => 'application/vnd.ms-powerpoint',
    'pptx' => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    _ => 'application/octet-stream',
  };
}

Rect conversationPanelBounds({
  required Size viewport,
  required double keyboardInset,
  required double fraction,
  bool fullscreen = false,
  bool edgeToEdge = false,
}) {
  final width = max(0.0, viewport.width);
  final height = max(0.0, viewport.height);
  final inset = keyboardInset.clamp(0.0, height).toDouble();
  final margin = fullscreen || edgeToEdge
      ? 0.0
      : min(8.0, (height - inset) / 4);
  final available = max(0.0, height - inset - margin);
  final compact = width < 360 || height < 500;
  final maxHeight = min(available, height * (compact ? 0.85 : 0.68));
  final panelHeight = fullscreen
      ? available
      : (height * fraction).clamp(min(176.0, maxHeight), maxHeight).toDouble();
  final side = fullscreen || edgeToEdge
      ? 0.0
      : (width >= 720 ? 18.0 : (compact ? 6.0 : 10.0));
  final panelWidth = fullscreen || edgeToEdge
      ? width
      : min(width >= 720 ? 540.0 : width, max(0.0, width - side * 2));
  return Rect.fromLTWH(
    width - side - panelWidth,
    height - inset - margin - panelHeight,
    panelWidth,
    panelHeight,
  );
}

double conversationPanelFractionForText({
  required String text,
  required double viewportWidth,
  required double viewportHeight,
  required bool isWide,
  int segmentCount = 1,
  bool hasAttachments = false,
  bool hasImageAttachments = false,
  bool isReplying = false,
}) {
  final charactersPerLine = isWide ? 52 : max(16, (viewportWidth / 18).floor());
  final wrappedLines = text
      .split('\n')
      .fold<int>(
        0,
        (sum, line) => sum + max(1, (line.length / charactersPerLine).ceil()),
      );
  final visibleLines = wrappedLines.clamp(1, 12);
  final separatorHeight = max(0, segmentCount - 1) * 17.0;
  final targetHeight =
      184.0 +
      visibleLines * 20.0 +
      separatorHeight +
      12.0 +
      (hasAttachments ? (hasImageAttachments ? 108.0 : 42.0) : 0.0) +
      (isReplying ? 32.0 : 0.0);
  final availableHeight = viewportHeight.clamp(480.0, 1200.0);
  return (targetHeight / availableHeight).clamp(0.22, 0.68);
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    this.pageActive = true,
    this.pauseCharacterAnimation = false,
    super.key,
    required this.controller,
    required this.onMenuPressed,
    required this.onShopPressed,
    this.relayService,
    required this.hideUi,
    this.onFullscreenChanged,
    this.onCharacterReady,
    this.onCharacterLoadFailed,
    this.imageGenerationService,
    this.imageGenerationStore,
    this.aiClient,
    this.secretStore,
    this.fishMcpService,
    this.imageThumbnailer,
    this.updateRuntime,
    this.sceneBackground,
  });

  final AppController controller;
  final VoidCallback onMenuPressed;
  final VoidCallback onShopPressed;
  final RelayService? relayService;
  final bool hideUi;
  final ValueChanged<bool>? onFullscreenChanged;
  final VoidCallback? onCharacterReady;
  final VoidCallback? onCharacterLoadFailed;

  /// Optional image dependencies keep widget tests offline. Production callers
  /// use the controller-owned store and the default network service.
  final ImageGenerationService? imageGenerationService;
  final ImageGenerationStore? imageGenerationStore;
  final OpenAiCompatibleClient? aiClient;
  final SecretStore? secretStore;
  final FishMcpService? fishMcpService;
  final Future<Uint8List?> Function(Uint8List bytes)? imageThumbnailer;
  final UpdateRuntime? updateRuntime;

  /// Replaces the native scene layer for embedded hosts and widget tests.
  final Widget? sceneBackground;
  final bool pageActive;
  final bool pauseCharacterAnimation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _PreparedSpeech {
  const _PreparedSpeech({
    required this.path,
    required this.envelope,
    required this.usedFishMcp,
    required this.mcpSentencePauseMs,
  });

  final String path;
  final AudioAmplitudeEnvelope? envelope;
  final bool usedFishMcp;
  final int mcpSentencePauseMs;
}

class _SuspendedMotionGroup {
  const _SuspendedMotionGroup({
    required this.group,
    required this.remaining,
    required this.trackTimes,
    required this.tracks,
  });

  final CharacterMotionGroup group;
  final Duration remaining;
  final Map<int, double> trackTimes;
  final Set<int> tracks;
}

class _CachedSpeechSegment {
  const _CachedSpeechSegment({
    this.text = '',
    this.speaker = ChatSpeaker.ryza,
    this.speakerOrdinal,
    this.expressionIntensity = 'normal',
    required this.path,
    required this.envelope,
    required this.expression,
    required this.action,
    this.posture,
    this.motionGroupIds = const [],
    this.usedFishMcp = false,
    this.mcpSentencePauseMs = 0,
  });

  final String path;
  final String text;
  final ChatSpeaker speaker;
  final int? speakerOrdinal;
  final String expressionIntensity;
  final AudioAmplitudeEnvelope? envelope;
  final CharacterExpression? expression;
  final CharacterAction? action;
  final String? posture;
  final List<String> motionGroupIds;
  final bool usedFishMcp;
  final int mcpSentencePauseMs;

  _CachedSpeechSegment withPerformance(RyzaPerformanceSegment segment) =>
      _CachedSpeechSegment(
        text: text,
        speaker: speaker,
        speakerOrdinal: speakerOrdinal,
        path: path,
        envelope: envelope,
        expression: segment.expression,
        expressionIntensity: segment.expressionIntensity,
        action: segment.action,
        posture: segment.posture,
        motionGroupIds: segment.motionGroupIds,
        usedFishMcp: usedFishMcp,
        mcpSentencePauseMs: mcpSentencePauseMs,
      );
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _audioPlayer = AppAudioPlayer();
  final _effectPlayer = AppAudioPlayer();
  final _companionRuntime = AndroidCompanionRuntime.instance;
  bool _companionStopped = false;
  late final _aiClient =
      widget.aiClient ??
      OpenAiCompatibleClient(
        contextToolExecutor: (name, args) async =>
            widget.controller.queryContextTool(name, args),
        agentToolExecutor: const DeviceAgentTools().execute,
      );
  final _fishAudioClient = FishAudioClient();
  late final _imageGenerationService =
      widget.imageGenerationService ?? ImageGenerationService();
  final Map<String, ImageGenerationCancellationToken>
  _imageGenerationCancellations = {};
  FishMcpService get _fishMcpService =>
      widget.fishMcpService ?? FishMcpService.instance;
  final _dashScopeTtsClient = DashScopeTtsClient();
  final _genericTtsClient = GenericTtsClient();
  final _mimoTtsClient = MimoTtsClient();
  late final _secretStore = widget.secretStore ?? const SecretStore();
  ImageGenerationStore get _imageGenerationStore =>
      widget.imageGenerationStore ?? widget.controller.imageGenerationStore;
  final _inputController = TextEditingController();
  final _narrationInputController = TextEditingController();
  final _narrationBottomInputController = TextEditingController();
  final _scrollController = ScrollController();
  final _latestAssistantMessageKey = GlobalKey();
  String? _latestReplyMessageId;
  final _random = Random();
  SpineWidgetController? _spineController;
  late Future<ProtectedCharacterAssetBundle> _appearanceBundleFuture;
  late final SpineWidgetController _seatObjectController;
  late CharacterAppearance _appearance;
  late String _activeCharacterId;
  bool _staticPortraitReady = false;
  bool _wasAwaitingWake = false;
  bool get _awaitingWake => widget.controller.characterAwaitingWake;
  final _startupSleepMotion = CharacterStartupSleepMotion();
  CharacterWakePerformance? _wakePerformance;
  Timer? _staticWakeTimer;
  bool _waking = false;
  bool _wakeCompletionScheduled = false;
  CharacterRuntimeProfile get _activeCharacterProfile =>
      characterRuntimeProfileById(_activeCharacterId);
  bool get _usesProtectedSpine =>
      _activeCharacterProfile.renderMode == CharacterRenderMode.protectedSpine;
  Timer? _idleTimer;
  Timer? _tapReactionTimer;
  Timer? _microMotionTimer;
  Timer? _facialDetailTimer;
  Timer? _blinkTimer;
  Timer? _blinkRestoreTimer;
  Timer? _suggestionQuotaTimer;
  StreamSubscription<Duration>? _audioPositionSubscription;
  String? _currentIdleAnimation;
  String? _activePoseType;
  final _postureState = CharacterPostureState();

  String get _sittingId =>
      _appearance.isStanding ? 'standing' : _postureState.sittingId;

  CharacterMotionGroup? get _crossLeggedGroup => crossLeggedPostureGroup(
    _motionGroups,
    standing: _appearance.isStanding,
    pose: _currentIdleAnimation,
    hasAnimation: (name) =>
        _spineController?.skeletonData.findAnimation(name) != null,
  );

  void _selectPosture(String id, {bool byUser = false}) {
    final group = _crossLeggedGroup;
    if (_awaitingWake ||
        !_spineReady ||
        _tapReactionActive ||
        _appearance.isStanding) {
      return;
    }
    if (!_postureState.select(
      id,
      supported: id == 'sitting_normal' || group != null,
      byUser: byUser,
    )) {
      return;
    }
    _clearPerformanceQueue();
    _resetMotionOverlays(mixDuration: 0.6);
    final state = _spineController!.animationState;
    if (id == 'sitting_agura') {
      state.setAnimationByName(3, group!.animation1, true)
        ..setMixBlend(MixBlend.replace)
        ..setAlpha(group.alpha1)
        ..setTimeScale(group.speed1)
        ..setMixDuration(max(0.6, group.blendTime));
    } else {
      state.setEmptyAnimation(3, 0.6);
    }
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: const Duration(seconds: 2),
    );
  }

  bool _spineReady = false;
  bool _isReplying = false;
  late final RealtimeCallController _calls;
  bool _mainVoiceVisible = false;
  bool _callWasActive = false;
  CallUiPhase _lastCallUiPhase = CallUiPhase.idle;
  bool _isContinuing = false;
  bool _isSuggestingReply = false;
  bool _isCharacterSpeaking = false;
  bool _tapReactionActive = false;
  Offset? _gazePointer;
  DateTime? _gazeStartedAt;
  bool _gazeHeld = false;
  final _bodyGaze = CharacterBodyGaze();
  final _facePull = CharacterFacePullRig();
  final _touchPhysics = CharacterTouchPhysicsRig();
  CharacterExpression _currentExpression = CharacterExpression.neutral;
  CharacterFacialDetail? _activeFacialDetail;
  CharacterResourceBehavior _resourceBehavior = CharacterResourceBehavior.parse(
    '{}',
  );
  ResourceExpressionSet? _activeResourceExpression;
  String? _eyeEntrance;
  List<String> _activeResourceEffects = const [];
  bool _speechBlinkClosed = false;
  CharacterBlinkBeat _blinkBeat = const CharacterBlinkBeat(
    gap: 3,
    closedFor: 0.12,
    fast: false,
  );
  DateTime? _motionBusyUntil;
  String? _activeMotionGroupId;
  final _motionLayers = CharacterMotionLayers();
  final _motionReleaseTimers = <int, Timer>{};
  final _ambientMotionTokens = <int>{};
  final _activeMotionVariants = <int, CharacterMotionGroup>{};
  List<_SuspendedMotionGroup> _tapSuspendedMotions = const [];
  int _tapSuspendedMotionLoadGeneration = 0;
  String? _windAnimationName;
  CharacterWindEnvelope _windEnvelope = CharacterWindEnvelope();
  // 0 base, 1 tap, 2–10 gestures, 11–16 face. Wind never owns pose bones.
  static const _windTrack = 17;
  List<CharacterMotionGroup> _motionGroups = const [];
  List<MotionRecipe> _motionRecipes = const [];
  Map<String, String> _motionRecipeDescriptions = const {};
  Set<String> _recipeAnimationNames = const {};
  CharacterPerformancePromptContext? _cachedPerformancePromptContext;
  String? _cachedPerformancePose;
  CharacterExpression? _cachedPerformanceExpression;
  String? _cachedPerformanceIntensity;
  final List<String> _recentAmbientGroupIds = <String>[];
  final _lastVariantsByGroup = <String, CharacterMotionGroup>{};
  int _motionLoadGeneration = 0;
  DateTime? _lastSemanticActionAt;
  DateTime? _lastConversationLegAt;
  final Stopwatch _speechStopwatch = Stopwatch();
  AudioAmplitudeEnvelope? _activeSpeechEnvelope;
  CharacterLipSyncDynamics? _lipSyncDynamics;
  TrackEntry? _lipSyncEntry;
  double _currentSpeechEnergy = 0;
  CharacterPerformanceDirector _performanceDirector =
      CharacterPerformanceDirector(CharacterPerformanceProfile.fallback());
  final Stopwatch _positionClock = Stopwatch();
  Duration _playbackPosition = Duration.zero;
  bool _syntheticSpeech = false;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  final Map<String, ({double x, double y, double rotation})> _rigBase = {};
  Skeleton? _cachedRigSkeleton;
  CharacterPerformanceProfile? _cachedRigProfile;
  final Map<String, Bone> _rigBones = {};
  int _speechPlaybackGeneration = 0;
  SpeechPerformancePlayback? _dialoguePerformancePlayback;
  Completer<void>? _speechCancellation;
  final Set<String> _temporarySpeechPaths = <String>{};
  List<_CachedSpeechSegment> _lastSpeech = const [];
  String? _lastSpeechSource;
  String? _lastSpeechPerformance;
  bool _regeneratingSpeech = false;
  bool _selectingCollection = false;
  bool _savingCollection = false;
  final Map<String, Set<String>> _collectionSelection = {};
  Set<String> _availableCollectionVoices = {};

  bool _conversationIsCurrent(String characterId, int revision) =>
      mounted &&
      widget.controller.activeCharacterId == characterId &&
      widget.controller.dataRevision == revision;

  Future<void> _toggleCollection() async {
    if (_savingCollection) return;
    final characterId = widget.controller.activeCharacterId;
    final revision = widget.controller.dataRevision;
    setState(() => _savingCollection = true);
    try {
      final store = await ConversationCollectionStore.open(
        characterId: characterId,
      );
      if (!_conversationIsCurrent(characterId, revision)) return;
      if (!_selectingCollection) {
        final keys = await store.availableVoiceKeys();
        if (!_conversationIsCurrent(characterId, revision)) return;
        setState(() {
          _availableCollectionVoices = keys;
          _collectionSelection.clear();
          _selectingCollection = true;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.controller.interfaceLanguage.text(
                '右滑选择、左滑取消，已有语音会一并选中；完成后点击“保存收藏”。',
                'Swipe right to select or left to cancel. Cached audio is included; tap Save when done.',
                '右スワイプで選択、左で解除。保存済み音声も含めます。完了後に保存してください。',
              ),
            ),
          ),
        );
      } else {
        final selections = [
          for (final message in widget.controller.messages)
            if (_collectionSelection[message.collectionKey]?.isNotEmpty ??
                false)
              <String, dynamic>{
                'key': message.collectionKey,
                'text': _glassMessageText(message),
                'sourceText': message.text,
                'isUser': message.isUser,
                'saveText': _collectionSelection[message.collectionKey]!
                    .contains('text'),
                'saveVoice': _collectionSelection[message.collectionKey]!
                    .contains('voice'),
              },
        ];
        if (selections.isNotEmpty) {
          if (!_conversationIsCurrent(characterId, revision)) return;
          if (!mounted) return;
          final language = widget.controller.interfaceLanguage;
          var draftName = '';
          final formKey = GlobalKey<FormState>();
          final name = await showDialog<String>(
            context: context,
            builder: (dialogContext) {
              void save() {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, draftName.trim());
                }
              }

              return AlertDialog(
                title: Text(
                  language.text('收藏名称', 'Collection name', 'お気に入りの名前'),
                ),
                content: Form(
                  key: formKey,
                  child: TextFormField(
                    autofocus: true,
                    maxLength: 60,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: language.text(
                        '为这份收藏起个名字',
                        'Name this collection',
                        '名前を入力してください',
                      ),
                    ),
                    onChanged: (value) => draftName = value,
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? language.text(
                            '请输入收藏名称',
                            'Please enter a name',
                            '名前を入力してください',
                          )
                        : null,
                    onFieldSubmitted: (_) => save(),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(
                      language.text(
                        '取消收藏',
                        'Cancel collection',
                        'お気に入り登録をキャンセル',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: save,
                    child: Text(language.text('保存', 'Save', '保存')),
                  ),
                ],
              );
            },
          );
          if (!_conversationIsCurrent(characterId, revision)) return;
          if (name == null) {
            setState(() {
              _selectingCollection = false;
              _collectionSelection.clear();
            });
            return;
          }
          await store.collect(selections, name: name);
        }
        if (!_conversationIsCurrent(characterId, revision)) return;
        setState(() => _selectingCollection = false);
        if (selections.isNotEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.controller.interfaceLanguage.text(
                  '已保存至设置 → 数据管理 → 语音和文字收藏',
                  'Saved to Settings → Local data → Collections',
                  '設定 → データ管理 → お気に入りに保存しました',
                ),
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (_conversationIsCurrent(characterId, revision)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _savingCollection = false);
    }
  }

  int _motionGeneration = 0;
  int _replyGeneration = 0;
  ({
    NpcContactRequest request,
    String replyId,
    String characterId,
    int revision,
  })?
  _contactFollowUp;
  final _memoryRefreshGate = MemoryRefreshGate();
  final _longTermMemoryCooldown = MemoryBatchRetryCooldown();
  Future<void> Function()? _pendingMemoryRefresh;
  // A slow/invalid provider response must not make every following chat turn
  // send the same eight recent memories again.  This cooldown is deliberately
  // in-memory only: changing a save or using the manual organizer should
  // never be blocked by an old transport failure.
  static const _longTermMemoryRetryCooldown = Duration(minutes: 2);
  String _previousSpeechEmotion = 'relaxed';
  int _suggestionGeneration = 0;
  late int _observedDataRevision;
  int? _activeAssistantSegmentIndex;
  Duration _activeSegmentDisplayDuration = Duration.zero;
  StreamIterator<String>? _replyIterator;
  // Start compact unless the saved message needs the full-text control.
  double? _manualPanelFraction = 0.22;
  double? _lockedPanelFraction;
  late bool _observedBubbleStyle;
  Size? _lastChatViewport;
  final List<ChatAttachment> _pendingAttachments = [];
  bool _showScrollToBottomIndicator = false;
  bool _conversationFullscreen = false;

  CharacterResourceEmotionProfile? get _resourceEmotion =>
      _resourceBehavior.profile(_currentExpression.name, _expressionIntensity);
  String _expressionIntensity = 'normal';

  bool get _motionBusy =>
      _motionReleaseTimers.isNotEmpty ||
      (_motionBusyUntil != null && DateTime.now().isBefore(_motionBusyUntil!));

  // A default foot sway can accompany head/body attention. Authored torso
  // beats and every explicit gesture retain their existing procedural shield.
  bool get _motionBlocksProcedural {
    if (!_motionBusy) return false;
    final leases = _motionLayers.active;
    return leases.isEmpty ||
        _motionReleaseTimers.keys.any(
          (token) => !_ambientMotionTokens.contains(token),
        ) ||
        leases.any(
          (lease) => _activeMotionVariants[lease.token]?.occupancy != 'C',
        );
  }

  @override
  void initState() {
    super.initState();
    _calls = RealtimeCallController(
      app: widget.controller,
      canStart: () =>
          !_awaitingWake && !_isReplying && !widget.controller.continuousAsmr,
    );
    _calls.addListener(_handleCallChanged);
    widget.controller.addDataResetListener(_calls.prepareForDataReset);
    _companionStopped = _companionRuntime.stopRequested;
    _companionRuntime.addListener(_handleCompanionRuntimeChange);
    WidgetsBinding.instance.addObserver(this);
    _activeCharacterId = widget.controller.activeCharacterId;
    _wasAwaitingWake = _awaitingWake;
    _appearance = characterAppearanceById(
      widget.controller.selectedCharacterAppearanceId,
    );
    _appearanceBundleFuture = _usesProtectedSpine
        ? ProtectedCharacterAssets.bundleFor(_appearance.assetName)
        : Future.value(ProtectedCharacterAssetBundle(const {}));
    _observedDataRevision = widget.controller.dataRevision;
    if (_usesProtectedSpine && _appearance.animated) {
      _spineController = _createSpineController(_appearance);
    }
    _seatObjectController = SpineWidgetController(
      targetFramesPerSecond:
          widget.controller.frameRate.effectiveFramesPerSecond,
      onInitialized: (controller) {
        // The object has no gameplay animation; keep its setup pose.
        controller.animationState.getData().setDefaultMix(0.2);
      },
    );
    _syncCharacterAnimationPause();
    _audioPositionSubscription = _audioPlayer.onPositionChanged.listen(
      _updateLipSyncFromPlaybackPosition,
    );
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((
      state,
    ) {
      if (state == PlayerState.playing && _isCharacterSpeaking) {
        _positionClock.start();
      } else {
        _positionClock.stop();
      }
    });
    _inputController.addListener(_recordUserActivity);
    _narrationInputController.addListener(_recordUserActivity);
    _narrationBottomInputController.addListener(_recordUserActivity);
    _observedBubbleStyle = widget.controller.chatBubbleStyle;
    _manualPanelFraction = _initialPanelFraction();
    widget.controller.addListener(_handleControllerChange);
    unawaited(() async {
      try {
        await _imageGenerationStore.load();
      } on Object catch (error, stackTrace) {
        RuntimeLog.instance.error('ImageGenerationStore', error, stackTrace);
      }
    }());
    widget.controller.frameRate.addListener(_handleFrameRateChange);
    _scrollController.addListener(_handleConversationScroll);
    _suggestionQuotaTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _checkIdleUser();
    });
  }

  SpineWidgetController _createSpineController(CharacterAppearance appearance) {
    late final SpineWidgetController spineController;
    spineController = SpineWidgetController(
      targetFramesPerSecond:
          widget.controller.frameRate.effectiveFramesPerSecond,
      onBeforeUpdateWorldTransforms: _restoreProceduralRig,
      onBeforeApplyAnimation: _prepareSpeechFrame,
      onAfterApplyAnimation: (controller) {
        _applySpeakingHeadMotion(controller);
        _wakePerformance?.applyTearOpacity(controller.skeleton);
        _touchPhysics.apply(controller.updateDelta);
      },
      onAfterUpdateWorldTransforms: (controller) =>
          _facePull.apply(controller.updateDelta),
      maxDeltaTime: 0.05,
      paintOverflow: const EdgeInsets.only(top: 160),
      onInitialized: (controller) {
        // fromDrawable initializes synchronously while its parent is building.
        // A skin may also be replaced before this frame has finished.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !identical(spineController, _spineController)) return;
          unawaited(_touchPhysics.prepare(controller.drawable));
          controller.animationState.getData().setDefaultMix(0.38);
          _currentIdleAnimation = appearance.idleAnimations.first;
          controller.animationState.setAnimationByName(
            0,
            _currentIdleAnimation!,
            true,
          );

          _scheduleIdleChange();
          setState(() => _spineReady = true);
          _applyExpression(_currentExpression);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                _spineReady &&
                identical(spineController, _spineController)) {
              widget.onCharacterReady?.call();
            }
          });
          if (_isCharacterSpeaking) {
            _scheduleFacialDetailChange();
            _scheduleCharacterBlink();
          }
          unawaited(_loadMotionGroups(appearance));
        });
      },
    );
    if (widget.pauseCharacterAnimation) spineController.pause();
    return spineController;
  }

  void _syncCharacterAnimationPause() {
    if (widget.pauseCharacterAnimation || !_usesProtectedSpine) {
      _cancelFacePull();
      _spineController?.pause();
      _seatObjectController.pause();
      _idleTimer?.cancel();
      _microMotionTimer?.cancel();
      _facialDetailTimer?.cancel();
      _blinkTimer?.cancel();
      return;
    }
    if (_spineController case final spine? when !spine.isPlaying) {
      spine.resume();
    }
    if (!_seatObjectController.isPlaying) _seatObjectController.resume();
    if (_spineReady) {
      _scheduleIdleChange();
      _scheduleMicroMotion();
      _scheduleCharacterBlink();
      _scheduleFacialDetailChange();
    }
  }

  void _handleFrameRateChange() {
    final target = widget.controller.frameRate.effectiveFramesPerSecond;
    _spineController?.targetFramesPerSecond = target;
    _seatObjectController.targetFramesPerSecond = target;
  }

  void _handleControllerChange({bool forceAppearanceReload = false}) {
    _syncBackgroundVoicePolicy();
    if (_observedBubbleStyle != widget.controller.chatBubbleStyle) {
      setState(() {
        _observedBubbleStyle = widget.controller.chatBubbleStyle;
        _manualPanelFraction = _initialPanelFraction();
        _lockedPanelFraction = null;
      });
    }
    final characterChanged =
        _activeCharacterId != widget.controller.activeCharacterId;
    if (_waking &&
        (characterChanged ||
            _observedDataRevision != widget.controller.dataRevision ||
            widget.controller.selectedCharacterAppearanceId != _appearance.id ||
            forceAppearanceReload)) {
      _cancelWakePerformance();
      _applyStartupSleepFace();
    }
    if (characterChanged ||
        _observedDataRevision != widget.controller.dataRevision) {
      _selectingCollection = false;
      _collectionSelection.clear();
      _observedDataRevision = widget.controller.dataRevision;
      _resetConversationWorkForDataReplacement();
    }
    if (characterChanged) {
      _activeCharacterId = widget.controller.activeCharacterId;
      _staticPortraitReady = false;
      if (!_usesProtectedSpine) ProtectedCharacterAssets.clearCache();
      _syncCharacterAnimationPause();
    }
    if (!widget.controller.gazeTrackingEnabled) _endGaze();
    if (_wasAwaitingWake != _awaitingWake) {
      _wasAwaitingWake = _awaitingWake;
      _applyExpression(_currentExpression);
      if (!_awaitingWake) {
        _recordUserActivity();
        _scheduleIdleChange();
        _scheduleMicroMotion();
        _scheduleCharacterBlink();
        _scheduleFacialDetailChange();
      }
      if (mounted) setState(() {});
    }
    final next = characterAppearanceById(
      widget.controller.selectedCharacterAppearanceId,
    );
    if (next.id == _appearance.id &&
        !forceAppearanceReload &&
        !characterChanged) {
      return;
    }
    _cancelDialoguePerformance();
    _clearPerformanceQueue();
    _lipSyncEntry = null;
    _cancelFacePull();
    _gazeHeld = false;
    _gazePointer = null;
    _gazeStartedAt = null;
    _bodyGaze.reset();
    widget.controller.frameRate.setActivity(
      FrameRateActivity.characterMotion,
      false,
    );
    _rigBase.clear();
    _performanceDirector = CharacterPerformanceDirector(
      CharacterPerformanceProfile.fallback(),
    );
    _resourceBehavior = CharacterResourceBehavior.parse('{}');
    _windAnimationName = null;
    _windEnvelope = CharacterWindEnvelope();
    _activeMotionGroupId = null;
    _activePoseType = null;
    _motionLayers.clear();
    _ambientMotionTokens.clear();
    _lastConversationLegAt = null;
    _activeMotionVariants.clear();
    _tapSuspendedMotions = const [];
    for (final timer in _motionReleaseTimers.values) {
      timer.cancel();
    }
    _motionReleaseTimers.clear();
    _activeResourceExpression = null;
    _activeFacialDetail = null;
    _motionBusyUntil = null;
    _speechBlinkClosed = false;
    _tapReactionActive = false;
    _tapReactionTimer?.cancel();
    _motionGeneration += 1;
    _idleTimer?.cancel();
    _microMotionTimer?.cancel();
    _facialDetailTimer?.cancel();
    _blinkTimer?.cancel();
    _blinkRestoreTimer?.cancel();
    _motionLoadGeneration += 1;
    setState(() {
      _appearance = next;
      _spineReady = false;
      _currentIdleAnimation = null;
      _postureState.reset();
      _motionGroups = const [];
      _motionRecipes = const [];
      _recipeAnimationNames = const {};
      _recentAmbientGroupIds.clear();
      _lastVariantsByGroup.clear();
      _appearanceBundleFuture = _usesProtectedSpine
          ? ProtectedCharacterAssets.bundleFor(next.assetName)
          : Future.value(ProtectedCharacterAssetBundle(const {}));
      _spineController = _usesProtectedSpine && next.animated
          ? _createSpineController(next)
          : null;
    });
    if (_usesProtectedSpine && !characterChanged) {
      unawaited(_playSkinChangeEffect());
    }
  }

  void _resetConversationWorkForDataReplacement() {
    _latestReplyMessageId = null;
    _mainVoiceVisible = false;
    _cancelFacePull();
    _contactFollowUp = null;
    _recentDialogueActions.clear();
    _recentAmbientGroupIds.clear();
    _lastVariantsByGroup.clear();
    _lastSemanticActionAt = null;
    _lastConversationLegAt = null;
    _previousSpeechEmotion = 'relaxed';
    _pendingMemoryRefresh = null;
    _longTermMemoryCooldown.clear();
    _replyGeneration += 1;
    _memoryRefreshGate.invalidate(afterLoad: true);
    _suggestionGeneration += 1;
    final iterator = _replyIterator;
    _replyIterator = null;
    if (iterator != null) unawaited(iterator.cancel());
    _outfitReactionTimer?.cancel();
    _pendingOutfitReaction = null;
    _cancelSpeechPlayback();
    _tapReactionTimer?.cancel();
    _tapReactionActive = false;
    _tapSuspendedMotions = const [];
    _bodyGaze.reset();
    _gazePointer = null;
    _gazeStartedAt = null;
    _gazeHeld = false;
    _postureState.reset();
    _resetMotionOverlays(mixDuration: 0.3);
    _motionGeneration += 1;
    _motionLayers.clear();
    _activeMotionVariants.clear();
    for (final timer in _motionReleaseTimers.values) {
      timer.cancel();
    }
    _motionReleaseTimers.clear();
    if (_spineReady && _spineController != null) {
      _spineController!.animationState.setEmptyAnimation(1, 0.3);
      _spineController!.animationState.setEmptyAnimation(3, 0.3);
    }
    _activeMotionGroupId = null;
    _motionBusyUntil = null;
    _expressionIntensity = 'normal';
    _activeResourceExpression = null;
    _activeFacialDetail = null;
    _applyExpression(CharacterExpression.neutral);
    widget.controller.frameRate.setActivity(
      FrameRateActivity.interfaceAnimation,
      false,
    );
    unawaited(_clearLastSpeech());
    _inputController.clear();
    _narrationInputController.clear();
    _narrationBottomInputController.clear();
    if (!mounted) return;
    setState(() {
      _isReplying = false;
      _isContinuing = false;
      _isSuggestingReply = false;
      _pendingAttachments.clear();
      _manualPanelFraction = null;
    });
  }

  Future<void> _loadMotionGroups(CharacterAppearance appearance) async {
    final generation = ++_motionLoadGeneration;
    try {
      final bundle = await _appearanceBundleFuture;
      final groups = await loadCharacterMotionGroups(
        appearance,
        bundle: bundle,
      );
      final source = await bundle.loadString(appearance.gestureAsset);
      final profile = CharacterPerformanceProfile.parse(source);
      final behavior = CharacterResourceBehavior.parse(source);
      final recipes = await _loadMotionRecipes();
      final recipeDescriptions = await compute(motionRecipePromptDescriptions, (
        recipes: recipes,
        groups: groups,
        groupDescriptions: {
          for (final group in groups) group.id: _motionPromptDescription(group),
        },
      ));
      if (!mounted || generation != _motionLoadGeneration) return;
      _motionGroups = groups;
      _motionRecipes = recipes;
      _motionRecipeDescriptions = recipeDescriptions;
      _cachedPerformancePromptContext = null;
      _performanceDirector = CharacterPerformanceDirector(profile);
      _resourceBehavior = behavior;
      final animations = _spineController?.skeletonData.getAnimations();
      _recipeAnimationNames = animations?.map((a) => a.getName()).toSet() ?? {};
      RuntimeLog.instance.info(
        'ActionPlanner',
        '组合目录已加载：${recipes.length}；当前姿态可用：${recipes.where(_canPlayRecipe).length}',
      );
      _windAnimationName = animations
          ?.map((animation) => animation.getName())
          .where((name) => name.startsWith(behavior.windAnimationPrefix))
          .firstOrNull;
      _activeResourceExpression = null;
      _applyExpression(_currentExpression);
      _scheduleIdleChange();
      _scheduleMicroMotion();
      _scheduleCharacterBlink();
      _scheduleFacialDetailChange();
    } on Object catch (error, stack) {
      if (generation == _motionLoadGeneration) {
        _motionGroups = const [];
        _motionRecipes = const [];
        _recipeAnimationNames = const {};
      }
      RuntimeLog.instance.error('CharacterMotion', error, stack);
    }
  }

  /// Loads the built-in recipe catalogue and an optional extension catalogue.
  ///
  /// The extension is deliberately best-effort: older installations do not
  /// ship `motion_recipes_extra.json`, and that must not make the character
  /// lose its built-in motion groups. Duplicate ids keep the built-in entry so
  /// an extension cannot silently replace a tested recipe.
  Future<List<MotionRecipe>> _loadMotionRecipes() async {
    final builtIn = await compute(
      MotionRecipe.parse,
      await ResourceAssetResolver.instance.loadString(
        'assets/data/motion_recipes.json',
      ),
    );
    final catalogues = <Iterable<MotionRecipe>>[builtIn];
    try {
      final extension = await compute(
        MotionRecipe.parse,
        await ResourceAssetResolver.instance.loadString(
          'assets/data/motion_recipes_extra.json',
        ),
      );
      catalogues.add(extension);
      RuntimeLog.instance.infoRateLimited(
        'ActionPlanner',
        'recipe-extension',
        '扩展动作配方已加载：${extension.length}；合并后=${builtIn.length + extension.length}',
      );
    } on Object catch (error) {
      // Missing extension files are expected for existing builds. Keep the
      // diagnostic rate-limited so startup remains quiet while malformed
      // extension files are still visible in the runtime log.
      RuntimeLog.instance.infoRateLimited(
        'ActionPlanner',
        'recipe-extension-unavailable',
        '扩展动作配方不可用，继续使用内置目录：$error',
      );
    }
    return MotionRecipe.merge(catalogues);
  }

  Future<void> _playSkinChangeEffect() async {
    await _effectPlayer.stop();
    await _effectPlayer.play(
      await resourceAudioSource('audio/se/se_skin_change.m4a'),
    );
  }

  void _scheduleIdleChange() {
    _idleTimer?.cancel();
    if (_awaitingWake ||
        widget.controller.continuousAsmr ||
        widget.pauseCharacterAnimation) {
      return;
    }
    // The bundled original rig locks its base pose. Preserve manual pose choice;
    // emotion and conversation are not reasons to randomly cross sitting axes.
    if (_resourceBehavior.fixedBasePoseMode) return;
    final profile = _resourceEmotion;
    final minimum = profile?.poseRerollIntervalMin ?? 9.0;
    final maximum = profile?.poseRerollIntervalMax ?? 16.0;
    _idleTimer = Timer(_randomDuration(minimum, maximum), () {
      if (!mounted || !_spineReady) return;
      if (_isCharacterSpeaking || _tapReactionActive || _motionBusy) {
        _scheduleIdleChange();
        return;
      }
      final candidates = profile?.basePoses.where(
        (pose) =>
            pose.supportsSitting(_sittingId) &&
            _appearance.idleAnimations.contains(pose.id),
      );
      final selected = chooseResourceWeighted<ResourceBasePose>(
        candidates ?? const [],
        (pose) => pose.weight,
        _random,
      );
      if (selected != null) _playIdleAnimation(selected.id);
      _scheduleIdleChange();
    });
  }

  Duration _randomDuration(double minimum, double maximum) => Duration(
    milliseconds:
        ((minimum + _random.nextDouble() * max(0, maximum - minimum)) * 1000)
            .round(),
  );

  double _poseMixDuration(String animation) {
    final profile = _resourceEmotion;
    return _resourceBehavior.transitions?.poseMix(
          _currentIdleAnimation,
          animation,
          minimum: profile?.mixDurationMin ?? 0.42,
          maximum: profile?.mixDurationMax ?? 0.8,
        ) ??
        0.42;
  }

  void _playIdleAnimation(String animation) {
    final spineController = _spineController;
    if (_awaitingWake ||
        !_spineReady ||
        spineController == null ||
        spineController.skeletonData.findAnimation(animation) == null) {
      return;
    }
    if (animation == _currentIdleAnimation) return;
    final mix = _poseMixDuration(animation);
    _resetMotionOverlays(mixDuration: mix);
    spineController.animationState.setEmptyAnimation(1, mix);
    _currentIdleAnimation = animation;
    _activePoseType = null;
    spineController.animationState.setAnimationByName(0, animation, true)
      ..setMixDuration(mix)
      ..setTimeScale(_resourceEmotion?.baseAnimTimeScale ?? 1);
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: const Duration(milliseconds: 1400),
    );
    _scheduleIdleChange();
  }

  bool _playOneShotAnimation(String animation) {
    final spineController = _spineController;
    if (!_spineReady ||
        spineController == null ||
        spineController.skeletonData.findAnimation(animation) == null) {
      return false;
    }
    _resetMotionOverlays(mixDuration: 0.28);
    final state = spineController.animationState;
    final entry = transitionCharacterTrack(
      state,
      1,
      animation,
      loop: false,
      mixDuration: 0.34,
    );
    // Begin release after the whole authored clip, not 0.36s before its end.
    state.addEmptyAnimation(1, 0.36, entry.getAnimation().getDuration());
    final motionDuration = Duration(
      milliseconds: ((entry.getAnimation().getDuration() + 0.36) * 1000).ceil(),
    );
    _motionBusyUntil = DateTime.now().add(motionDuration);
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: motionDuration,
    );
    _scheduleIdleChange();
    return true;
  }

  bool _canPlayMotionGroup(CharacterMotionGroup group) =>
      group.supportsPose(_currentIdleAnimation) &&
      group.supportsSitting(_sittingId) &&
      (_sittingId != 'sitting_agura' || !group.occupancy.contains('C')) &&
      group.occupiedTracks.isNotEmpty &&
      _spineController?.skeletonData.findAnimation(group.animation1) != null &&
      (group.animation2 == null ||
          (group.occupiedTracks.length > 1 &&
              _spineController?.skeletonData.findAnimation(group.animation2!) !=
                  null));

  /// A motion group can be structurally valid but still be authored as
  /// invisible (for example, an alpha of zero). Keep those groups out of the
  /// prompt so the model does not promise a gesture that the renderer cannot
  /// show.
  bool _isPromptPlayableMotionGroup(CharacterMotionGroup group) {
    final authoredDisabled =
        group.label.contains('使わない') ||
        group.animation1.contains('_ignore') ||
        (group.animation2?.contains('_ignore') ?? false);
    if (authoredDisabled || group.variantWeight <= 0) return false;
    final hasVisibleTrack =
        (group.animation1.isNotEmpty && group.alpha1 > 0) ||
        (group.animation2 != null &&
            group.animation2!.isNotEmpty &&
            group.alpha2 > 0);
    return hasVisibleTrack && _canPlayMotionGroup(group);
  }

  String _motionCapabilityDescription(CharacterMotionGroup group) {
    final label = group.label.trim().isEmpty ? '未命名动作' : group.label.trim();
    final pose = group.applicablePoseIds.isEmpty
        ? 'any'
        : group.applicablePoseIds.take(8).join('|');
    final poseSuffix = group.applicablePoseIds.length > 8 ? '|...' : '';
    final sitting = group.applicableSittingIds.isEmpty
        ? 'any'
        : group.applicableSittingIds.join('|');
    final occupancy = group.occupancy.trim().isEmpty
        ? 'unknown'
        : group.occupancy.trim();
    return '${group.id} "$label"; occupancy=$occupancy; '
        'pose=$pose$poseSuffix; sitting=$sitting';
  }

  String _motionPromptDescription(CharacterMotionGroup group) {
    return characterMotionPromptDescription(group);
  }

  /// Builds the capability snapshot from the resources that are actually
  /// loaded in the active Spine instance. This is intentionally independent
  /// of user text: the model chooses a semantic action, while this snapshot
  /// tells it which semantic actions can be rendered right now.
  CharacterPerformancePromptContext _buildPerformancePromptContext() {
    if (!_usesProtectedSpine) {
      _cachedPerformancePromptContext = null;
      return CharacterPerformancePromptContext(
        appearanceId: _activeCharacterProfile.defaultAppearanceId,
        posture: 'static',
        revision: _motionLoadGeneration,
        resourcesReady: false,
        playableActionDescriptions: const {},
      );
    }
    final spineController = _spineController;
    final ready =
        _spineReady && spineController != null && _motionGroups.isNotEmpty;
    final posture = _sittingId;
    final poseIndex = _currentIdleAnimation == null
        ? -1
        : _appearance.idleAnimations.indexOf(_currentIdleAnimation!);
    // The load generation changes when the outfit/rig is replaced. Including
    // the selected base pose makes a new snapshot visible after a pose switch
    // without coupling prompt construction to animation playback counters.
    final poseOffset = poseIndex < 0 ? 0 : poseIndex.clamp(0, 999).toInt();
    final revision =
        (_motionLoadGeneration * 10000) +
        poseOffset * 4 +
        (_postureState.manual ? 2 : 0) +
        (_sittingId == 'sitting_agura' ? 1 : 0);

    final cached = _cachedPerformancePromptContext;
    if (ready &&
        cached != null &&
        cached.appearanceId == _appearance.id &&
        cached.revision == revision &&
        _cachedPerformancePose == _currentIdleAnimation &&
        _cachedPerformanceExpression == _currentExpression &&
        _cachedPerformanceIntensity == _expressionIntensity) {
      return cached;
    }

    if (!ready) {
      _cachedPerformancePromptContext = null;
      return CharacterPerformancePromptContext(
        appearanceId: _appearance.id,
        posture: posture,
        revision: revision,
        resourcesReady: false,
        playableActionDescriptions: const {},
      );
    }

    final playable = <String, String>{};
    for (final action in CharacterAction.values) {
      if (action == CharacterAction.none) continue;
      final details = _runtimeActionCapabilities(action);
      if (details.isEmpty) continue;
      final semantic =
          CharacterPerformancePromptContext.actionDescriptions[action.name];
      if (semantic == null) continue;
      playable[action.name] = '$semantic 可执行资源：${details.join('；')}。';
    }

    final motionGroups = <String, String>{};
    for (final group in _motionGroups) {
      if (_isPromptPlayableMotionGroup(group)) {
        motionGroups.putIfAbsent(group.id, () => _motionPromptDescription(group));
      }
    }
    for (final recipe in _motionRecipes.where(_canPlayRecipe)) {
      final description =
          _motionRecipeDescriptions[recipe.id] ??
          '${recipe.name}：${recipe.description}；${recipe.stages.length}个阶段';
      // Keep unlabelled combinations available in the manual workbench, but
      // do not let the planner promise an extra hand/leg movement whose
      // meaning is unknown just because another layer has a known label.
      if (recipe.tags.contains('generated') && description.contains('语义未标注')) {
        continue;
      }
      motionGroups[recipe.id] = description;
    }

    final context = CharacterPerformancePromptContext(
      appearanceId: _appearance.id,
      posture: posture,
      revision: revision,
      resourcesReady: true,
      playableActionDescriptions: playable,
      playableMotionGroupDescriptions: motionGroups,
      expressionIntensities: {
        for (final emotion in _resourceBehavior.intensityProfiles.entries)
          emotion.key: [
            'normal',
            for (final level in emotion.value.entries)
              if (level.key != 'normal' &&
                  level.value.expressionSets.any(_isPlayableExpression))
                level.key,
          ],
      },
      postureManuallySelected: _postureState.manual,
      availablePostures: {
        if (!_appearance.isStanding) 'sitting_normal': '自然坐姿',
        if (_crossLeggedGroup != null) 'sitting_agura': '放松的盘腿坐姿',
      },
    );
    // The capability map is independent of the current line. Reusing this
    // snapshot also lets the motion candidate index reuse its tokenized
    // catalogue instead of rebuilding it for every reply.
    _cachedPerformancePromptContext = context;
    _cachedPerformancePose = _currentIdleAnimation;
    _cachedPerformanceExpression = _currentExpression;
    _cachedPerformanceIntensity = _expressionIntensity;
    return context;
  }

  List<String> _runtimeActionCapabilities(CharacterAction action) {
    final plan = characterActionPlan(
      _appearance.baseAppearanceId ?? _appearance.id,
      action,
    );
    final details = <String>[];
    final seenDetails = <String>{};
    void addDetail(String value) {
      if (value.isNotEmpty && seenDetails.add(value)) details.add(value);
    }

    // A few semantic actions use authored attitude bindings. The playback
    // path gives these bindings precedence over the generic action plan, so
    // the capability snapshot follows the same precedence.
    final attitude = switch (action) {
      CharacterAction.acknowledge => 'agree',
      CharacterAction.disagree => 'deny',
      CharacterAction.think => 'question',
      _ => null,
    };
    final bindings = attitude == null
        ? null
        : _resourceEmotion?.fixedGestureBindingsByAttitude[attitude];
    if (bindings != null) {
      for (final binding in bindings) {
        final oneShotAvailable =
            _resolveResourceClip(binding.oneShotAnimation) != null;
        CharacterMotionGroup? group;
        for (final candidate in _motionGroups) {
          if (candidate.id == binding.fixedGestureId &&
              _isPromptPlayableMotionGroup(candidate)) {
            group = candidate;
            break;
          }
        }
        if (!oneShotAvailable && group == null) continue;
        final parts = <String>[];
        if (oneShotAvailable) parts.add('单次反馈资源可用');
        if (group != null) parts.add(_motionCapabilityDescription(group));
        addDetail(parts.join(', '));
      }
      return details;
    }

    if (attitude != null) {
      for (final driver in _performanceDirector.profile.oneShotAttitudes(
        attitude,
      )) {
        if (_resolveResourceClip(driver['oneShotAnimation'] as String) !=
            null) {
          addDetail('单次反馈资源可用');
        }
      }
      if (details.isNotEmpty) return details;
    }

    for (final group in _motionGroups) {
      if (!plan.motionGroupIds.contains(group.id) ||
          !_isPromptPlayableMotionGroup(group)) {
        continue;
      }
      addDetail(_motionCapabilityDescription(group));
    }
    if (details.isEmpty && plan.oneShotFallback != null) {
      if (_resolveResourceClip(plan.oneShotFallback) != null) {
        details.add('单次反馈资源可用');
      }
    }
    return details;
  }

  bool _playMotionGroup(
    CharacterMotionGroup group, {
    bool pairFace = false,
    bool ambient = false,
    double alphaScale = 1.0,
    Map<int, double> trackTimes = const {},
    Set<int>? allowedTracks,
    Duration? remainingDuration,
  }) {
    final spineController = _spineController;
    if (_awaitingWake ||
        !_spineReady ||
        spineController == null ||
        !_canPlayMotionGroup(group)) {
      return false;
    }
    final tracks = group.occupiedTracks;
    if (pairFace) _applyExpression(group.pairedExpression(_currentExpression));

    // Alpha, speed and blend duration are authored together in the gesture.
    // Easing the constant alpha would amplify it, not smooth it over time.
    final blend = smoothCharacterGestureMix(
      _resourceBehavior.transitions?.groupMix(
            _activeMotionGroupId,
            group.id,
            fallback: group.blendTime,
          ) ??
          group.blendTime,
      group.blendTime,
    );
    final generation = ++_motionGeneration;
    final state = spineController.animationState;
    state.setEmptyAnimation(1, blend);

    final animations = <({String name, double alpha, double speed})>[
      (name: group.animation1, alpha: group.alpha1, speed: group.speed1),
      if (group.animation2 case final second?)
        (name: second, alpha: group.alpha2, speed: group.speed2),
    ];
    var longestDuration = Duration.zero;
    final appliedTracks = <int>[];
    for (var index = 0; index < animations.length; index++) {
      final animation = animations[index];
      if (index >= tracks.length ||
          (allowedTracks != null && !allowedTracks.contains(tracks[index])) ||
          spineController.skeletonData.findAnimation(animation.name) == null) {
        continue;
      }

      final clip = spineController.skeletonData.findAnimation(animation.name)!;
      final timing = MotionPlaybackTiming.forClip(
        clip.getDuration(),
        mixDuration: blend,
        speed: animation.speed,
      );
      final entry =
          transitionCharacterTrack(
              state,
              tracks[index],
              animation.name,
              loop: timing.loop,
              mixDuration: timing.mixDuration,
            )
            ..setAlpha((animation.alpha * alphaScale).clamp(0.0, 1.0))
            ..setTimeScale(timing.timeScale)
            ..setMixBlend(MixBlend.replace)
            ..setMixDuration(timing.mixDuration);
      if (trackTimes[tracks[index]] case final time?) {
        entry.setTrackTime(time);
      }
      appliedTracks.add(tracks[index]);

      if (timing.duration > longestDuration) {
        longestDuration = timing.duration;
      }
    }
    if (appliedTracks.isEmpty) return false;
    _lastVariantsByGroup[group.id] = group;
    final motionDuration = remainingDuration ?? longestDuration;
    _motionLayers.claim(
      generation,
      group.id,
      appliedTracks,
      DateTime.now().add(motionDuration),
    );
    _activeMotionVariants[generation] = group;
    if (ambient) _ambientMotionTokens.add(generation);
    _activeMotionGroupId = _motionLayers.latestGroupId;
    _motionBusyUntil = _motionLayers.latestExpiry;
    var finished = false;
    void finish() {
      if (finished ||
          !mounted ||
          !_motionReleaseTimers.containsKey(generation)) {
        return;
      }
      finished = true;
      RuntimeLog.instance.infoRateLimited(
        'ActionPlanner',
        'motion-finish',
        '动作完成：${group.id}；generation=$generation',
      );
      final release = smoothCharacterGestureMix(
        _resourceBehavior.transitions?.groupMix(
              group.id,
              null,
              fallback: group.blendTime,
            ) ??
            group.blendTime,
        group.blendTime,
      );
      _releaseMotionLease(generation, release);
    }

    // A complete event ends one cycle, not the intention's entrance/hold.
    // Zero-duration poses complete immediately; they still need to be seen.
    _motionReleaseTimers[generation] = Timer(motionDuration, finish);
    RuntimeLog.instance.infoRateLimited(
      'ActionPlanner',
      'motion-start',
      '动作开始：${group.id}；动画=${animations.map((a) => a.name).join(',')}；轨道=$appliedTracks；可见窗口=${motionDuration.inMilliseconds}ms；混合上限=$blend；generation=$generation',
    );
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: motionDuration,
    );
    _scheduleIdleChange();
    return true;
  }

  void _releaseMotionLease(int token, double mixDuration) {
    _ambientMotionTokens.remove(token);
    _motionReleaseTimers.remove(token)?.cancel();
    _activeMotionVariants.remove(token);
    final tracks = _motionLayers.release(token);
    if (tracks.isEmpty) {
      _activeMotionGroupId = _motionLayers.latestGroupId;
      _motionBusyUntil = _motionLayers.latestExpiry;
      return;
    }
    final state = _spineController?.animationState;
    if (state != null) {
      for (final track in tracks) {
        if (track == 3 && _sittingId == 'sitting_agura') continue;
        state.setEmptyAnimation(track, mixDuration);
      }
    }
    _activeMotionGroupId = _motionLayers.latestGroupId;
    _motionBusyUntil =
        _motionLayers.latestExpiry ??
        DateTime.now().add(Duration(milliseconds: (mixDuration * 1000).ceil()));
    _restoreSittingRestTracks(tracks, mixDuration);
    _scheduleIdleChange();
  }

  List<_SuspendedMotionGroup> _captureTapMotions() {
    final state = _spineController?.animationState;
    if (state == null) return const [];
    final now = DateTime.now();
    return [
      for (final lease in _motionLayers.active)
        if (lease.expiresAt.isAfter(now) &&
            !_ambientMotionTokens.contains(lease.token))
          if (_activeMotionVariants[lease.token] case final group?)
            _SuspendedMotionGroup(
              group: group,
              remaining: lease.expiresAt.difference(now),
              tracks: lease.tracks,
              trackTimes: {
                for (final track in lease.tracks)
                  if (state.getCurrent(track) case final entry?)
                    track: entry.getTrackTime(),
              },
            ),
    ];
  }

  void _restoreTapMotions() {
    final suspended = _tapSuspendedMotions;
    _tapSuspendedMotions = const [];
    if (_tapSuspendedMotionLoadGeneration != _motionLoadGeneration) return;
    for (final motion in suspended) {
      if (_motionGroups.contains(motion.group) &&
          _canPlayMotionGroup(motion.group)) {
        _playMotionGroup(
          motion.group,
          trackTimes: motion.trackTimes,
          allowedTracks: motion.tracks,
          remainingDuration: motion.remaining,
        );
      }
    }
  }

  void _restoreSittingRestTracks(Set<int> released, double mixDuration) {
    if (_sittingId != 'sitting_agura') return;
    final restId = _resourceBehavior.restGroupsBySitting[_sittingId];
    final rest = _motionGroups
        .where(
          (group) =>
              group.id == restId &&
              group.occupancy == 'FG' &&
              _canPlayMotionGroup(group),
        )
        .firstOrNull;
    if (rest == null) return;
    final names = [rest.animation1, rest.animation2];
    for (var index = 0; index < rest.occupiedTracks.length; index++) {
      final track = rest.occupiedTracks[index];
      final name = names[index];
      if (name == null || !released.contains(track)) continue;
      _setFacialAnimation(
        track,
        name,
        alpha: index == 0 ? rest.alpha1 : rest.alpha2,
        timeScale: index == 0 ? rest.speed1 : rest.speed2,
        mixDuration: mixDuration,
      );
    }
  }

  bool _canPlayRecipe(MotionRecipe recipe) {
    final controller = _spineController;
    return !_awaitingWake &&
        _spineReady &&
        controller != null &&
        recipe.available(
          _recipeAnimationNames,
          _currentIdleAnimation,
          _sittingId,
          appearanceId: _appearance.id,
          baseAppearanceId: _appearance.baseAppearanceId,
          appearanceAssetName: _appearance.assetName,
          isStanding: _appearance.isStanding,
        );
  }

  void _playRecipeStage(MotionRecipe recipe, int index) {
    if (!mounted || _tapReactionActive || !_canPlayRecipe(recipe)) {
      RuntimeLog.instance.warning(
        'ActionPlanner',
        '组合阶段拦截：${recipe.id}，阶段=${index + 1}，触碰=$_tapReactionActive，姿态=$_sittingId',
      );
      return;
    }
    RuntimeLog.instance.infoRateLimited(
      'ActionPlanner',
      'recipe-stage',
      '组合阶段开始：${recipe.id}；${index + 1}/${recipe.stages.length}',
    );
    final controller = _spineController!;
    final layers = recipe.stages[index];
    const blend = 0.34;
    _resetMotionOverlays(
      mixDuration: blend,
      replacingTracks: layers.map((layer) => layer.track).toList(),
    );
    final generation = _motionGeneration;
    final state = controller.animationState;
    if (!layers.any((layer) => layer.track == 1)) {
      state.setEmptyAnimation(1, blend);
    }
    _activeMotionGroupId = recipe.id;
    var busy = Duration.zero;
    for (final layer in layers) {
      final clip = controller.skeletonData.findAnimation(layer.name)!;
      final timing = MotionPlaybackTiming.forClip(
        clip.getDuration(),
        mixDuration: blend,
        speed: layer.speed,
      );
      transitionCharacterTrack(
          state,
          layer.track,
          layer.name,
          loop: timing.loop,
          mixDuration: timing.mixDuration,
        )
        ..setAlpha(layer.alpha)
        ..setTimeScale(timing.timeScale)
        ..setMixBlend(MixBlend.replace);
      if (timing.duration > busy) busy = timing.duration;
    }
    _motionBusyUntil = DateTime.now().add(busy);
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: busy,
    );
    // Stage lifetime includes visible poses and short gestures, so advancing
    // on the first clip completion would erase them before their entrance.
    _motionReleaseTimers[generation] = Timer(busy, () {
      if (!mounted ||
          generation != _motionGeneration ||
          !_motionReleaseTimers.containsKey(generation)) {
        return;
      }
      _motionReleaseTimers.remove(generation);
      if (index + 1 < recipe.stages.length &&
          _canPlayRecipe(recipe) &&
          !_tapReactionActive) {
        _playRecipeStage(recipe, index + 1);
      } else {
        RuntimeLog.instance.infoRateLimited(
          'ActionPlanner',
          'recipe-finish',
          '组合阶段结束：${recipe.id}；${index + 1}/${recipe.stages.length}',
        );
        state.setEmptyAnimation(1, blend);
        _resetMotionOverlays(mixDuration: blend);
        _motionBusyUntil = DateTime.now().add(
          const Duration(milliseconds: 340),
        );
        _scheduleIdleChange();
      }
    });
  }

  void _resetMotionOverlays({
    double mixDuration = 0.28,
    List<int> replacingTracks = const [],
  }) {
    final spineController = _spineController;
    if (!_spineReady || spineController == null) return;
    if (_activeMotionGroupId != null) {
      RuntimeLog.instance.infoRateLimited(
        'ActionPlanner',
        'motion-reset',
        '释放/替换动作层：$_activeMotionGroupId；混合=$mixDuration；保留轨道=$replacingTracks；generation=$_motionGeneration',
      );
    }
    _motionGeneration += 1;
    _motionLayers.clear();
    _ambientMotionTokens.clear();
    _activeMotionVariants.clear();
    for (final timer in _motionReleaseTimers.values) {
      timer.cancel();
    }
    _motionReleaseTimers.clear();
    _motionBusyUntil = null;
    _activeMotionGroupId = null;
    for (var track = 2; track <= 10; track++) {
      // The leg layer is a persistent posture, not a one-shot gesture.
      if (track == 3 && _sittingId == 'sitting_agura') continue;
      final restTracks = _sittingId == 'sitting_agura'
          ? _motionGroups
                .where(
                  (g) =>
                      g.id ==
                          _resourceBehavior.restGroupsBySitting[_sittingId] &&
                      g.occupancy == 'FG' &&
                      _canPlayMotionGroup(g),
                )
                .expand((g) => g.occupiedTracks)
          : const <int>[];
      if (!replacingTracks.contains(track) &&
          !restTracks.contains(track) &&
          spineController.animationState.getCurrent(track) != null) {
        spineController.animationState.setEmptyAnimation(track, mixDuration);
      }
    }
    _restoreSittingRestTracks({
      for (var track = 2; track <= 10; track++)
        if (!replacingTracks.contains(track)) track,
    }, mixDuration);
  }

  void _setFacialAnimation(
    int track,
    String animation, {
    bool loop = true,
    double alpha = 1,
    double timeScale = 1,
    double mixDuration = 0.16,
  }) {
    final spineController = _spineController;
    if (!_spineReady ||
        spineController == null ||
        spineController.skeletonData.findAnimation(animation) == null) {
      return;
    }
    final current = spineController.animationState.getCurrent(track);
    if (loop &&
        current?.getAnimation().getName() == animation &&
        current!.getLoop()) {
      current
        ..setAlpha(alpha)
        ..setTimeScale(timeScale);
      return;
    }
    transitionCharacterTrack(
        spineController.animationState,
        track,
        animation,
        loop: loop,
        mixDuration: mixDuration,
      )
      ..setMixBlend(MixBlend.replace)
      ..setMixDuration(mixDuration)
      ..setAlpha(alpha)
      ..setTimeScale(timeScale);
  }

  void _applyExpression(
    CharacterExpression expression, {
    String? intensity,
    bool clearQueuedActions = true,
    bool renewExpression = false,
  }) {
    if (intensity != null && intensity != _expressionIntensity) {
      _expressionIntensity = intensity;
      _activeResourceExpression = null;
    }
    if (clearQueuedActions && expression != _currentExpression) {
      _clearPerformanceQueue();
    }
    if (expression != _currentExpression) {
      _activeResourceExpression = null;
      _activeFacialDetail = null;
    }
    _currentExpression = expression;

    if (!_spineReady || _spineController == null || _tapReactionActive) return;
    if (_waking) return;
    if (_awaitingWake) {
      _applyStartupSleepFace();
      return;
    }
    _blinkRestoreTimer?.cancel();
    _speechBlinkClosed = false;
    _spineController!.animationState
        .getCurrent(0)
        ?.setTimeScale(_resourceEmotion?.baseAnimTimeScale ?? 1);
    final preset = characterExpressionPreset(
      _appearance.baseAppearanceId ?? _appearance.id,
      expression,
    );
    final selected = _selectResourceExpression(renew: renewExpression);
    _applyFacialDetails(startEyeSequence: selected);
    if (_isCharacterSpeaking) {
      final lipSync =
          _resolveResourceClip(
            _activeResourceExpression?.lipSyncScrubClip,
            scrub: true,
          ) ??
          _resolveResourceClip(
            _resourceEmotion?.lipSyncScrubClip,
            scrub: true,
          ) ??
          preset.lipSync;
      final animation = _spineController!.skeletonData.findAnimation(lipSync);
      final currentMouth = _spineController!.animationState.getCurrent(13);
      _lipSyncEntry = animation == null
          ? null
          : (currentMouth?.getAnimation().getName() == lipSync
                ? currentMouth
                : _spineController!.animationState.setAnimationByName(
                    13,
                    lipSync,
                    false,
                  ));
      _lipSyncEntry
        ?..setMixBlend(MixBlend.replace)
        ..setMixDuration(0.12)
        ..setAlpha(preset.lipSyncAlpha)
        ..setTimeScale(0);
    } else {
      _lipSyncEntry = null;
      final resourceMouth = _resolveResourceClip(
        _activeResourceExpression?.mouth,
      );
      _setFacialAnimation(
        13,
        stableIdleMouthOr(resourceMouth, preset.mouth),
        mixDuration: _resourceEmotion?.mixDurationEye ?? 0.16,
      );
    }
    _setFacialEffect(
      14,
      _appearance.isStanding
          ? 'facial_add_blush_off'
          : 'facial_add_blush_000_off',
      _resourceFacialEffect('blush', preset.blush),
    );
    _setFacialEffect(
      15,
      _appearance.isStanding
          ? 'facial_add_tear_off'
          : 'facial_add_tear_000_off',
      _resourceFacialEffect('tear', preset.tear),
    );
    if (!_appearance.isStanding) {
      _spineController!.animationState.clearTrack(16);
    }
    if (_blinkTimer?.isActive != true) _scheduleCharacterBlink();
  }

  String? _resolveResourceClip(String? stem, {bool scrub = false}) {
    if (stem == null || stem.isEmpty || _spineController == null) return null;
    for (final name in [stem, '${stem}_${scrub ? 'scrub' : 'idle'}']) {
      if (_recipeAnimationNames.isEmpty
          ? _spineController!.skeletonData.findAnimation(name) != null
          : _recipeAnimationNames.contains(name)) {
        return name;
      }
    }
    return null;
  }

  String? _resourceFacialEffect(String family, String? fallback) {
    if (_resourceEmotion?.hasEffectSets != true) return fallback;
    for (final name in _activeResourceEffects) {
      final clip = _resourceBehavior.effectAnimations[name];
      if (clip != null &&
          clip.contains('facial_add_$family') &&
          _resolveResourceClip(clip) != null) {
        return clip;
      }
    }
    return null;
  }

  bool _selectResourceExpression({bool renew = false}) {
    final previous = _activeResourceExpression;
    if (!renew && previous != null) return false;
    _activeResourceEffects =
        _resourceEmotion?.chooseEffects(_random) ?? const [];
    _activeResourceExpression = _resourceEmotion?.chooseExpression(
      _random,
      isPlayable: _isPlayableExpression,
      previous: previous,
    );
    if (previous == null || !identical(previous, _activeResourceExpression)) {
      _eyeEntrance = null;
      return _activeResourceExpression != null;
    }
    return false;
  }

  bool _isPlayableExpression(ResourceExpressionSet set) =>
      _resolveResourceClip(set.eyeOpen) != null &&
      _resolveResourceClip(set.eyeClosed) != null &&
      _resolveResourceClip(set.eyebrow) != null &&
      _resolveResourceClip(set.mouth) != null;

  String get _openEye =>
      _resolveResourceClip(_activeResourceExpression?.eyeOpenAfterRepeat) ??
      _resolveResourceClip(_activeResourceExpression?.eyeOpen) ??
      _activeFacialDetail?.eye ??
      characterExpressionPreset(
        _appearance.baseAppearanceId ?? _appearance.id,
        _currentExpression,
      ).eye;

  bool get _playingEyeEntrance =>
      _eyeEntrance != null &&
      _spineController?.animationState
              .getCurrent(11)
              ?.getAnimation()
              .getName() ==
          _eyeEntrance;

  void _applyFacialDetails({bool startEyeSequence = false}) {
    final preset = characterExpressionPreset(
      _appearance.baseAppearanceId ?? _appearance.id,
      _currentExpression,
    );
    final mix = _resourceEmotion?.mixDurationEye ?? 0.24;
    final face = _activeResourceExpression;
    if (startEyeSequence && face?.eyeOpenAfterRepeat != null) {
      final rest = _resolveResourceClip(face!.eyeOpenAfterRepeat);
      final active = '${face.eyeOpen}_active';
      final entrance = _spineController!.skeletonData.findAnimation(active);
      if (rest != null && entrance != null && entrance.getDuration() > 0) {
        playCharacterEyeSequence(
          _spineController!.animationState,
          entrance: entrance,
          rest: rest,
          repeats: face.eyeOpenRepeatCount,
          mixDuration: mix,
        );
        _eyeEntrance = active;
      }
    }
    if (!_playingEyeEntrance) {
      _setFacialAnimation(11, _openEye, mixDuration: mix);
    }
    _setFacialAnimation(
      12,
      _resolveResourceClip(_activeResourceExpression?.eyebrow) ??
          _activeFacialDetail?.eyebrow ??
          preset.eyebrow,
      mixDuration: _resourceEmotion?.mixDurationEyebrow ?? 0.24,
    );
  }

  void _setFacialEffect(int track, String offAnimation, String? onAnimation) {
    final spineController = _spineController;
    if (!_spineReady || spineController == null) return;
    final state = spineController.animationState;
    final target =
        onAnimation != null &&
            spineController.skeletonData.findAnimation(onAnimation) != null
        ? onAnimation
        : offAnimation;
    if (state.getCurrent(track)?.getAnimation().getName() == target) return;
    _setFacialAnimation(track, target, loop: false, mixDuration: 0.18);
  }

  void _startSpeakingAnimation({
    AudioAmplitudeEnvelope? envelope,
    bool awaitingAudio = false,
  }) {
    _syntheticSpeech = !awaitingAudio;
    _playbackPosition = Duration.zero;
    _positionClock
      ..stop()
      ..reset();
    _activeSpeechEnvelope = envelope;
    _lipSyncDynamics = CharacterLipSyncDynamics(
      _resourceBehavior.lipSyncClosure,
    );
    _currentSpeechEnergy = envelope == null ? 0.45 : 0;
    widget.controller.frameRate.setActivity(FrameRateActivity.speech, true);
    if (_isCharacterSpeaking) {
      // A new audio clip continues the same conversation pose and blink cycle.
      return;
    }
    _isCharacterSpeaking = true;
    _speechStopwatch
      ..reset()
      ..start();
    _applyExpression(_currentExpression);
    _scheduleMicroMotion();
    _scheduleFacialDetailChange();
    _scheduleCharacterBlink();
  }

  void _pauseSpeakingBetweenSegments() {
    _syntheticSpeech = false;
    _positionClock.stop();
    _activeSpeechEnvelope = null;
    _lipSyncDynamics?.reset();
    _currentSpeechEnergy = 0;
    _lipSyncEntry?.setTrackTime(0);
  }

  void _stopSpeakingAnimation() {
    _microMotionTimer?.cancel();
    _blinkTimer?.cancel();
    _blinkRestoreTimer?.cancel();
    _speechBlinkClosed = false;
    _speechStopwatch.stop();
    _positionClock.stop();
    _isCharacterSpeaking = false;
    widget.controller.frameRate.setActivity(FrameRateActivity.speech, false);
    _activeSpeechEnvelope = null;
    _lipSyncDynamics?.reset();
    _lipSyncEntry = null;
    _currentSpeechEnergy = 0;
    _applyExpression(_currentExpression);
    _scheduleMicroMotion();
    _scheduleCharacterBlink();
    _scheduleFacialDetailChange();
  }

  void _restoreProceduralRig(SpineWidgetController controller) {
    _facePull.restore();
    if (identical(_cachedRigSkeleton, controller.skeleton)) {
      for (final entry in _rigBase.entries) {
        _rigBones[entry.key]
          ?..setX(entry.value.x)
          ..setY(entry.value.y)
          ..setRotation(entry.value.rotation);
      }
    }
    _rigBase.clear();
    _updateSceneWind(controller);
  }

  void _updateSceneWind(SpineWidgetController controller) {
    final name = _windAnimationName;
    if (name == null) return;
    final strength = _windEnvelope.advance(
      controller.updateDelta,
      characterWindForStage(widget.controller.selectedStageId),
    );
    final state = controller.animationState;
    final current = state.getCurrent(_windTrack);
    if (strength == 0) {
      if (current?.getAnimation().getName() == name) {
        state.setEmptyAnimation(_windTrack, 0.6);
      }
      return;
    }
    final entry = current?.getAnimation().getName() == name
        ? current!
        : (state.setAnimationByName(_windTrack, name, true)
            ..setMixBlend(MixBlend.replace)
            ..setMixDuration(0.6)
            ..setTimeScale(1.0));
    // This authored clip keys physics wind only. Replace avoids additive
    // accumulation; fading alpha scales it against the authored setup wind.
    entry.setAlpha(strength);
  }

  void _handleCallChanged() {
    if (!mounted) return;
    final wasActive = _callWasActive;
    final phase = _calls.snapshot.phase;
    final phaseChanged = phase != _lastCallUiPhase;
    _lastCallUiPhase = phase;
    if (_calls.active && !_callWasActive) _cancelSpeechPlayback();
    _callWasActive = _calls.active;
    if (_calls.speaking &&
        _calls.snapshot.contact?.id ==
            'primary:${widget.controller.activeCharacterId}') {
      if (!_isCharacterSpeaking) _startSpeakingAnimation();
    } else if (_isCharacterSpeaking &&
        _speechCancellation == null &&
        (wasActive || _callWasActive)) {
      _stopSpeakingAnimation();
    }
    // Captions and elapsed time repaint their small controls through the shared
    // controller. Do not rebuild the character scene for every clock tick.
    if (phaseChanged) setState(() {});
  }

  void _prepareSpeechFrame(SpineWidgetController controller) {
    final wake = _wakePerformance;
    if (wake != null) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      final visible =
          widget.pageActive &&
          !widget.pauseCharacterAnimation &&
          (lifecycle == null || lifecycle == AppLifecycleState.resumed);
      wake.advance(visible ? controller.updateDelta : 0);
      if (wake.finished && !_wakeCompletionScheduled) {
        _wakeCompletionScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && identical(_wakePerformance, wake)) {
            _finishWakePerformance();
          }
        });
      }
      return;
    }
    if (_calls.active &&
        _calls.snapshot.contact?.id ==
            'primary:${widget.controller.activeCharacterId}') {
      final energy = _calls.speaking ? _calls.playbackLevel.value : 0.0;
      _currentSpeechEnergy = energy;
      _lipSyncEntry?.setTrackTime(
        (_lipSyncEntry?.getAnimation().getDuration() ?? 0) * energy * 0.48,
      );
      return;
    }
    final playing =
        _isCharacterSpeaking && (_syntheticSpeech || _positionClock.isRunning);
    final position = _syntheticSpeech
        ? _speechStopwatch.elapsed
        : interpolatedSpeechPosition(_playbackPosition, _positionClock.elapsed);
    final seconds = position.inMicroseconds / 1000000;
    if (playing && _activeSpeechEnvelope != null) {
      _sampleSpeechEnvelope(position);
    } else if (!playing) {
      _currentSpeechEnergy = 0;
      _lipSyncEntry?.setTrackTime(0);
    }
    final entry = _lipSyncEntry;
    if (playing && _activeSpeechEnvelope == null && entry != null) {
      final phase = (seconds * 5.2) % 1;
      final closure = phase < 0.28;
      final pulse = closure ? 0.0 : sin((phase - 0.28) / 0.72 * pi).abs();
      _currentSpeechEnergy = closure ? 0 : 0.24 + pulse * 0.46;
      entry.setTrackTime(
        entry.getAnimation().getDuration() * _currentSpeechEnergy * 0.48,
      );
    }
  }

  void _applySpeakingHeadMotion(SpineWidgetController controller) {
    final delta = controller.updateDelta;
    // Resolve gaze against this frame's authored world pose, without advancing
    // physics. The drawable steps physics once AFTER these local offsets.
    controller.skeleton.updateWorldTransform(Physics.none);
    final profile = _performanceDirector.profile;
    final aimBones = profile.aimBones;
    final rollBones = profile.rollBones;
    final skeleton = controller.skeleton;
    if (!identical(_cachedRigSkeleton, skeleton) ||
        !identical(_cachedRigProfile, profile)) {
      _cachedRigSkeleton = skeleton;
      _cachedRigProfile = profile;
      _rigBones.clear();
      for (final name in {
        ...aimBones.values,
        ...rollBones.values,
        ...characterBodyGazeBones,
        'control_aim_eye',
        'control_aim_head',
        'control_aim_body',
        'control_eye',
        'control_handle_eye',
        'control_roll_head',
        'control_roll_neck',
        'control_roll_body_upper',
        'control_roll_body_lower',
        'eyeball_L',
        'eyeball_R',
        'head',
        'neck',
      }) {
        final bone = resolveOptionalRigBone(name, skeleton.findBone);
        if (bone != null) _rigBones[name] = bone;
      }
    }
    for (final entry in _rigBones.entries) {
      final bone = entry.value;
      _rigBase[entry.key] = (
        x: bone.getX(),
        y: bone.getY(),
        rotation: bone.getRotation(),
      );
    }
    _applyEyeGaze(controller);

    // This director advances on frame delta, not per-audio-clip position.
    // Its target/hold transitions continue through TTS sentence boundaries.
    final awakeParts = _performanceDirector.sample(
      delta: delta,
      emotion: _currentExpression.name,
      speaking: _isCharacterSpeaking,
      energy: _currentSpeechEnergy,
      enhanceConversation:
          !widget.pauseCharacterAnimation && !widget.controller.continuousAsmr,
      suppressed:
          _awaitingWake ||
          _tapReactionActive ||
          _gazePointer != null ||
          _performanceQueue.isNotEmpty ||
          (_motionBlocksProcedural &&
              !_performanceDirector.hasActiveAttitudeCue),
    );
    final sleepFrame = _startupSleepMotion.sample(
      delta: delta,
      sleeping: _awaitingWake && !_waking,
    );
    final parts = sleepFrame.merge(awakeParts);
    for (final entry in parts.entries) {
      if (_tapReactionActive) break;
      // Automatic gaze uses the same visible eyeball joints as pointer gaze.
      // Merely moving an aim marker may not drive the eyes in every skin.
      if (entry.key == 'eye') {
        var moved = false;
        for (final side in ['L', 'R']) {
          final eye = controller.skeleton.findBone('eyeball_$side');
          final parent = eye?.getParent();
          if (eye == null || parent == null) continue;
          final a = parent.worldToLocal(eye.getWorldX(), eye.getWorldY());
          final b = parent.worldToLocal(
            eye.getWorldX() + entry.value.yaw * 28,
            eye.getWorldY() + entry.value.pitch * 22,
          );
          eye
            ..setX(eye.getX() + b.x - a.x)
            ..setY(eye.getY() + b.y - a.y);
          moved = true;
        }
        if (moved) continue;
      }
      final aim = resolveOptionalRigBone(
        aimBones[entry.key] ??
            (entry.key == 'head' || entry.key == 'body' || entry.key == 'eye'
                ? 'control_aim_${entry.key}'
                : null),
        controller.skeleton.findBone,
      );
      if (aim != null) {
        // Scale in rig-local units; never translate the skeleton root or hips.
        final reach = max(aim.getData().getY().abs(), 80.0).clamp(80.0, 180.0);
        aim
          ..setX(aim.getX() + entry.value.yaw * reach * 0.45)
          ..setY(aim.getY() + entry.value.pitch * reach * 0.35);
      }
      final roll = resolveOptionalRigBone(
        rollBones[entry.key] ??
            switch (entry.key) {
              'head' => 'control_roll_head',
              'body' => 'control_roll_body_upper',
              _ => null,
            },
        controller.skeleton.findBone,
      );
      if (roll != null) {
        // Authored roll controls are IK targets, not rotating body joints.
        final distance = entry.key == 'body' ? 64.0 : 40.0;
        roll.setX(roll.getX() + entry.value.roll * distance);
      } else if (aim == null && entry.key == 'head') {
        final head = controller.skeleton.findBone('head');
        head?.setRotation(head.getRotation() + entry.value.roll * 14);
      }
    }
  }

  void _applyEyeGaze(SpineWidgetController controller) {
    final pointer = _gazePointer;
    final startedAt = _gazeStartedAt;
    if (pointer == null || startedAt == null) return;
    final skeleton = controller.skeleton;
    final influence = _gazeHeld && widget.controller.gazeTrackingEnabled
        ? 1.0
        : characterGazeInfluence(DateTime.now().difference(startedAt));
    if (influence <= 0) {
      _gazePointer = null;
      _gazeStartedAt = null;
      _bodyGaze.reset();
      return;
    }

    final finger = _resourceBehavior.fingerTracking;
    final face =
        skeleton.findBone(finger.centerBone) ?? skeleton.findBone('head');
    if (face == null) return;
    final origin = Offset(face.getWorldX(), face.getWorldY());
    final offset = gazeControlOffset(
      face: origin,
      pointer: pointer,
      maxDistance: finger.maxRange,
    );
    final controlTarget =
        skeleton.findBone('control_aim_eye') ??
        skeleton.findBone('control_eye') ??
        skeleton.findBone('control_handle_eye');
    final controlParent = controlTarget?.getParent();
    final rigOffset = controlParent == null
        ? offset
        : () {
            final a = controlParent.worldToLocal(origin.dx, origin.dy);
            final b = controlParent.worldToLocal(
              origin.dx + offset.dx,
              origin.dy + offset.dy,
            );
            return Offset(b.x - a.x, b.y - a.y);
          }();
    var movedEyes = false;
    for (final side in ['L', 'R']) {
      final eye = skeleton.findBone('eyeball_$side');
      final parent = eye?.getParent();
      if (eye == null || parent == null) continue;
      final a = parent.worldToLocal(origin.dx, origin.dy);
      final b = parent.worldToLocal(
        origin.dx + offset.dx,
        origin.dy + offset.dy,
      );
      final localOffset = Offset(b.x - a.x, b.y - a.y);
      eye
        ..setX(eye.getX() + localOffset.dx * influence * 0.20)
        ..setY(eye.getY() + localOffset.dy * influence * 0.20);
      movedEyes = true;
    }
    if (!movedEyes && controlTarget != null) {
      controlTarget
        ..setX(controlTarget.getX() + rigOffset.dx * influence)
        ..setY(controlTarget.getY() + rigOffset.dy * influence);
    }
    final offsets = _bodyGaze.sample(
      direction: offset / 140,
      delta: controller.updateDelta,
      influence: influence,
      standing: _appearance.isStanding,
      crossLegged: _sittingId == 'sitting_agura',
      allowShoulders:
          _currentIdleAnimation == _appearance.idleAnimations.firstOrNull,
      busy: _motionBusy,
      tapReaction: _tapReactionActive,
      delay: finger.delay,
      headScale: finger.headScale,
      bodyScale: finger.bodyScale,
      headThreshold: finger.headThreshold,
      bodyThreshold: finger.bodyThreshold,
    );
    for (final entry in offsets.entries) {
      final bone = skeleton.findBone(entry.key);
      if (bone == null) continue;
      final translation = entry.value.translation;
      final parent = bone.getParent();
      // Convert separately for each control: eye, torso and roll controls do
      // not share a parent coordinate system (especially in standing skins).
      final local = parent == null
          ? translation
          : () {
              final a = parent.worldToLocal(bone.getWorldX(), bone.getWorldY());
              final b = parent.worldToLocal(
                bone.getWorldX() + translation.dx,
                bone.getWorldY() + translation.dy,
              );
              return Offset(b.x - a.x, b.y - a.y);
            }();
      bone
        ..setX(bone.getX() + local.dx)
        ..setY(bone.getY() + local.dy)
        ..setRotation(bone.getRotation() + entry.value.rotation);
    }
  }

  void _updateGaze(Offset position) {
    final c = _spineController;
    if (!widget.controller.gazeTrackingEnabled || !_spineReady || c == null) {
      return;
    }
    _gazePointer = c.toSkeletonCoordinates(position);
    if (!_gazeHeld) {
      widget.controller.frameRate.setActivity(
        FrameRateActivity.characterMotion,
        true,
      );
    }
    _gazeHeld = true;
    _gazeStartedAt = DateTime.now();
  }

  bool _beginFacePull(Offset position) {
    final controller = _spineController;
    if (!widget.pageActive ||
        !_spineReady ||
        controller == null ||
        !controller.isPlaying ||
        widget.pauseCharacterAnimation ||
        _tapReactionActive ||
        !_facePull.begin(
          controller.skeleton,
          controller.toSkeletonCoordinates(position),
        )) {
      return false;
    }
    _endGaze();
    widget.controller.frameRate.setActivity(FrameRateActivity.touch, true);
    return true;
  }

  void _updateFacePull(Offset position) {
    final controller = _spineController;
    if (!widget.pageActive || widget.pauseCharacterAnimation) {
      _cancelFacePull();
      return;
    }
    if (!_facePull.isDragging || controller == null) return;
    _facePull.drag(controller.toSkeletonCoordinates(position));
  }

  void _endFacePull() {
    widget.controller.frameRate.setActivity(
      FrameRateActivity.touch,
      _touchPhysics.isTouching,
    );
    if (!_facePull.active) return;
    _facePull.release();
    widget.controller.frameRate.boost(
      FrameRateActivity.touch,
      duration: const Duration(milliseconds: 700),
    );
  }

  void _cancelFacePull() {
    _facePull.reset();
    _touchPhysics.reset();
    widget.controller.frameRate.setActivity(FrameRateActivity.touch, false);
  }

  void _beginTouchPhysics(CharacterTouchSample sample) {
    final controller = _spineController;
    if (!widget.pageActive ||
        widget.pauseCharacterAnimation ||
        !_spineReady ||
        controller == null ||
        !controller.isPlaying) {
      return;
    }
    if (_touchPhysics.begin(
      controller.skeleton,
      controller.toSkeletonCoordinates(sample.position),
    )) {
      widget.controller.frameRate.setActivity(FrameRateActivity.touch, true);
    }
    final touchedPart = _touchPhysics.touchedBodyPart;
    if (touchedPart != null) {
      widget.controller.recordBodySensitivityTouch(touchedPart);
    }
  }

  void _moveTouchPhysics(CharacterTouchSample sample) {
    final controller = _spineController;
    if (!widget.pageActive ||
        widget.pauseCharacterAnimation ||
        controller == null) {
      return;
    }
    if (!_touchPhysics.isTouching) return;
    final point = controller.toSkeletonCoordinates(sample.position);
    // Convert the normalized screen direction through the fitted Spine view,
    // retaining magnitude while accounting for its Y direction and transform.
    final origin = controller.toSkeletonCoordinates(Offset.zero);
    final xAxis = controller.toSkeletonCoordinates(const Offset(1, 0)) - origin;
    final yAxis = controller.toSkeletonCoordinates(const Offset(0, 1)) - origin;
    final direction = xAxis * sample.velocity.dx + yAxis * sample.velocity.dy;
    final speed = sample.velocity.distance;
    final velocity = direction.distance > 1e-9
        ? direction / direction.distance * speed
        : Offset.zero;
    _touchPhysics.move(point, velocity);
    final touchedPart = _touchPhysics.touchedBodyPart;
    if (touchedPart != null) {
      widget.controller.recordBodySensitivityTouch(touchedPart);
    }
    widget.controller.frameRate.setActivity(
      FrameRateActivity.touch,
      _facePull.isDragging || _touchPhysics.active,
    );
  }

  void _endTouchPhysics() {
    final hadPhysics = _touchPhysics.active;
    _touchPhysics.release();
    widget.controller.frameRate.setActivity(
      FrameRateActivity.touch,
      _facePull.isDragging,
    );
    if (hadPhysics &&
        widget.pageActive &&
        !widget.pauseCharacterAnimation &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      widget.controller.frameRate.boost(
        FrameRateActivity.touch,
        duration: const Duration(milliseconds: 1800),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _cancelFacePull();
      _dialoguePerformancePlayback?.cancelPending();
    }
  }

  void _endGaze() {
    if (_gazePointer != null && _gazeHeld) {
      _gazeHeld = false;
      widget.controller.frameRate.setActivity(
        FrameRateActivity.characterMotion,
        false,
      );
      widget.controller.frameRate.boost(
        FrameRateActivity.characterMotion,
        duration: characterGazeReleaseDuration,
      );
      _gazeStartedAt = DateTime.now().subtract(characterGazeHoldDuration);
    }
  }

  void _updateLipSyncFromPlaybackPosition(Duration position) {
    if (!_isCharacterSpeaking) return;
    _playbackPosition = position;
    _positionClock.reset();
  }

  void _sampleSpeechEnvelope(Duration position) {
    final envelope = _activeSpeechEnvelope;
    final entry = _lipSyncEntry;
    if (!_isCharacterSpeaking || envelope == null) return;
    final energy =
        _lipSyncDynamics?.sample(envelope, position) ??
        envelope.valueAt(position);
    _currentSpeechEnergy = energy;
    final mouthOpen = _resourceBehavior.lipSyncClosure.enabled
        ? energy * 0.48
        : energy < 0.08
        ? 0.0
        : (pow((energy - 0.08) / 0.92, 0.78) * 0.48).clamp(0.0, 0.48);
    entry?.setTrackTime(entry.getAnimation().getDuration() * mouthOpen);
  }

  void _scheduleFacialDetailChange() {
    if (_awaitingWake ||
        widget.controller.continuousAsmr ||
        widget.pauseCharacterAnimation) {
      _facialDetailTimer?.cancel();
      return;
    }
    if (!mounted || !_spineReady || _facialDetailTimer?.isActive == true) {
      return;
    }
    final timing = _resourceBehavior.expressionInterval;
    _facialDetailTimer = Timer(
      timing != null
          ? _randomDuration(timing.minimum, timing.maximum)
          : _isCharacterSpeaking
          ? _randomDuration(6, 10)
          : _randomDuration(8, 14),
      _rotateFacialDetail,
    );
  }

  void _rotateFacialDetail() {
    if (_awaitingWake) return;
    if (!mounted ||
        _tapReactionActive ||
        !_spineReady ||
        _spineController == null) {
      _scheduleFacialDetailChange();
      return;
    }
    final skeletonData = _spineController!.skeletonData;
    if (_speechBlinkClosed) {
      _facialDetailTimer = Timer(
        const Duration(milliseconds: 400),
        _rotateFacialDetail,
      );
      return;
    }
    if (_resourceEmotion?.expressionSets.isNotEmpty ?? false) {
      _applyExpression(
        _currentExpression,
        clearQueuedActions: false,
        renewExpression: true,
      );
      _scheduleFacialDetailChange();
      return;
    }
    final candidates =
        characterFacialDetails(
              _appearance.baseAppearanceId ?? _appearance.id,
              _currentExpression,
            )
            .where(
              (detail) =>
                  skeletonData.findAnimation(detail.eye) != null &&
                  skeletonData.findAnimation(detail.eyebrow) != null,
            )
            .toList();
    if (candidates.isNotEmpty) {
      final detail = candidates[_random.nextInt(candidates.length)];
      _activeFacialDetail = detail;
      _applyFacialDetails();
    }
    _scheduleFacialDetailChange();
  }

  void _scheduleCharacterBlink() {
    _blinkTimer?.cancel();
    if (_awaitingWake ||
        widget.controller.continuousAsmr ||
        widget.pauseCharacterAnimation) {
      return;
    }
    if (!mounted || !_spineReady || !_appearance.animated) return;
    _blinkBeat = chooseCharacterBlink(
      _performanceDirector.profile.tensionProfile(
        _currentExpression.name,
        _performanceDirector.tensionBand,
      ),
      _random,
    );
    _blinkTimer = Timer(
      Duration(milliseconds: (_blinkBeat.gap * 1000).round()),
      _performCharacterBlink,
    );
  }

  void _performCharacterBlink() {
    if (_awaitingWake || !mounted || !_spineReady || _spineController == null) {
      return;
    }
    // Tap animations own the eyes; semantic gestures and held gaze should not
    // be interrupted by a long eyes-closed idle beat.
    if (_tapReactionActive ||
        _playingEyeEntrance ||
        _speechBlinkClosed ||
        ((_motionBusy || _gazeHeld) && _blinkBeat.closedFor > .2)) {
      _scheduleCharacterBlink();
      return;
    }
    final details = characterFacialDetails(
      _appearance.baseAppearanceId ?? _appearance.id,
      _currentExpression,
    );
    final detail =
        _activeFacialDetail ?? (details.isEmpty ? null : details.first);
    final closedEye =
        _resolveResourceClip(_activeResourceExpression?.eyeClosed) ??
        detail?.closedEye;
    if (closedEye != null &&
        _spineController!.skeletonData.findAnimation(closedEye) != null) {
      _speechBlinkClosed = true;
      _setFacialAnimation(
        11,
        closedEye,
        loop: false,
        mixDuration: _blinkBeat.fast ? 0.03 : 0.055,
      );
      _blinkRestoreTimer?.cancel();
      _blinkRestoreTimer = Timer(
        Duration(milliseconds: (_blinkBeat.closedFor * 1000).round()),
        () {
          _speechBlinkClosed = false;
          if (!mounted || !_spineReady || _tapReactionActive) return;
          _setFacialAnimation(11, _openEye, mixDuration: 0.09);
        },
      );
    }
    _scheduleCharacterBlink();
  }

  void _scheduleMicroMotion() {
    _microMotionTimer?.cancel();
    if (_awaitingWake ||
        widget.controller.continuousAsmr ||
        widget.pauseCharacterAnimation) {
      return;
    }
    if (!_spineReady || !_appearance.animated) return;
    // Speech uses the existing beat cadence for body and hand motion.
    final interval = ConversationMotionPolicy.intervalSeconds(
      speaking: _isCharacterSpeaking,
      idleMinimum: _resourceEmotion?.poseRerollIntervalMin ?? 5,
      idleMaximum: _resourceEmotion?.poseRerollIntervalMax ?? 8,
    );
    final delay = _randomDuration(interval.minimum, interval.maximum);
    _microMotionTimer = Timer(delay, () {
      if (!mounted) return;
      if (_tapReactionActive || _gazePointer != null) {
        _scheduleMicroMotion();
        return;
      }
      final recentlyActed =
          _lastSemanticActionAt != null &&
          DateTime.now().difference(_lastSemanticActionAt!) <
              const Duration(milliseconds: 2300);
      if (!recentlyActed) _playAmbientMotion();
      _scheduleMicroMotion();
    });
  }

  void _playAmbientMotion() {
    if (_awaitingWake) return;
    if (!ConversationMotionPolicy.canAnimate(
          resourcesReady: _spineReady,
          paused:
              widget.pauseCharacterAnimation ||
              widget.controller.continuousAsmr,
          tapActive: _tapReactionActive,
          gazeActive: _gazePointer != null,
          explicitMotionActive: _motionBusy,
          pendingExplicit: _performanceQueue.isNotEmpty,
        ) ||
        _motionGroups.isEmpty) {
      return;
    }
    final band = _performanceDirector.profile.tensionProfile(
      _currentExpression.name,
      _performanceDirector.tensionBand,
    );
    final poseTypes =
        (_resourceEmotion?.basePoses ?? const <ResourceBasePose>[])
            .where((pose) => pose.id == _currentIdleAnimation)
            .expand((pose) => pose.poseTypeIds)
            .toList();
    final poseType = _resourceBehavior.choosePoseType(
      poseTypes,
      _activePoseType,
      _random,
    );
    _activePoseType = poseType;
    final activePose = poseType ?? _currentIdleAnimation;
    final torso = idleTorsoWeights(band, [?activePose]);
    final arms = conversationArmWeights(
      _performanceDirector.profile.emotionProfiles,
      _currentExpression.name,
      _expressionIntensity,
      activePose,
    );
    final now = DateTime.now();
    final allowSpeakingLeg = ConversationMotionPolicy.shouldPlayLeg(
      speaking: _isCharacterSpeaking,
      sittingId: _appearance.isStanding ? 'standing' : _sittingId,
      occupancy: 'C',
      groupId: 'grp_c_01',
      roll: _random.nextDouble(),
      resourcesReady: _spineReady,
      sinceLastLeg: _lastConversationLegAt == null
          ? null
          : now.difference(_lastConversationLegAt!),
    );
    // Arm and torso weights use different scales (standing arms can reach
    // thousands). Give quiet hands a share of beats, then weight within it.
    final allowSpeakingHands = _isCharacterSpeaking && _random.nextDouble() < .4;
    final idleWeights = <String, double>{
      if (arms != null)
        for (final group in _motionGroups.where(
          (g) => g.occupancy.contains('F') || g.occupancy.contains('G') ||
              g.occupancy == 'B',
        ))
          group.id: arms[group.id] ?? 0,
      if (torso != null)
        for (final group in _motionGroups.where(
          (g) => g.occupancy.contains('E') || g.occupancy.contains('H'),
        ))
          group.id: torso[group.id] ?? 0,
      if (allowSpeakingLeg)
        for (final group in _motionGroups.where(
          (g) => g.occupancy == 'C' && g.id == 'grp_c_01',
        ))
          group.id: ConversationMotionPolicy.speakingLegWeight,
    };
    // Idle uses authored weights only; explicit zero means disabled. Semantic
    // actions still have access to the full compatible gesture catalogue.
    final candidates = _motionGroups
        .where(
          (group) =>
              (!_isCharacterSpeaking ||
                  isSpeakingTorsoMotion(group.occupancy, torso?[group.id]) ||
                  (allowSpeakingHands &&
                      isConversationHandRest(group.id, group.occupancy, _sittingId)) ||
                  (allowSpeakingLeg &&
                      group.occupancy == 'C' &&
                      group.id == 'grp_c_01')) &&
              (idleWeights[group.id] ??
                      group.weightFor(_currentExpression, poseType: poseType)) >
                  0 &&
              _isPromptPlayableMotionGroup(group),
        )
        .toList(growable: false);
    if (candidates.isEmpty) return;
    final legs = candidates
        .where((g) => g.occupancy == 'C')
        .toList(growable: false);
    final hands = candidates
        .where((g) => allowSpeakingHands && g.occupancy == 'FG')
        .toList(growable: false);
    final pool = allowSpeakingLeg && legs.isNotEmpty
        ? legs
        : hands.isNotEmpty
        ? hands
        : candidates;
    final group = selectCharacterAmbientMotionGroup(
      groups: pool,
      expression: _currentExpression,
      pose: _currentIdleAnimation,
      recentGroupIds: _recentAmbientGroupIds.toSet(),
      random: _random,
      allowLargePostureChanges:
          !_isCharacterSpeaking && !_resourceBehavior.fixedBasePoseMode,
      allowSubtleLegChanges: allowSpeakingLeg,
      authoredOnly: true,
      sittingId: _sittingId,
      poseType: poseType,
      groupWeights: idleWeights,
    );
    // The resource's keyless rest keeps the base pose and procedural
    // breathing running without claiming a torso track.
    if (group == null ||
        (group.id == 'grp_eh_00' && group.animation1 == 'motion_add_E_000_active')) {
      return;
    }
    final played = _playMotionGroup(
      group,
      ambient: true,
      alphaScale: ConversationMotionPolicy.alphaScale(
        speaking: _isCharacterSpeaking,
        occupancy: group.occupancy,
        groupId: group.id,
      ),
    );
    if (!played) return;
    _recentAmbientGroupIds
      ..remove(group.id)
      ..add(group.id);
    if (_recentAmbientGroupIds.length > 5) _recentAmbientGroupIds.removeAt(0);
    if (_isCharacterSpeaking && group.occupancy == 'C') {
      _lastConversationLegAt = now;
    }
  }

  void _applySpeechSegmentPerformance(
    RyzaPerformanceSegment segment, {
    required bool showFace,
  }) {
    if (!_usesProtectedSpine) return;
    if (segment.posture case final posture?) _selectPosture(posture);
    if (segment.expression case final expression? when showFace) {
      _applyExpression(
        expression,
        intensity: segment.expressionIntensity,
        clearQueuedActions: false,
      );
    }
    if (segment.action case final action?) _performSemanticAction(action);
    for (final id in segment.motionGroupIds.take(2)) {
      _performMotionGroupIntent(id);
    }
  }

  void _performSemanticAction(CharacterAction action) {
    if (action == CharacterAction.none || !_spineReady || _tapReactionActive) {
      return;
    }
    _yieldAmbientMotionToExplicitIntent();
    _performanceQueue.add(action, _currentExpression, DateTime.now());
    _drainPerformanceQueue();
  }

  void _performMotionGroupIntent(String motionGroupId) {
    if (!_spineReady || _tapReactionActive) {
      RuntimeLog.instance.warning(
        'ActionPlanner',
        '动作拦截：$motionGroupId；spineReady=$_spineReady，触碰反应=$_tapReactionActive',
      );
      return;
    }
    final normalized = characterMotionGroupIdFromTag(motionGroupId);
    if (normalized == null) {
      RuntimeLog.instance.warning('ActionPlanner', '动作标签格式无效：$motionGroupId');
      return;
    }
    final group = _motionGroups.cast<CharacterMotionGroup?>().firstWhere(
      (candidate) =>
          candidate?.id == normalized &&
          _isPromptPlayableMotionGroup(candidate!),
      orElse: () => null,
    );
    final recipe = _motionRecipes
        .where((r) => r.id == normalized && _canPlayRecipe(r))
        .firstOrNull;
    if (group == null && recipe == null) {
      RuntimeLog.instance.warning(
        'ActionPlanner',
        '资源或姿态不兼容：$normalized；基础动画=$_currentIdleAnimation，坐姿=$_sittingId',
      );
      return;
    }
    _yieldAmbientMotionToExplicitIntent();
    _performanceQueue.addMotionGroup(
      normalized,
      _currentExpression,
      DateTime.now(),
    );
    _drainPerformanceQueue();
  }

  void _yieldAmbientMotionToExplicitIntent() {
    if (_ambientMotionTokens.isEmpty) return;
    for (final token in _ambientMotionTokens.toList(growable: false)) {
      _releaseMotionLease(token, 0.18);
    }
    // The next explicit entrance supplies the blend; don't make an intention
    // wait for the default motion's hold/release window.
    if (_motionReleaseTimers.isEmpty && !_motionLayers.isNotEmpty) {
      _motionBusyUntil = null;
    }
  }

  final _performanceQueue = CharacterPerformanceQueue(
    onDiagnostic: (message) {
      if (message.startsWith('过期丢弃') || message.startsWith('队列已满')) {
        RuntimeLog.instance.warning('ActionPlanner', message);
      }
    },
  );
  final List<String> _recentDialogueActions = [];
  void _rememberDialogueAction(String id) {
    _recentDialogueActions.add(id);
    if (_recentDialogueActions.length > 4) _recentDialogueActions.removeAt(0);
  }

  String? _lastQueueWaitReason;
  Timer? _performanceQueueTimer;

  void _clearPerformanceQueue() {
    _lastQueueWaitReason = null;
    _performanceQueueTimer?.cancel();
    _performanceQueue.clear();
  }

  void _drainPerformanceQueue() {
    _performanceQueueTimer?.cancel();
    if (!mounted || !_spineReady || _tapReactionActive) {
      if (_performanceQueue.isNotEmpty) {
        RuntimeLog.instance.warning(
          'ActionPlanner',
          '停止调度：mounted=$mounted，spineReady=$_spineReady，触碰反应=$_tapReactionActive',
        );
      }
      _performanceQueue.clear();
      return;
    }
    final now = DateTime.now();
    final coolingDown =
        _lastSemanticActionAt != null &&
        now.difference(_lastSemanticActionAt!) < const Duration(seconds: 3);
    final queued = _performanceQueue.peek(now);
    final queuedGroup = queued?.motionGroupId == null
        ? null
        : _motionGroups
              .where(
                (group) =>
                    group.id == queued!.motionGroupId &&
                    _isPromptPlayableMotionGroup(group),
              )
              .firstOrNull;
    final canOverlap =
        queuedGroup != null &&
        _motionLayers.canOverlap(queuedGroup.occupiedTracks);
    if ((_motionBusy || coolingDown) && !canOverlap) {
      if (_performanceQueue.isNotEmpty) {
        final reason =
            '等待：当前动作=$_activeMotionGroupId；忙碌=$_motionBusy；冷却=$coolingDown';
        if (_lastQueueWaitReason != reason) {
          RuntimeLog.instance.infoRateLimited(
            'ActionPlanner',
            'queue-wait',
            reason,
          );
          _lastQueueWaitReason = reason;
        }
        _performanceQueueTimer = Timer(
          const Duration(milliseconds: 200),
          _drainPerformanceQueue,
        );
      }
      return;
    }
    _lastQueueWaitReason = null;
    final cue = _performanceQueue.take(now);
    if (cue == null) return;
    _applyExpression(cue.expression, clearQueuedActions: false);
    if (cue.motionGroupId case final motionGroupId?) {
      _playMotionGroupNow(motionGroupId);
    } else {
      _playSemanticActionNow(cue.action);
      if (_motionBusy) _rememberDialogueAction(cue.action.name);
    }
    if (_performanceQueue.isNotEmpty) {
      _performanceQueueTimer = Timer(
        const Duration(milliseconds: 200),
        _drainPerformanceQueue,
      );
    }
  }

  void _playMotionGroupNow(String motionGroupId) {
    if (!_spineReady || _tapReactionActive) {
      RuntimeLog.instance.warning(
        'ActionPlanner',
        '播放前拦截：$motionGroupId；ready=$_spineReady，触碰=$_tapReactionActive，忙碌=$_motionBusy',
      );
      return;
    }
    final recipe = _motionRecipes
        .where((r) => r.id == motionGroupId && _canPlayRecipe(r))
        .firstOrNull;
    if (recipe != null) {
      if (_motionBusy) return;
      RuntimeLog.instance.infoRateLimited(
        'ActionPlanner',
        'recipe-play',
        '播放组合：${recipe.id} ${recipe.name}（${recipe.stages.length}阶段）',
      );
      _playRecipeStage(recipe, 0);
      _rememberDialogueAction(recipe.id);
      _lastSemanticActionAt = DateTime.now();
      _recentAmbientGroupIds
        ..remove(recipe.id)
        ..add(recipe.id);
      if (_recentAmbientGroupIds.length > 5) _recentAmbientGroupIds.removeAt(0);
      return;
    }
    final group = chooseCharacterMotionVariant(
      _motionGroups.where(
        (candidate) =>
            candidate.id == motionGroupId && _isPromptPlayableMotionGroup(candidate),
      ),
      _lastVariantsByGroup[motionGroupId],
      _random,
    );
    if (_motionBusy &&
        (group == null || !_motionLayers.canOverlap(group.occupiedTracks))) {
      RuntimeLog.instance.warning('ActionPlanner', '动作占用冲突：$motionGroupId');
      return;
    }
    // The model already chose face explicitly. Auto-pairing is for manual
    // previews only; otherwise an action silently replaces the dialogue face.
    if (group != null && _playMotionGroup(group)) {
      _rememberDialogueAction(group.id);
      _lastSemanticActionAt = DateTime.now();
    } else {
      RuntimeLog.instance.warning(
        'ActionPlanner',
        '播放失败：$motionGroupId；资源或姿态已变化',
      );
    }
  }

  void _playSemanticActionNow(CharacterAction action) {
    if (!_spineReady ||
        _tapReactionActive ||
        _motionBusy ||
        action == CharacterAction.none) {
      return;
    }
    final now = DateTime.now();
    if (_lastSemanticActionAt != null &&
        now.difference(_lastSemanticActionAt!) < const Duration(seconds: 3)) {
      return;
    }
    final attitude = switch (action) {
      CharacterAction.acknowledge => 'agree',
      CharacterAction.disagree => 'deny',
      CharacterAction.think => 'question',
      _ => null,
    };
    final bindings = _resourceEmotion?.fixedGestureBindingsByAttitude[attitude];
    if (bindings != null) {
      final selected = chooseResourceWeighted(
        bindings.where(
          (binding) =>
              _resolveResourceClip(binding.oneShotAnimation) != null ||
              _motionGroups.any(
                (group) =>
                    group.id == binding.fixedGestureId &&
                    _canPlayMotionGroup(group),
              ),
        ),
        (binding) => binding.weight,
        _random,
      );
      if (selected != null) {
        final animation = _resolveResourceClip(selected.oneShotAnimation);
        if (animation != null && _playOneShotAnimation(animation)) {
          _lastSemanticActionAt = now;
          return;
        }
        for (final group in _motionGroups.where(
          (group) =>
              group.id == selected.fixedGestureId && _canPlayMotionGroup(group),
        )) {
          if (_playMotionGroup(group)) {
            _lastSemanticActionAt = now;
            return;
          }
        }
      }
      // An authored empty/disabled binding means no gesture for this attitude.
      return;
    }
    if (attitude != null) {
      final candidate = chooseResourceWeighted(
        _performanceDirector.profile
            .oneShotAttitudes(attitude)
            .where(
              (driver) =>
                  _resolveResourceClip(driver['oneShotAnimation'] as String) !=
                  null,
            ),
        (driver) => (driver['weight'] as num?)?.toDouble() ?? 0,
        _random,
      );
      if (candidate != null) {
        final animation = _resolveResourceClip(
          candidate['oneShotAnimation'] as String,
        );
        if (animation != null && _playOneShotAnimation(animation)) {
          _performanceDirector.cueAttitude(candidate);
          _lastSemanticActionAt = now;
          return;
        }
      }
    }
    final plan = characterActionPlan(
      _appearance.baseAppearanceId ?? _appearance.id,
      action,
    );
    final candidates = _motionGroups
        .where(
          (group) =>
              plan.motionGroupIds.contains(group.id) &&
              _canPlayMotionGroup(group),
        )
        .toList();
    final variants = <String, int>{};
    for (final group in candidates) {
      variants[group.id] = (variants[group.id] ?? 0) + 1;
    }
    final group = chooseResourceWeighted(
      candidates,
      (group) => group.weightFor(_currentExpression) / variants[group.id]!,
      _random,
    );
    if (group != null && _playMotionGroup(group)) {
      _lastSemanticActionAt = now;
      return;
    }
    // A casual joke or comforting sentence need not become a double peace sign
    // or a full reach/hug. Keep its face/driver when no authored arm fits.
    if (action == CharacterAction.playful ||
        action == CharacterAction.comfort ||
        action == CharacterAction.shy) {
      return;
    }
    if (candidates.isNotEmpty &&
        (action == CharacterAction.wave ||
            action == CharacterAction.surprised)) {
      if (_playMotionGroup(candidates[_random.nextInt(candidates.length)])) {
        _lastSemanticActionAt = now;
        return;
      }
    }
    final fallback = plan.oneShotFallback;
    if (fallback != null && _playOneShotAnimation(fallback)) {
      _lastSemanticActionAt = now;
    }
  }

  @override
  void dispose() {
    _cancelWakePerformance(nativeAlive: false);
    _cancelDialoguePerformance();
    widget.controller.removeDataResetListener(_calls.prepareForDataReset);
    _calls.removeListener(_handleCallChanged);
    _calls.dispose();
    _companionRuntime.removeListener(_handleCompanionRuntimeChange);
    WidgetsBinding.instance.removeObserver(this);
    // The child drawable may already be freed; do not touch native pointers.
    _facePull.reset(restorePose: false);
    _touchPhysics.reset(resetNative: false);
    widget.controller.frameRate.setActivity(FrameRateActivity.touch, false);
    _clearPerformanceQueue();
    _outfitReactionTimer?.cancel();
    _replyGeneration += 1;
    _memoryRefreshGate.invalidate();
    _suggestionGeneration += 1;
    final replyIterator = _replyIterator;
    _replyIterator = null;
    if (replyIterator != null) unawaited(replyIterator.cancel());
    widget.controller.removeListener(_handleControllerChange);
    widget.controller.frameRate.removeListener(_handleFrameRateChange);
    widget.controller.frameRate.setActivity(
      FrameRateActivity.characterMotion,
      false,
    );
    widget.controller.frameRate.setActivity(FrameRateActivity.speech, false);
    widget.controller.frameRate.setActivity(
      FrameRateActivity.interfaceAnimation,
      false,
    );
    final cancellation = _speechCancellation;
    if (cancellation != null && !cancellation.isCompleted) {
      cancellation.complete();
    }
    for (final path in _temporarySpeechPaths.toList()) {
      unawaited(_deleteTemporarySpeech(path));
    }
    for (final segment in _lastSpeech) {
      unawaited(_deleteTemporarySpeech(segment.path));
    }
    _audioPositionSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _audioPlayer.dispose();
    _mimoTtsClient.close();
    for (final token in _imageGenerationCancellations.values) {
      token.cancel();
    }
    _imageGenerationCancellations.clear();
    _imageGenerationService.close();
    _effectPlayer.dispose();
    _idleTimer?.cancel();
    _tapReactionTimer?.cancel();
    for (final timer in _motionReleaseTimers.values) {
      timer.cancel();
    }
    _motionReleaseTimers.clear();
    _microMotionTimer?.cancel();
    _facialDetailTimer?.cancel();
    _blinkTimer?.cancel();
    _blinkRestoreTimer?.cancel();
    _suggestionQuotaTimer?.cancel();

    _inputController.dispose();
    _narrationInputController.dispose();
    _narrationBottomInputController.dispose();
    _scrollController.removeListener(_handleConversationScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _applyStartupSleepFace() {
    final controller = _spineController;
    if (!_spineReady || controller == null) return;
    _idleTimer?.cancel();
    _microMotionTimer?.cancel();
    _facialDetailTimer?.cancel();
    _blinkTimer?.cancel();
    _blinkRestoreTimer?.cancel();
    _speechBlinkClosed = false;
    _lipSyncEntry = null;
    final face = resolveStartupSleepFace(
      _appearance.baseAppearanceId ?? _appearance.id,
      (name) => controller.skeletonData.findAnimation(name) != null,
    );
    for (final (track, animation) in [
      (11, face.eye),
      (12, face.eyebrow),
      (13, face.mouth),
    ]) {
      if (animation != null) {
        // The first revealed frame must already be asleep. Waking uses the
        // normal expression mix, so its eyes still open smoothly.
        _setFacialAnimation(track, animation, mixDuration: 0);
      }
    }
    for (var track = 14; track <= 16; track++) {
      controller.animationState.setEmptyAnimation(track, .2);
    }
  }

  void _wakeCharacter({String? touchAnimation}) {
    if (!_awaitingWake || _waking) return;
    FocusScope.of(context).unfocus();
    final spine = _spineController;
    _clearPerformanceQueue();
    _resetMotionOverlays();
    _applyStartupSleepFace();
    setState(() {
      _waking = true;
      _wakeCompletionScheduled = false;
    });
    if (_appearance.animated && _spineReady && spine != null) {
      // Cross-legged hand-rest layers sit ABOVE the wake body/touch tracks.
      // Release only these arms temporarily, retaining the persistent legs.
      if (_sittingId == 'sitting_agura') {
        for (final track in [6, 7]) {
          spine.animationState.setEmptyAnimation(track, .28);
        }
      }
      _wakePerformance = CharacterWakePerformance(
        state: spine.animationState,
        data: spine.skeletonData,
        appearanceId: _appearance.wakeAppearanceId,
        pose: _currentIdleAnimation,
        sittingId: _sittingId,
        touchAnimation: touchAnimation,
        variant: _random.nextInt(3),
      )..advance(0);
      RuntimeLog.instance.info(
        'Interaction',
        '唤醒演出开始；skin=${_appearance.id}；pose=$_currentIdleAnimation；'
            'sitting=$_sittingId；touch=${_wakePerformance!.touch ?? 'unavailable'}；'
            'stretch=${_wakePerformance!.stretch ?? 'unavailable'}；输入保持锁定',
      );
    } else {
      // Static portraits or an unavailable rig must not trap the composer.
      // Keep visible click feedback, then safely unlock without inventing clips.
      _staticWakeTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted && _waking) _finishWakePerformance();
      });
    }
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: const Duration(seconds: 7),
    );
  }

  void _cancelWakePerformance({bool nativeAlive = true}) {
    _staticWakeTimer?.cancel();
    _staticWakeTimer = null;
    _wakePerformance?.clear(nativeAlive: nativeAlive);
    _wakePerformance = null;
    _wakeCompletionScheduled = false;
    _waking = false;
  }

  void _finishWakePerformance() {
    _cancelWakePerformance();
    _restoreSittingRestTracks({6, 7}, .35);
    widget.controller.wakeCharacter();
    if (mounted) setState(() {});
  }

  Future<void> _reactToTap(Offset localPosition) async {
    final reaction = _hitTestReaction(localPosition);
    final touchedPart = _touchPhysics.bodyPartHitTestReady
        ? _touchPhysics.touchedBodyPart
        : reaction?.partName;
    if (touchedPart != null) {
      final part = BodySensitivityState.partForHit(touchedPart);
      final wasUnlocked =
          part == null || widget.controller.bodySensitivity.isUnlocked(part);
      final changed = widget.controller.recordBodySensitivityTouch(
        touchedPart,
        deliberate: true,
      );
      if (changed && !wasUnlocked && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.controller.interfaceLanguage.text(
                '该部位敏感度已解锁',
                'Sensitivity unlocked for this body part',
                'この部位の敏感度を解放しました',
              ),
            ),
          ),
        );
      }
    }
    if (_awaitingWake) {
      if (reaction != null) _wakeCharacter(touchAnimation: reaction.animation);
      return;
    }
    if (reaction == null) {
      return;
    }
    _facePull.reset();
    _clearPerformanceQueue();
    widget.controller.recordCharacterTouch();
    var restoreDelay = const Duration(milliseconds: 350);
    if (_spineReady && _spineController != null) {
      if (!_tapReactionActive) {
        _tapSuspendedMotions = _captureTapMotions();
        _tapSuspendedMotionLoadGeneration = _motionLoadGeneration;
      }
      _tapReactionActive = true;
      _blinkRestoreTimer?.cancel();
      _speechBlinkClosed = false;
      _resetMotionOverlays();
      _lipSyncEntry = null;
      final state = _spineController!.animationState;
      for (var track = 11; track <= 16; track++) {
        state.clearTrack(track);
      }
      final touchAnimation = _spineController!.skeletonData.findAnimation(
        reaction.animation,
      );
      if (touchAnimation != null) {
        restoreDelay = Duration(
          milliseconds: ((touchAnimation.getDuration() + 0.36) * 1000).ceil(),
        );
        state
          ..setAnimationByName(
            1,
            reaction.animation,
            false,
          ).setMixDuration(0.34)
          ..addEmptyAnimation(1, 0.36, 0);
      } else {
        // A skin may omit an optional touch animation. Keep the tap feedback
        // and voice without calling Spine with an unknown animation name.
        _tapReactionActive = false;
        _restoreTapMotions();
      }
    }
    _tapReactionTimer?.cancel();
    _tapReactionTimer = Timer(restoreDelay, () {
      if (!mounted) return;
      _tapReactionActive = false;
      _restoreTapMotions();
      _applyExpression(_currentExpression);
      if (_isCharacterSpeaking) {
        _scheduleFacialDetailChange();
        _scheduleCharacterBlink();
      }
    });
    widget.controller.frameRate.boost(
      FrameRateActivity.characterMotion,
      duration: restoreDelay,
    );
    if (!widget.controller.voiceEnabled || _isReplying) return;
    await _audioPlayer.stop();
    await _audioPlayer.setVolume(widget.controller.voiceVolume);
    try {
      await _audioPlayer.play(
        await resourceAudioSource(
          reaction.localizedVoiceAsset(
            widget.controller.characterReplyLanguage,
            _random.nextInt(3) + 1,
            asmr: widget.controller.asmrModeEnabled,
          ),
        ),
      );
    } on Object {
      await _audioPlayer.play(
        await resourceAudioSource(
          reaction.voiceAsset(
            _random.nextInt(3) + 1,
            asmr: widget.controller.asmrModeEnabled,
          ),
        ),
      );
    }
  }

  TapReaction? _hitTestReaction(Offset localPosition) {
    final spineController = _spineController;
    if (!_spineReady || spineController == null) return null;
    final point = spineController.toSkeletonCoordinates(localPosition);
    final hits = <({TapReaction reaction, double area})>[];
    for (final slot in spineController.skeleton.getSlots()) {
      final partName = hitPartNames[slot.getData().getName()];
      if (partName == null) continue;
      final attachment = slot.getAttachment();
      if (attachment is! BoundingBoxAttachment) continue;
      late final List<double> vertices;
      try {
        vertices = attachment.computeWorldVertices(slot);
      } on Object catch (error) {
        RuntimeLog.instance.warning(
          'Interaction',
          '跳过无效点击碰撞体 slot=${slot.getData().getName()} error=$error',
        );
        continue;
      }
      if (!polygonContainsPoint(vertices, point.dx, point.dy)) continue;
      final reactions = tapReactionsByPart[partName];
      if (reactions == null || reactions.isEmpty) continue;
      hits.add((
        reaction: reactions[_random.nextInt(reactions.length)],
        area: _polygonArea(vertices),
      ));
    }
    if (hits.isEmpty) return null;
    hits.sort((a, b) => a.area.compareTo(b.area));
    return hits.first.reaction;
  }

  double _polygonArea(List<double> vertices) {
    var area = 0.0;
    var j = vertices.length - 2;
    for (var i = 0; i < vertices.length; i += 2) {
      area += vertices[j] * vertices[i + 1] - vertices[i] * vertices[j + 1];
      j = i;
    }
    return area.abs() / 2;
  }

  String? _pendingOutfitReaction;
  Timer? _outfitReactionTimer;
  void _scheduleOutfitReaction() {
    _outfitReactionTimer?.cancel();
    _outfitReactionTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || _pendingOutfitReaction == null) return;
      if (_isReplying) {
        _scheduleOutfitReaction();
        return;
      }
      final event = _pendingOutfitReaction!;
      _pendingOutfitReaction = null;
      unawaited(_sendMessage(automaticPrompt: event));
    });
  }

  Iterable<String> _recentNpcIdsFromMainDialogue() {
    final recent = widget.controller.messages
        .where(
          (message) =>
              !message.isUser &&
              !message.isFailure &&
              message.text.trim().isNotEmpty,
        )
        .toList(growable: false);
    final ids = <String>{};
    // A scene response can end in a narrator or Ryza line. Keep a small,
    // recent window so an NPC that spoke just before that tail remains the
    // target, but refuse to guess when multiple NPCs are present.
    for (final message in recent.reversed.take(3)) {
      ids.addAll(
        NpcContactRequestDetector.speakingContactIds(
          message.text,
          contacts: widget.controller.npcChatContacts,
          primaryCharacterId: widget.controller.activeCharacterId,
        ),
      );
    }
    return ids.length == 1 ? List<String>.unmodifiable(ids) : const [];
  }

  NpcContactRequest? _takeContactFollowUp() {
    final previous = _contactFollowUp;
    _contactFollowUp = null;
    if (previous == null ||
        !_conversationIsCurrent(previous.characterId, previous.revision)) {
      return null;
    }
    final last = widget.controller.messages.lastOrNull;
    if (last == null ||
        last.id != previous.replyId ||
        last.isUser ||
        last.isFailure) {
      return null;
    }
    return previous.request;
  }

  void _rememberContactFollowUp(
    NpcContactRequest request,
    String reply, {
    required int revision,
    required String characterId,
  }) {
    if (!_conversationIsCurrent(characterId, revision)) return;
    final last = widget.controller.messages.lastOrNull;
    if (last == null || last.isUser || last.isFailure || last.text != reply) {
      return;
    }
    final continued = NpcContactRequestDetector.continuableRequest(
      reply,
      request,
      primaryCharacterId: characterId,
      contacts: widget.controller.npcChatContacts,
    );
    if (continued == null) return;
    _contactFollowUp = (
      request: continued,
      replyId: last.id,
      characterId: characterId,
      revision: revision,
    );
  }

  Future<void> _sendMessage({String? automaticPrompt}) async {
    if (_awaitingWake) return;
    if (_calls.active) {
      if (automaticPrompt == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.controller.interfaceLanguage.text(
                '请先结束实时通话。',
                'End the voice call first.',
                '先に音声通話を終了してください。',
              ),
            ),
          ),
        );
      }
      return;
    }
    final rawText = _inputController.text.trim();
    final narration = _narrationInputController.text.trim();
    final narrationBottom = _narrationBottomInputController.text.trim();
    if ((rawText.isEmpty &&
            narration.isEmpty &&
            narrationBottom.isEmpty &&
            _pendingAttachments.isEmpty &&
            automaticPrompt == null) ||
        _isReplying) {
      return;
    }
    final attachments = automaticPrompt == null
        ? List<ChatAttachment>.unmodifiable(_pendingAttachments)
        : <ChatAttachment>[];
    final text =
        automaticPrompt ??
        [
          if (narration.isNotEmpty) '旁白：$narration',
          if (rawText.isNotEmpty || narrationBottom.isNotEmpty) '发言：$rawText',
          if (narrationBottom.isNotEmpty) '旁白：$narrationBottom',
          if (narration.isEmpty && rawText.isEmpty && narrationBottom.isEmpty)
            '请分析我发送的附件。',
        ].join('\n');
    final isAutomatic = automaticPrompt != null;
    final personalityPreferences = widget.controller
        .interpretPersonality(text)
        .preferences;
    final precedingContactRequest = _takeContactFollowUp();
    // Keep contact intent with this generation. Cancelled or failed replies
    // must not leave an invitation for a later reply or a different save.
    final contactRequest = isAutomatic
        ? null
        : NpcContactRequestDetector.detect(
            [narration, rawText, narrationBottom].join('\n'),
            contacts: widget.controller.npcChatContacts,
            fallbackContactIds: _recentNpcIdsFromMainDialogue(),
            precedingRequest: precedingContactRequest,
            allowUnresolvedTarget: true,
          );
    if (contactRequest != null) {
      RuntimeLog.instance.info(
        'CharacterContacts',
        '联系请求已识别：channel=${contactRequest.channel.name}，targets=${contactRequest.contactIds.join(',')}，待 NPC 本人回应',
      );
    }
    final contactRequestRevision = widget.controller.dataRevision;
    final contactRequestCharacter = widget.controller.activeCharacterId;
    final imageIntent = isAutomatic
        ? null
        : detectImageGenerationIntent(
            [narration, rawText, narrationBottom].join('\n'),
          );
    // Capture this save's scene and dialogue before the ordinary reply starts
    // streaming, or the user switches character, location or save slots.
    final imagePrompt = imageIntent == null
        ? null
        : _imagePromptForIntent(imageIntent);
    if (!isAutomatic) _recordUserActivity();
    widget.controller.removeFailedReplies();

    _cancelSpeechPlayback();
    if (!isAutomatic) _inputController.clear();
    if (!isAutomatic) _narrationInputController.clear();
    if (!isAutomatic) _narrationBottomInputController.clear();
    if (!isAutomatic) {
      final userMessageId = widget.controller.addUserMessage(
        text,
        attachments: attachments,
        imageFoodInvitation: hasCurrentImageFoodInvitation(
          text,
          hasReadableImage: attachments.any(
            (attachment) => attachment.isImage && attachment.bytes != null,
          ),
        ),
      );
      if (imagePrompt != null) {
        unawaited(
          _startImageGeneration(imagePrompt, userMessageId: userMessageId),
        );
      }
    }
    setState(() {
      if (!isAutomatic) _pendingAttachments.clear();
      _latestReplyMessageId = null;
      _isReplying = true;
      _isContinuing = isAutomatic;
      _manualPanelFraction = null;
    });
    widget.controller.frameRate.setActivity(
      FrameRateActivity.interfaceAnimation,
      true,
    );
    final generation = ++_replyGeneration;
    _scrollToBottom();

    if (!widget.controller.aiEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted || generation != _replyGeneration) return;
      final reply = widget.controller.demoReply(text);
      widget.controller.addAssistantMessage(reply);
      setState(
        () => _latestReplyMessageId = widget.controller.messages.last.id,
      );
      // Preserve the local fact ledger after a complete demo response.
      if (!isAutomatic) {
        widget.controller.recordDeterministicMemoryForLastTurn();
      }
      _showLatestAssistantFromStartIfOverflow();
      if (contactRequest != null) {
        _rememberContactFollowUp(
          contactRequest,
          reply,
          revision: contactRequestRevision,
          characterId: contactRequestCharacter,
        );
        await _offerNpcContactAddition(
          contactRequest,
          reply,
          expectedRevision: contactRequestRevision,
          primaryCharacterId: contactRequestCharacter,
        );
      }
      if (!mounted || generation != _replyGeneration) return;
      await _playTtsIfConfigured(reply);
      if (!mounted || generation != _replyGeneration) return;
      if (mounted && generation == _replyGeneration) {
        setState(() {
          _isReplying = false;
          _isContinuing = false;
        });
        widget.controller.frameRate.setActivity(
          FrameRateActivity.interfaceAnimation,
          false,
        );
      }
      return;
    }

    final requestProvider = widget.controller.llmProvider;
    final requestBaseUrl = widget.controller.activeLlmBaseUrl;
    final requestModel = widget.controller.activeLlmModel;
    final requestIndependentTranslation =
        widget.controller.independentTranslation;
    final requestReplyLanguage = widget.controller.characterReplyLanguage;
    final requestNarratorLanguage = widget.controller.narratorLanguage;
    final requestTranslationLanguage = widget.controller.translationLanguage;
    final requestCharacterId = widget.controller.activeCharacterId;
    final apiKey = await _secretStore.readLlmKey(
      requestProvider,
      openAiSlot: widget.controller.activeOpenAiSlot,
    );
    if (!mounted || generation != _replyGeneration) return;
    if (apiKey.isEmpty) {
      _stopSpeakingAnimation();
      widget.controller.addAssistantMessage(
        '请先在设置中填写 ${widget.controller.llmProvider.label} 的 API Key。',
      );
      if (mounted) {
        setState(() {
          _isReplying = false;
          _isContinuing = false;
        });
        widget.controller.frameRate.setActivity(
          FrameRateActivity.interfaceAnimation,
          false,
        );
      }
      return;
    }

    await widget.controller.prepareRagMemory(text);
    if (!mounted || generation != _replyGeneration) return;
    widget.controller.beginAssistantStream();
    setState(() => _latestReplyMessageId = widget.controller.messages.last.id);
    StreamIterator<String>? iterator;
    LlmDialogueSignalTurn? signalTurn;
    try {
      RuntimeLog.instance.info(
        'AI',
        '开始流式回复 provider=${widget.controller.llmProvider.name}, '
            'model=${widget.controller.activeLlmModel}, '
            'agent=${widget.controller.agentEnabled}, attachments=${attachments.length}',
      );
      // Count one primary dialogue (including automatic story replies), not
      // individual tool rounds, translation, planning, demo replies or TTS.
      signalTurn = widget.controller.beginLlmDialogueTurn();
      iterator = StreamIterator<String>(
        _aiClient.streamChat(
          provider: requestProvider,
          baseUrl: requestBaseUrl,
          apiKey: apiKey,
          model: requestModel,
          systemPrompt: widget.controller.buildCharacterPrompt(
            independentPerformance: true,
            currentInput: text,
            performanceContext: _buildPerformancePromptContext(),
            contactRequestIds: contactRequest?.contactIds ?? const [],
          ),
          messages: widget.controller.contextMessagesForModel(
            pending: isAutomatic ? ChatMessage(text: text, isUser: true) : null,
          ),
          // Reasoning is opt-in; output budget controls remain disabled.
          reasoningEffort: widget.controller.activeReasoningEffort,
          thinkingEnabled: widget.controller.activeThinkingEnabled,
          outputMultiplier: null,
          agentEnabled: widget.controller.agentEnabled,
          characterId: widget.controller.activeCharacterId,
        ),
      );
      _replyIterator = iterator;
      while (await iterator.moveNext()) {
        if (generation != _replyGeneration) return;
        final delta = iterator.current;
        widget.controller.receiveLlmDialogueContent(signalTurn, delta);
        if (!widget.controller.fishTtsEnabled &&
            !_isCharacterSpeaking &&
            delta.trim().isNotEmpty) {
          _startSpeakingAnimation();
        }
        widget.controller.appendAssistantDelta(delta);
        _showLatestAssistantFromStartIfOverflow();
      }
      if (generation != _replyGeneration) return;
      var reply = widget.controller.messages.last.text;
      reply = NpcContactRequestDetector.normalizeContactSpeakers(
        reply,
        widget.controller.npcChatContacts,
      );
      reply = await ensureAssistantReplyLanguages(
        source: reply,
        replyLanguage: requestReplyLanguage,
        narratorLanguage: requestNarratorLanguage,
        inlineTranslationLanguage: requestIndependentTranslation
            ? TranslationLanguage.none
            : requestTranslationLanguage,
        primaryCharacterId: requestCharacterId,
        complete: (messages) => _aiClient.complete(
          provider: requestProvider,
          baseUrl: requestBaseUrl,
          apiKey: apiKey,
          model: requestModel,
          lightweight: true,
          messages: messages,
        ),
      );
      if (!mounted || generation != _replyGeneration) return;
      if (!requestIndependentTranslation &&
          requestTranslationLanguage != TranslationLanguage.none &&
          !hasCompleteInlineTranslations(reply)) {
        reply = await DialogueTranslator().translate(
          source: reply,
          language: requestTranslationLanguage.promptLabel!,
          targetLanguage: translationLanguageToAppLanguage(
            requestTranslationLanguage,
          ),
          complete: (messages) => _aiClient.complete(
            provider: requestProvider,
            baseUrl: requestBaseUrl,
            apiKey: apiKey,
            model: requestModel,
            lightweight: true,
            messages: messages,
          ),
        );
        if (!mounted || generation != _replyGeneration) return;
      }
      widget.controller.replaceAssistantStreamText(reply);
      // Commit complete turns to Horae before translation, TTS and planning.
      widget.controller.finishAssistantStream(recordMemory: !isAutomatic);
      // Commit before any translation, performance planning or audio work.
      widget.controller.completeLlmDialogueTurn(signalTurn);
      signalTurn = null;
      // Contact consent belongs to the completed dialogue, independently of
      // translation, performance planning and optional audio availability.
      if (contactRequest != null) {
        _rememberContactFollowUp(
          contactRequest,
          reply,
          revision: contactRequestRevision,
          characterId: contactRequestCharacter,
        );
        await _offerNpcContactAddition(
          contactRequest,
          reply,
          expectedRevision: contactRequestRevision,
          primaryCharacterId: contactRequestCharacter,
        );
        if (!mounted || generation != _replyGeneration) return;
      }
      if (requestIndependentTranslation &&
          widget.controller.messages.isNotEmpty &&
          widget.controller.messages.last.text == reply &&
          reply.trim().isNotEmpty) {
        unawaited(
          _translateReply(
            widget.controller.messages.last,
            apiKey,
            provider: requestProvider,
            baseUrl: requestBaseUrl,
            model: requestModel,
            expectedLanguage: requestTranslationLanguage,
          ),
        );
      }
      _showLatestAssistantFromStartIfOverflow();
      RuntimeLog.instance.info('AI', '流式回复完成，字符数=${reply.length}');
      final pendingMemoryTurns = _unconsolidatedDialogue(
        widget.controller.messages,
      ).where((message) => message.isUser).length;
      final pendingLongTermBatch =
          widget.controller.recentMemories.length -
              widget.controller.longTermMemoryConsolidatedCount >=
          8;
      if (widget.controller.longTermMemoryEnabled &&
          !isAutomatic &&
          (pendingMemoryTurns >= 4 ||
              (pendingMemoryTurns > 0 &&
                  AppController.shouldRefreshMemoryImmediately(text)) ||
              pendingLongTermBatch)) {
        unawaited(
          _refreshLongTermMemory(
            apiKey,
            provider: requestProvider,
            baseUrl: requestBaseUrl,
            model: requestModel,
          ),
        );
      } else {
        RuntimeLog.instance.info(
          'Memory',
          '未触发整理：enabled=${widget.controller.longTermMemoryEnabled}, automatic=$isAutomatic, pendingTurns=$pendingMemoryTurns, pendingRecent=${widget.controller.recentMemories.length - widget.controller.longTermMemoryConsolidatedCount}',
        );
      }
      final capabilities = _buildPerformancePromptContext();
      final history = widget.controller.messages;
      final recentDialogue = history.take(max(0, history.length - 1)).toList();
      final characterState = widget.controller.characterState;
      final sharedContext = <String, dynamic>{
        if (personalityPreferences.isNotEmpty)
          'personality_preferences': personalityPreferences,
        'current_reply': reply,
        'user_intent_text': text,
        'previous_dialogue': recentDialogue.reversed
            .take(6)
            .toList()
            .reversed
            .map(
              (m) => {
                'speaker': m.isUser ? 'user' : 'assistant',
                'text': m.text.length > 600 ? m.text.substring(0, 600) : m.text,
              },
            )
            .toList(),
        'emotion': characterState.emotion,
        'state': characterState.values,
        'character_state': {
          'emotion': characterState.emotion,
          'reason': characterState.reason,
          'values': characterState.values,
          'bands': characterState.bands,
        },
        'character_interaction': widget.controller.interactionStateForDialogue(
          posture: _sittingId,
        ),
        'current_face': _currentExpression.name,
        'current_face_intensity': _expressionIntensity,
        'current_posture': _sittingId,
        'previous_voice_emotion': _previousSpeechEmotion,
        'recent_actions': _recentDialogueActions.reversed.toList(),
      };
      // Independent of animation planning: run concurrently, never expose
      // the voice tag catalogue to the roleplay request.
      final speechPlanning = _planSpeechForReply(
        reply,
        (messages) => _aiClient.complete(
          provider: requestProvider,
          baseUrl: requestBaseUrl,
          apiKey: apiKey,
          model: requestModel,
          lightweight: true,
          fastPlanning: true,
          messages: messages,
        ),
        sharedContext: sharedContext,
      );
      // Singing is deliberately opt-in: ordinary dialogue never pays for
      // this extra planner request and is always synthesized as speech.
      final singingPlanning = _planSingingForReply(
        text,
        reply,
        (messages) => _aiClient.complete(
          performancePlanning: true,
          provider: requestProvider,
          baseUrl: requestBaseUrl,
          apiKey: apiKey,
          model: requestModel,
          lightweight: true,
          messages: messages,
        ),
        sharedContext: sharedContext,
      );
      final stateRevision = widget.controller.dataRevision;
      final stateTurn = '${DateTime.now().microsecondsSinceEpoch}:$generation';
      final performancePlanning = () async {
        var performanceText = PerformancePlanner.withoutControls(reply);
        Map<String, dynamic>? stateProposal;
        try {
          RuntimeLog.instance.info('AI', '独立表情与动作规划已启动，不阻塞语音合成');
          final planned = await IndependentPerformanceTools().plan(
            userInput: text,
            source: reply,
            capabilities: capabilities,
            currentFace: _currentExpression.name,
            currentIntensity: _expressionIntensity,
            sharedContext: sharedContext,
            onMismatch: (reason) {
              if (!mounted || generation != _replyGeneration) return;
              RuntimeLog.instance.warning(
                'ActionPlanner',
                '旁白/动作一致性检查未通过：$reason；未播放替代动作',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    widget.controller.interfaceLanguage.text(
                      '本轮动作无法准确呈现，已跳过。详情见动作日志。',
                      'This action could not be represented accurately and was skipped. See action logs.',
                      '動作を正確に再現できないためスキップしました。詳細は動作ログをご確認ください。',
                    ),
                  ),
                ),
              );
            },
            characterState: {
              'values': widget.controller.characterState.values,
              'emotion': widget.controller.characterState.emotion,
              if (widget.controller.storyClockEnabled)
                'story_clock': widget.controller.storyClock.toJson(),
              'reason_language':
                  widget.controller.interfaceLanguage.promptLabel,
            },
            storyClockEnabled: widget.controller.storyClockEnabled,
            onStateProposal: (proposal) {
              stateProposal = proposal;
              if (!mounted || generation != _replyGeneration) return;
              final settled = widget.controller.settleCharacterState(
                stateTurn,
                proposal,
                stateRevision,
              );
              RuntimeLog.instance.info(
                'CharacterState',
                settled ? '本轮状态已更新' : '状态提议无效或存档已改变，保留原值',
              );
            },
            recentActions: _recentDialogueActions.reversed.toList(),
            complete: (messages) => _aiClient.complete(
              performancePlanning: true,
              provider: requestProvider,
              baseUrl: requestBaseUrl,
              apiKey: apiKey,
              model: requestModel,
              lightweight: true,
              messages: messages,
            ),
          );
          if (!mounted || generation != _replyGeneration) {
            return performanceText;
          }
          final current = _buildPerformancePromptContext();
          performanceText = PerformancePlanner.forCurrentCapabilities(
            planned,
            original: capabilities,
            current: current,
          );
          RuntimeLog.instance.info('AI', '独立表演规划完成：$performanceText');
        } on Object catch (error) {
          RuntimeLog.instance.warning('AI', '表演规划跳过，继续原文播放：$error');
        }
        if (mounted && generation == _replyGeneration) {
          widget.controller.settleStoryTime(
            stateTurn,
            stateProposal,
            stateRevision,
          );
        }
        return performanceText;
      }();
      var speechText = PerformancePlanner.withoutControls(reply);
      final speechPlan = await speechPlanning;
      if (!mounted || generation != _replyGeneration) return;
      if (speechPlan != null) {
        try {
          speechText = speechPlan.apply(speechText);
          _previousSpeechEmotion = speechPlan.lastEmotion;
        } on FormatException catch (error) {
          RuntimeLog.instance.warning('TTS', '语音规划与台词不匹配，回退本地规则：$error');
          _previousSpeechEmotion = fishEmotionForContinuity(
            widget.controller.characterState,
            _previousSpeechEmotion,
            widget.controller.characterMood,
          );
        }
      } else {
        _previousSpeechEmotion = fishEmotionForContinuity(
          widget.controller.characterState,
          _previousSpeechEmotion,
          widget.controller.characterMood,
        );
      }
      final singingPlan = await singingPlanning;
      if (!mounted || generation != _replyGeneration) return;
      if (singingPlan != null) {
        speechText = singingPlan.apply(speechText);
      }
      final plannedPerformance = performancePlanning.then((planned) {
        var result = planned;
        if (speechPlan != null) {
          try {
            result = speechPlan.apply(result);
          } on FormatException catch (error) {
            RuntimeLog.instance.warning('TTS', '表演文本无法复用语音规划：$error');
          }
        }
        if (singingPlan != null) result = singingPlan.apply(result);
        return result;
      });
      await _playTtsIfConfigured(
        speechText,
        displaySource: reply,
        plannedPerformance: plannedPerformance,
      );
      if (!mounted || generation != _replyGeneration) return;
    } on Object catch (error, stackTrace) {
      if (generation != _replyGeneration) return;
      _contactFollowUp = null;
      RuntimeLog.instance.error('AI', error, stackTrace);
      _stopSpeakingAnimation();
      widget.controller.failAssistantStream(error.toString());
    } finally {
      if (signalTurn != null) {
        widget.controller.cancelLlmDialogueTurn(signalTurn);
      }
      if (identical(_replyIterator, iterator)) _replyIterator = null;
      if (iterator != null) unawaited(iterator.cancel());
      if (mounted && generation == _replyGeneration) {
        setState(() {
          _isReplying = false;
          _isContinuing = false;
        });
        widget.controller.frameRate.setActivity(
          FrameRateActivity.interfaceAnimation,
          false,
        );
      }
    }
  }

  Future<void> _offerNpcContactAddition(
    NpcContactRequest request,
    String reply, {
    required int expectedRevision,
    required String primaryCharacterId,
  }) async {
    if (!_conversationIsCurrent(primaryCharacterId, expectedRevision)) {
      return;
    }
    final acceptedIds = NpcContactRequestDetector.acceptedContactIds(
      reply,
      request,
      primaryCharacterId: primaryCharacterId,
      contacts: widget.controller.npcChatContacts,
    );
    RuntimeLog.instance.info(
      'CharacterContacts',
      '联系请求回复判定：requested=${request.contactIds.join(',')}，speakers=${NpcContactRequestDetector.speakingContactIds(reply, contacts: widget.controller.npcChatContacts, primaryCharacterId: primaryCharacterId).join(',')}，accepted=${acceptedIds.join(',')}',
    );
    final contacts = acceptedIds
        .map(
          (id) => widget.controller.npcChatContacts
              .where((contact) => contact.id == id)
              .firstOrNull,
        )
        .whereType<NpcChatContact>()
        .where((contact) => !widget.controller.isNpcContactAdded(contact.id))
        .toList();
    if (contacts.isEmpty) return;
    // An explicit confirmation (including dismissal) consumes this invitation.
    // A declined dialog must not reopen just because a channel is mentioned.
    _contactFollowUp = null;
    final language = widget.controller.interfaceLanguage;
    final channel = request.channel.label;
    String? selectedId;
    if (contacts.length == 1) {
      final contact = contacts.single;
      final add = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(language.text('添加联系人', 'Add contact', '連絡先を追加')),
          scrollable: true,
          content: Text(
            language.text(
              '${contact.names.chinese}同意通过$channel联系。要将其加入虚拟手机的信息联系人吗？',
              '${contact.names.english} agreed to exchange contacts through $channel. Add this NPC to the virtual phone messages?',
              '${contact.names.japanese}が$channelでの連絡に同意しました。仮想スマホの連絡先に追加しますか？',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(language.text('暂不添加', 'Not now', '今は追加しない')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(language.text('加入信息', 'Add to messages', 'メッセージに追加')),
            ),
          ],
        ),
      );
      if (add == true) selectedId = contact.id;
    } else {
      selectedId = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(
            language.text('选择要添加的联系人', 'Choose a contact', '追加する連絡先を選択'),
          ),
          children: [
            for (final contact in contacts)
              SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(contact.id),
                child: Text(contact.names.forLanguage(language)),
              ),
          ],
        ),
      );
    }
    if (!mounted ||
        selectedId == null ||
        !_conversationIsCurrent(primaryCharacterId, expectedRevision)) {
      return;
    }
    if (widget.controller.addNpcContact(selectedId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.text('已加入信息联系人', 'Added to messages', 'メッセージの連絡先に追加しました'),
          ),
        ),
      );
    }
  }

  Future<void> _suggestUserReply() async {
    if (_awaitingWake ||
        _calls.active ||
        _isReplying ||
        _isSuggestingReply ||
        widget.controller.messages.isEmpty) {
      return;
    }
    final generation = ++_suggestionGeneration;
    if (widget.controller.suggestionUsesRemaining() <= 0) {
      final remaining = widget.controller.suggestionTimeUntilNextRefresh();
      final minutes = remaining.inMinutes;
      final seconds = remaining.inSeconds.remainder(60);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '建议回复次数已用完，$minutes分${seconds.toString().padLeft(2, '0')}秒后恢复 1 次',
          ),
        ),
      );
      return;
    }
    if (!widget.controller.aiEnabled) {
      if (!widget.controller.consumeSuggestionUse()) return;
      final suggestion = widget.controller.interfaceLanguage.text(
        '我还不太明白，可以换一种更简单的方式说明吗？',
        'I am not quite sure how to answer that. Could you explain it more simply?',
        'まだうまく答えられないから、もう少し分かりやすく説明してくれる？',
      );
      _replaceComposerText(suggestion);
      return;
    }
    final requestProvider = widget.controller.llmProvider;
    final requestBaseUrl = widget.controller.activeLlmBaseUrl;
    final requestModel = widget.controller.activeLlmModel;
    final apiKey = await _secretStore.readLlmKey(
      requestProvider,
      openAiSlot: widget.controller.activeOpenAiSlot,
    );
    if (!mounted || generation != _suggestionGeneration) return;
    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '请先在设置中填写 ${widget.controller.llmProvider.label} 的 API Key。',
          ),
        ),
      );
      return;
    }
    if (!widget.controller.consumeSuggestionUse()) return;
    setState(() => _isSuggestingReply = true);
    widget.controller.frameRate.setActivity(
      FrameRateActivity.interfaceAnimation,
      true,
    );
    final buffer = StringBuffer();
    try {
      await for (final delta in _aiClient.streamChat(
        provider: requestProvider,
        baseUrl: requestBaseUrl,
        apiKey: apiKey,
        model: requestModel,
        systemPrompt: widget.controller.buildUserReplySuggestionPrompt(),
        messages: widget.controller.recentMessages(limit: 12),
        reasoningEffort: widget.controller.activeReasoningEffort,
        thinkingEnabled: widget.controller.activeThinkingEnabled,
        outputMultiplier: null,
        agentEnabled: false,
      )) {
        if (generation != _suggestionGeneration) return;
        buffer.write(delta);
      }
      if (!mounted || generation != _suggestionGeneration) return;
      final suggestion = _cleanSuggestedReply(buffer.toString());
      if (suggestion.isNotEmpty) _replaceComposerText(suggestion);
    } on Object catch (error, stackTrace) {
      if (generation != _suggestionGeneration) return;
      RuntimeLog.instance.error('AI suggestion', error, stackTrace);
      if (mounted && generation == _suggestionGeneration) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('建议回复生成失败，请稍后重试')));
      }
    } finally {
      if (mounted && generation == _suggestionGeneration) {
        setState(() => _isSuggestingReply = false);
        widget.controller.frameRate.setActivity(
          FrameRateActivity.interfaceAnimation,
          false,
        );
      }
    }
  }

  String _cleanSuggestedReply(String value) {
    var result = value
        .replaceAll('```', '')
        .replaceFirst(RegExp(r'^\s*(?:用户|你|User)\s*[：:]\s*'), '')
        .trim();
    if (result.length >= 2 &&
        ((result.startsWith('“') && result.endsWith('”')) ||
            (result.startsWith('"') && result.endsWith('"')))) {
      result = result.substring(1, result.length - 1).trim();
    }
    return result;
  }

  void _replaceComposerText(String value) {
    _inputController
      ..text = value
      ..selection = TextSelection.collapsed(offset: value.length);
    setState(() => _manualPanelFraction = null);
  }

  DateTime _lastUserActivity = DateTime.now();
  bool _idleAsked = false;
  void _recordUserActivity() {
    _lastUserActivity = DateTime.now();
    _idleAsked = false;
  }

  void _checkIdleUser() {
    if (_awaitingWake || _calls.active) return;
    if (!mounted ||
        !widget.pageActive ||
        widget.controller.continuousAsmr ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent != true ||
        !widget.controller.aiEnabled) {
      _lastUserActivity = DateTime.now();
      return;
    }
    if (widget.controller.lastUiInteraction.isAfter(_lastUserActivity)) {
      _lastUserActivity = widget.controller.lastUiInteraction;
      _idleAsked = false;
    }
    if (_isReplying || _isCharacterSpeaking) {
      _lastUserActivity = DateTime.now();
      return;
    }
    if (_idleAsked ||
        _isReplying ||
        _inputController.text.trim().isNotEmpty ||
        _narrationInputController.text.trim().isNotEmpty ||
        _narrationBottomInputController.text.trim().isNotEmpty ||
        DateTime.now().difference(_lastUserActivity) <
            const Duration(minutes: 5)) {
      return;
    }
    _idleAsked = true;
    unawaited(
      _sendMessage(
        automaticPrompt:
            '应用事件：用户约五分钟没有回应。用一句自然、不催促的话关心用户在做什么；不要假装能看到用户，不责怪，不重复上一句。',
      ),
    );
  }

  Future<void> _openContinuousAsmr() async {
    if (_calls.active) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.interfaceLanguage.text(
              '请先结束实时通话。',
              'End the voice call first.',
              '先に音声通話を終了してください。',
            ),
          ),
        ),
      );
      return;
    }
    if (_isReplying) _cancelReply();
    _cancelSpeechPlayback();
    _stopSpeakingAnimation();
    final previous = widget.controller.ttsVoiceMode;
    if (!widget.controller.setTtsVoiceMode(TtsVoiceMode.asmr)) {
      _selectTtsVoiceMode(TtsVoiceMode.asmr);
      return;
    }
    widget.controller.setContinuousAsmr(true);
    _idleTimer?.cancel();
    _tapReactionTimer?.cancel();
    _outfitReactionTimer?.cancel();
    _microMotionTimer?.cancel();
    _facialDetailTimer?.cancel();
    _blinkTimer?.cancel();
    _blinkRestoreTimer?.cancel();
    await _audioPlayer.stop();
    await _effectPlayer.stop();
    if (!mounted) {
      widget.controller.setContinuousAsmr(false);
      return;
    }
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => ContinuousAsmrPage(controller: widget.controller),
        ),
      );
    } finally {
      widget.controller.setContinuousAsmr(false);
      widget.controller.setTtsVoiceMode(previous);
      _recordUserActivity();
      if (mounted) {
        _scheduleIdleChange();
        _scheduleMicroMotion();
        _scheduleCharacterBlink();
        _scheduleFacialDetailChange();
      }
    }
  }

  void _continueConversation() {
    _sendMessage(
      automaticPrompt:
          '请基于当前对话自然地继续说下去。不要解释这是自动继续，也不要重复上一条内容；用${_activeCharacterProfile.names.chinese}的口吻补充一个有意义的回应或问题。',
    );
  }

  void _cancelReply() {
    if (!_isReplying) return;
    _contactFollowUp = null;
    _replyGeneration += 1;
    final iterator = _replyIterator;
    _replyIterator = null;
    if (iterator != null) unawaited(iterator.cancel());
    _cancelSpeechPlayback();
    _stopSpeakingAnimation();
    widget.controller.finishAssistantStream();
    setState(() {
      _isReplying = false;
      _isContinuing = false;
    });
    widget.controller.frameRate.setActivity(
      FrameRateActivity.interfaceAnimation,
      false,
    );
    _scrollToBottom();
  }

  void _undoLastMessage() {
    _contactFollowUp = null;
    if (_isReplying) _cancelReply();
    _cancelSpeechPlayback();
    widget.controller.removeFailedReplies();
    final withdrawn = widget.controller.undoLastUserTurn();
    if (withdrawn == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('没有可以撤回的用户消息')));
      return;
    }
    unawaited(_clearLastSpeech());
    final restoredText = withdrawn.text == '请分析我发送的附件。' ? '' : withdrawn.text;
    final restored = parseUserComposerParts(restoredText);
    _inputController
      ..text = restored.speech
      ..selection = TextSelection.collapsed(offset: restored.speech.length);
    _narrationInputController
      ..text = restored.narration
      ..selection = TextSelection.collapsed(offset: restored.narration.length);
    _narrationBottomInputController
      ..text = restored.bottomNarration
      ..selection = TextSelection.collapsed(
        offset: restored.bottomNarration.length,
      );
    if (restored.narration.isNotEmpty || restored.bottomNarration.isNotEmpty) {
      widget.controller.setSplitNarrationComposer(true);
    }
    setState(() {
      _pendingAttachments
        ..clear()
        ..addAll(
          withdrawn.attachments.where((attachment) => attachment.bytes != null),
        );
      _manualPanelFraction = null;
    });
    if (withdrawn.turnSnapshot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.interfaceLanguage.text(
              '已回退对话；旧记录没有状态与时间快照，已保留当前数值和时间。',
              'Conversation undone. This older turn has no checkpoint; stats and time were kept.',
              '会話を取り消しました。旧履歴に記録がないため、状態と時刻は維持されます。',
            ),
          ),
        ),
      );
    } else if (!withdrawn.turnSnapshot!.canRestoreCharacterState) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.interfaceLanguage.text(
              '已回退对话与时间；期间发生过道具状态变更，当前人物数值已保留。',
              'Conversation and time undone. Stats were kept because an item changed them.',
              '会話と時刻を戻しました。アイテムによる変化があったため、現在の状態は維持されます。',
            ),
          ),
        ),
      );
    }
    _scrollToBottom();
  }

  Future<SpeechPlan?> _planSpeechForReply(
    String reply,
    AuxiliaryCompletion complete, {
    Map<String, dynamic> sharedContext = const {},
  }) async {
    if (!widget.controller.fishTtsEnabled ||
        !widget.controller.independentSpeechPerformance ||
        widget.controller.ttsProvider == TtsProvider.local) {
      return null;
    }
    final intensity = widget.controller.ttsEmotionIntensity;
    final density = widget.controller.ttsCueDensity;
    final asmr = widget.controller.asmrModeEnabled;
    final previousEmotion = _previousSpeechEmotion;
    try {
      if (widget.controller.ttsProvider.requiresApiKey &&
          (await _secretStore.readTtsKey(widget.controller.ttsProvider))
              .isEmpty) {
        return null;
      }
      RuntimeLog.instance.info('SpeechPlanner', '独立语音演出规划开始');
      final plan = await SpeechPlanner()
          .plan(
            source: reply,
            sharedContext: sharedContext,
            previousEmotion: previousEmotion,
            intensity: intensity,
            density: density,
            asmr: asmr,
            drama3: widget.controller.fishMcpUsesDrama3,
            complete: complete,
          )
          .timeout(const Duration(seconds: 8));
      RuntimeLog.instance.info('SpeechPlanner', '独立语音演出规划完成：${plan.lines}');
      return plan;
    } on Object catch (error) {
      RuntimeLog.instance.warning('SpeechPlanner', '语音演出规划失败，回退本地规则：$error');
      return null;
    }
  }

  bool _isStrongSingingRequest(String input) {
    if (widget.controller.ttsProvider != TtsProvider.fishAudio ||
        !widget.controller.fishTtsEnabled) {
      return false;
    }
    return isExplicitSingingRequest(input);
  }

  Future<SingingPlan?> _planSingingForReply(
    String userInput,
    String reply,
    AuxiliaryCompletion complete, {
    Map<String, dynamic> sharedContext = const {},
  }) async {
    if (!_isStrongSingingRequest(userInput)) return null;
    try {
      if (widget.controller.ttsProvider.requiresApiKey &&
          (await _secretStore.readTtsKey(widget.controller.ttsProvider))
              .isEmpty) {
        return null;
      }
      RuntimeLog.instance.info('SingingPlanner', '明确歌唱请求，独立歌唱标签规划开始');
      final plan = await SingingPlannerTool()
          .plan(
            userInput: userInput,
            source: reply,
            sharedContext: sharedContext,
            complete: complete,
          )
          .timeout(const Duration(seconds: 15));
      RuntimeLog.instance.info(
        'SingingPlanner',
        '歌唱标签规划完成：${plan.tagsBySegment}',
      );
      return plan;
    } on Object catch (error) {
      RuntimeLog.instance.warning('SingingPlanner', '歌唱标签规划失败，回退基础歌唱标签：$error');
      return SingingPlan.forAllLines(
        reply,
        humming: RegExp(r'哼|hum', caseSensitive: false).hasMatch(userInput),
      );
    }
  }

  Future<void> _playTtsIfConfigured(
    String text, {
    String? displaySource,
    Future<String>? plannedPerformance,
    ChatMessage? collectionTarget,
    bool highlightLatest = true,
  }) async {
    final replyGeneration = _replyGeneration;
    final initialSpeechGeneration = _speechPlaybackGeneration;
    final characterId = widget.controller.activeCharacterId;
    final dataRevision = widget.controller.dataRevision;
    bool targetIsCurrent() =>
        collectionTarget == null ||
        widget.controller.messages.any(
          (message) =>
              !message.isUser &&
              !message.isFailure &&
              message.collectionKey == collectionTarget.collectionKey &&
              message.text == collectionTarget.text,
        );
    bool performanceIsCurrent() =>
        mounted &&
        replyGeneration == _replyGeneration &&
        _conversationIsCurrent(characterId, dataRevision) &&
        targetIsCurrent() &&
        _mayPlayVoice;
    if (!targetIsCurrent()) return;
    _cancelDialoguePerformance();
    late final SpeechPerformancePlayback playback;
    playback = SpeechPerformancePlayback(
      present: _applySpeechSegmentPerformance,
      holdFor: _readingDurationFor,
      isCurrent: () =>
          performanceIsCurrent() &&
          identical(_dialoguePerformancePlayback, playback) &&
          _usesProtectedSpine &&
          widget.pageActive &&
          !widget.pauseCharacterAnimation &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
    _dialoguePerformancePlayback = playback;

    Future<String> fallbackPerformance() async {
      if (plannedPerformance == null) return text;
      try {
        return await plannedPerformance;
      } on Object catch (error) {
        RuntimeLog.instance.warning('ActionPlanner', '表演回退失败：$error');
        return text;
      }
    }

    Future<void> applyWithoutSpeech() async {
      final fallback = await fallbackPerformance();
      if (!performanceIsCurrent() ||
          initialSpeechGeneration != _speechPlaybackGeneration) {
        return;
      }
      final cues = performanceSegmentsMatchingSpeech(
        text,
        fallback,
        fallbackMood: widget.controller.characterMood,
      );
      _stopSpeakingAnimation();
      if (cues == null) {
        RuntimeLog.instance.warning('ActionPlanner', '无语音演出正文不匹配，跳过动作');
        return;
      }
      playback.playSilently([
        for (final (ordinal, performance) in cues.indexed)
          (ordinal: ordinal, performance: performance),
      ]);
    }

    // Historical replies can have identical text. A deliberate regeneration
    // belongs to its selected message, rather than the latest text match.
    final collectionMessage = collectionTarget != null
        ? widget.controller.messages
              .where(
                (message) =>
                    !message.isUser &&
                    message.collectionKey == collectionTarget.collectionKey &&
                    message.text == collectionTarget.text,
              )
              .firstOrNull
        : widget.controller.messages
              .where((m) => !m.isUser && m.text == (displaySource ?? text))
              .lastOrNull;
    if (!_mayPlayVoice) {
      RuntimeLog.instance.warning(
        'ActionPlanner',
        '演出入口跳过：当前页面/前后台状态不允许语音播放，动作也未执行',
      );
      return;
    }
    if (text.trim().isEmpty) {
      _stopSpeakingAnimation();
      return;
    }
    if (!widget.controller.fishTtsEnabled) {
      await applyWithoutSpeech();
      return;
    }
    final fallbackEmotion = fishEmotionForContinuity(
      widget.controller.characterState,
      _previousSpeechEmotion,
      widget.controller.characterMood,
    );
    final candidateSegments = assistantSpeechSegmentsForResponse(
      text,
      fallbackMood: widget.controller.characterMood,
      fallbackEmotion: fallbackEmotion,
      activeCharacterId: characterId,
    );
    if (candidateSegments.any(
      (segment) =>
          assessDialogueLanguage(
            segment.speechText,
            widget.controller.characterReplyLanguage,
          ) ==
          DialogueLanguageVerdict.mismatch,
    )) {
      RuntimeLog.instance.warning('TTS', '台词与所选回复语言不符，跳过合成');
      await applyWithoutSpeech();
      return;
    }
    if (candidateSegments.isEmpty) {
      await applyWithoutSpeech();
      return;
    }
    final hasPrimary = candidateSegments.any((segment) => segment.isPrimary);
    final hasKlaudia = candidateSegments.any((segment) => !segment.isPrimary);
    final apiKey = hasPrimary && widget.controller.ttsProvider.requiresApiKey
        ? await _secretStore.readTtsKey(widget.controller.ttsProvider)
        : '';
    final fishApiKey =
        hasKlaudia && widget.controller.ttsProvider != TtsProvider.fishAudioMcp
        ? widget.controller.ttsProvider == TtsProvider.fishAudio && hasPrimary
              ? apiKey
              : await _secretStore.readTtsKey(TtsProvider.fishAudio)
        : '';
    if (widget.controller.ttsProvider == TtsProvider.fishAudioMcp &&
        !_fishMcpService.isReady) {
      await _fishMcpService.restoreConnection();
      if (!performanceIsCurrent() ||
          initialSpeechGeneration != _speechPlaybackGeneration) {
        return;
      }
    }
    final missingProviderSettings = switch (widget.controller.ttsProvider) {
      TtsProvider.fishAudio =>
        widget.controller.activeFishAudioReferenceId.isEmpty,
      TtsProvider.fishAudioMcp => !_fishMcpService.isReady,
      TtsProvider.dashScope =>
        widget.controller.dashScopeTtsBaseUrl.isEmpty ||
            widget.controller.activeDashScopeTtsVoice.isEmpty,
      TtsProvider.generic =>
        widget.controller.genericTtsBaseUrl.isEmpty ||
            widget.controller.activeGenericTtsVoice.isEmpty,
      TtsProvider.mimo => widget.controller.mimoTts.validationError != null,
      TtsProvider.local => false,
    };
    final primaryReady = !hasPrimary
        ? false
        : widget.controller.ttsProvider == TtsProvider.local
        ? await LocalTtsModelStore.instance.isReadyFor(
            candidateSegments
                .firstWhere((segment) => segment.isPrimary)
                .speechText,
            widget.controller.characterReplyLanguage,
          )
        : (widget.controller.ttsProvider == TtsProvider.fishAudioMcp
              ? !missingProviderSettings
              : apiKey.isNotEmpty && !missingProviderSettings);
    final klaudiaReady =
        widget.controller.ttsProvider == TtsProvider.fishAudioMcp
        ? _fishMcpService.isReady
        : fishApiKey.isNotEmpty &&
              widget.controller.fishAudioBaseUrl.trim().isNotEmpty &&
              widget.controller.fishAudioModel.trim().isNotEmpty;
    final segments = candidateSegments
        .where((segment) => segment.isPrimary ? primaryReady : klaudiaReady)
        .toList(growable: false);
    if (segments.isEmpty) {
      RuntimeLog.instance.warning(
        'TTS',
        '跳过合成：主角语音模型或服务配置、科洛蒂娅 Fish Audio 配置未就绪',
      );
      await applyWithoutSpeech();
      return;
    }
    if (!performanceIsCurrent() ||
        initialSpeechGeneration != _speechPlaybackGeneration) {
      return;
    }
    final generation = ++_speechPlaybackGeneration;
    // One voice position for the whole reply, including prefetched sentences.
    // Changing settings during playback affects the next reply only.
    final asmr = widget.controller.asmrModeEnabled;
    final stereoEnabled = widget.controller.ttsStereoEnabled;
    final stereoPosition = widget.controller.ttsStereoPosition;
    final previousCancellation = _speechCancellation;
    if (previousCancellation != null && !previousCancellation.isCompleted) {
      previousCancellation.complete();
    }
    final cancellation = Completer<void>();
    _speechCancellation = cancellation;
    final completedSegments = <_CachedSpeechSegment>[];
    final primaryOrdinals = <AssistantSpeechSegment, int>{};
    var primaryCount = 0;
    for (final segment in candidateSegments) {
      if (segment.isPrimary) primaryOrdinals[segment] = primaryCount++;
    }
    final dispatch = SpeechPerformanceDispatch(primaryCount);
    List<RyzaPerformanceSegment>? plannedSegments = plannedPerformance == null
        ? performanceSegmentsForAssistantResponse(
            text,
            fallbackMood: widget.controller.characterMood,
            fallbackEmotion: fallbackEmotion,
          )
        : null;
    String? plannedText;
    var playbackFinished = false;
    int? speakingOrdinal;
    OrderedSpeechPreparation<_PreparedSpeech?>? preparations;
    int primaryOrdinalAt(int index) => primaryOrdinals[segments[index]] ?? -1;
    void applyDispatched(List<SpeechPerformanceDispatchCue> cues) {
      if (!performanceIsCurrent() || generation != _speechPlaybackGeneration) {
        return;
      }
      for (final cue in cues) {
        RuntimeLog.instance.infoRateLimited(
          'ActionPlanner',
          'performance-dispatch',
          '台词演出分发：主角段落${cue.ordinal}；动作=${cue.performance.motionGroupIds.join(',')}；语音已结束=$playbackFinished',
        );
      }
      if (playbackFinished) {
        playback.playSilently(cues);
      } else {
        playback.followSpeech(cues, speakingOrdinal);
      }
    }

    if (plannedSegments != null) dispatch.setPlan(plannedSegments);
    Future<void> performanceReady = Future<void>.value();

    if (plannedPerformance != null) {
      performanceReady = plannedPerformance.then<void>(
        (planned) {
          if (!performanceIsCurrent() ||
              generation != _speechPlaybackGeneration) {
            return;
          }
          final aligned = performanceSegmentsMatchingSpeech(
            text,
            planned,
            fallbackMood: widget.controller.characterMood,
            fallbackEmotion: fallbackEmotion,
          );
          if (aligned == null) {
            RuntimeLog.instance.warning(
              'ActionPlanner',
              '表演规划段落与语音正文不一致，跳过晚到动作',
            );
            return;
          }
          plannedText = planned;
          plannedSegments = aligned;
          for (var i = 0; i < completedSegments.length; i++) {
            if (completedSegments[i].speaker == ChatSpeaker.ryza) {
              completedSegments[i] = completedSegments[i].withPerformance(
                aligned[completedSegments[i].speakerOrdinal ?? 0],
              );
            }
          }
          applyDispatched(dispatch.setPlan(aligned));
        },
        onError: (Object error, StackTrace stackTrace) {
          RuntimeLog.instance.warning('ActionPlanner', '晚到表演规划失败：$error');
        },
      );
    }
    try {
      final model = switch (widget.controller.ttsProvider) {
        TtsProvider.fishAudio => widget.controller.fishAudioModel,
        TtsProvider.fishAudioMcp =>
          widget.controller.fishMcpModel.isEmpty
              ? 'MCP tools/list tool'
              : widget.controller.fishMcpModel,
        TtsProvider.dashScope => widget.controller.dashScopeTtsModel,
        TtsProvider.generic => widget.controller.genericTtsModel,
        TtsProvider.mimo => widget.controller.mimoTts.model,
        TtsProvider.local => 'CosyVoice 3 (MNN)',
      };
      RuntimeLog.instance.info(
        'TTS',
        '开始合成 provider=${widget.controller.ttsProvider.label}, model=$model, '
            'segments=${segments.length}, voiceMode=${widget.controller.ttsVoiceMode.name}, '
            'emotion=${widget.controller.ttsEmotionIntensity.name}, '
            'cueDensity=${widget.controller.ttsCueDensity.name}, '
            'fishTemperature=${widget.controller.ttsEmotionIntensity.fishTemperature.toStringAsFixed(2)}',
      );
      Future<_PreparedSpeech?> prepareSegmentAt(int index) async {
        final segment = segments[index];
        return await _prepareSpeech(
          segment,
          segment.isPrimary ? apiKey : fishApiKey,
          generation,
          asmr: asmr,
          stereoEnabled: stereoEnabled,
          stereoPosition: stereoPosition,
        );
      }

      final providerKey = widget.controller.ttsProvider.name;
      final queue = preparations = OrderedSpeechPreparation<_PreparedSpeech?>(
        length: segments.length,
        concurrency: SpeechConcurrencyPolicy.limit(providerKey),
        prepare: prepareSegmentAt,
        dispose: (prepared) async {
          if (prepared != null) await _deleteTemporarySpeech(prepared.path);
        },
        isCurrent: () =>
            performanceIsCurrent() && generation == _speechPlaybackGeneration,
        onError: (error) => SpeechConcurrencyPolicy.observe(providerKey, error),
      );
      queue.prefetch();
      final rejections = SpeechRejectionBudget();
      Object? lastRejected;
      var previousUsedFishMcp = false;
      var previousMcpSentencePauseMs = 0;
      Stopwatch? previousClipFinished;
      for (var index = 0; index < segments.length; index++) {
        final result = await queue.take(index);
        if (!performanceIsCurrent() ||
            generation != _speechPlaybackGeneration) {
          await result.discard((prepared) async {
            if (prepared != null) await _deleteTemporarySpeech(prepared.path);
          });
          return;
        }
        _PreparedSpeech? prepared;
        if (result.error case final Object error
            when isRejectedSpeechAudio(error)) {
          lastRejected = error;
          final continuePlayback = rejections.shouldSkip(error);
          RuntimeLog.instance.warning(
            'TTS',
            '跳过无效语音片段 ${index + 1}/${segments.length}，保留文本。',
          );
          // Do not spend the rest of a long reply on consistently bad output.
          if (!continuePlayback) break;
        } else {
          prepared = result.unwrap();
          rejections.accepted();
        }
        if (prepared == null) {
          queue.prefetch();
          continue;
        }
        if (previousUsedFishMcp && prepared.usedFishMcp) {
          await _pauseBetweenMcpClips(
            cancellation.future,
            Duration(milliseconds: previousMcpSentencePauseMs) -
                previousClipFinished!.elapsed,
          );
        }
        if (!performanceIsCurrent() ||
            generation != _speechPlaybackGeneration) {
          unawaited(_deleteTemporarySpeech(prepared.path));
          return;
        }
        queue.prefetch();
        final hasNext = index + 1 < segments.length;
        final segment = segments[index];
        final displayIndex = _displayIndexForSpeechSegment(
          displaySource ?? text,
          segment.speaker,
          segments
              .take(index)
              .where((s) => s.speaker == segment.speaker)
              .length,
        );
        if (highlightLatest) {
          _showAssistantSegment(
            displayIndex,
            _readingDurationFor(segment.speechText),
          );
        }
        speakingOrdinal = primaryOrdinals[segment];
        if (speakingOrdinal != null) {
          applyDispatched(dispatch.startPrimary(speakingOrdinal));
        }
        await _audioPlayer.stop();
        await _audioPlayer.setVolume(widget.controller.voiceVolume);
        if (!performanceIsCurrent() ||
            generation != _speechPlaybackGeneration) {
          await _deleteTemporarySpeech(prepared.path);
          return;
        }
        if (segment.isPrimary) {
          _startSpeakingAnimation(
            envelope: prepared.envelope,
            awaitingAudio: true,
          );
        } else {
          _stopSpeakingAnimation();
        }
        await _playSpeechClip(
          prepared.path,
          generation,
          cancellation.future,
          isCurrent: performanceIsCurrent,
        );
        speakingOrdinal = null;
        if (!performanceIsCurrent() ||
            generation != _speechPlaybackGeneration) {
          await _deleteSpeechSegments(completedSegments);
          await _deleteTemporarySpeech(prepared.path);
          return;
        }
        previousClipFinished = Stopwatch()..start();
        final performance = segment.isPrimary
            ? plannedSegments?.elementAtOrNull(primaryOrdinalAt(index)) ??
                  segment.primaryPerformance
            : null;
        completedSegments.add(
          _CachedSpeechSegment(
            text: displayTextForAssistantSegment(
              ChatSegment(speaker: segment.speaker, text: segment.speechText),
            ),
            speaker: segment.speaker,
            speakerOrdinal: segment.isPrimary
                ? primaryOrdinalAt(index)
                : segments
                      .take(index)
                      .where((s) => s.speaker == segment.speaker)
                      .length,
            path: prepared.path,
            envelope: prepared.envelope,
            usedFishMcp: prepared.usedFishMcp,
            mcpSentencePauseMs: prepared.mcpSentencePauseMs,
            expression: performance?.expression,
            expressionIntensity: performance?.expressionIntensity ?? 'normal',
            action: performance?.action,
            posture: performance?.posture,
            motionGroupIds: performance?.motionGroupIds ?? const [],
          ),
        );
        previousUsedFishMcp = prepared.usedFishMcp;
        previousMcpSentencePauseMs = prepared.mcpSentencePauseMs;
        if (hasNext) {
          if (segment.isPrimary && segments[index + 1].isPrimary) {
            _pauseSpeakingBetweenSegments();
          } else {
            _stopSpeakingAnimation();
          }
        } else {
          _stopSpeakingAnimation();
        }
      }
      if (completedSegments.isEmpty) {
        if (lastRejected != null) throw lastRejected;
        throw const AiServiceException('没有语音片段生成成功');
      }
      // Audio readiness must not determine whether a character intention is
      // delivered. Finish the turn after pending performance is dispatched,
      // while cancellation still prevents obsolete turns from executing.
      playbackFinished = true;
      applyDispatched(dispatch.finishPlayback());
      await Future.any([performanceReady, cancellation.future]);
      if (!performanceIsCurrent() || generation != _speechPlaybackGeneration) {
        await _deleteSpeechSegments(completedSegments);
        return;
      }
      if (collectionMessage != null &&
          generation == _speechPlaybackGeneration) {
        try {
          final store = await ConversationCollectionStore.open(
            characterId: characterId,
          );
          if (performanceIsCurrent() &&
              generation == _speechPlaybackGeneration) {
            await store.cacheVoice(
              collectionMessage.collectionKey,
              completedSegments.map((s) => s.path).toList(),
              texts: completedSegments.map((s) => s.text).toList(),
              speakers: completedSegments.map((s) => s.speaker).toList(),
            );
          }
        } catch (error) {
          RuntimeLog.instance.warning('TTS', '语音缓存保存失败：$error');
        }
      }
      if (!performanceIsCurrent() || generation != _speechPlaybackGeneration) {
        await _deleteSpeechSegments(completedSegments);
        return;
      }
      if (highlightLatest) {
        _lastSpeechSource = displaySource ?? text;
        _lastSpeechPerformance = plannedText ?? text;
        await _replaceLastSpeech(completedSegments);
      } else {
        // cacheVoice owns copies now; retain the actual latest reply's replay
        // buffer and release this historical generation's temporary files.
        await _deleteSpeechSegments(completedSegments);
      }
      if (!performanceIsCurrent() || generation != _speechPlaybackGeneration) {
        return;
      }
      playbackFinished = true;
      RuntimeLog.instance.info(
        'TTS',
        '合成与播放完成，分段数=${completedSegments.length}',
      );
      if (rejections.total > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '已播放可用语音，跳过 ${rejections.total} 段异常音频；文字保留。${rejections.consecutive >= 2 ? '连续异常，已停止后续合成。' : ''}',
            ),
          ),
        );
      }
      _stopSpeakingAnimation();
      if (highlightLatest) _showAssistantSegment(null, Duration.zero);
      if (identical(_speechCancellation, cancellation)) {
        _speechCancellation = null;
      }
    } on Object catch (error, stackTrace) {
      RuntimeLog.instance.error('TTS', error, stackTrace);
      if (!performanceIsCurrent() || generation != _speechPlaybackGeneration) {
        return;
      }
      _stopSpeakingAnimation();
      final recoveryGeneration = ++_speechPlaybackGeneration;
      if (!cancellation.isCompleted) cancellation.complete();
      if (identical(_speechCancellation, cancellation)) {
        _speechCancellation = null;
      }
      try {
        await _audioPlayer.stop();
      } on Object {
        // Keep the synthesis/decode error as the reported failure.
      }
      if (!performanceIsCurrent() ||
          recoveryGeneration != _speechPlaybackGeneration) {
        return;
      }
      for (final path in _temporarySpeechPaths.toList()) {
        unawaited(_deleteTemporarySpeech(path));
      }
      final fallback = await fallbackPerformance();
      if (!performanceIsCurrent() ||
          recoveryGeneration != _speechPlaybackGeneration) {
        return;
      }
      final aligned = performanceSegmentsMatchingSpeech(
        text,
        fallback,
        fallbackMood: widget.controller.characterMood,
        fallbackEmotion: fallbackEmotion,
      );
      if (aligned != null) {
        playback.playSilently([
          ...dispatch.finishPlayback(),
          ...dispatch.setPlan(aligned),
        ]);
      }
      if (!mounted) return;
      final failedProvider = assistantSpeechTtsProvider(
        segments.first,
        primaryProvider: widget.controller.ttsProvider,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is FishMcpException
                ? '${failedProvider.label} 语音生成失败：${error.message}'
                : error is TtsAudioQualityException
                ? '${failedProvider.label}：${error.message}'
                : error is TtsAudioTooLongException
                ? '${failedProvider.label} 返回的语音明显超长，已停止播放；文本回复不受影响'
                : '${failedProvider.label} 语音生成失败，文本回复不受影响',
          ),
        ),
      );
    } finally {
      preparations?.close();
    }
  }

  Future<_PreparedSpeech> _prepareSpeech(
    AssistantSpeechSegment segment,
    String apiKey,
    int generation, {
    required bool asmr,
    required bool stereoEnabled,
    required TtsStereoPosition stereoPosition,
  }) async {
    // Request the provider-compatible format, then locally decode and balance
    // it into standard PCM16 WAV before playback and lip-sync analysis.
    final provider = assistantSpeechTtsProvider(
      segment,
      primaryProvider: widget.controller.ttsProvider,
    );
    final replyLanguage = widget.controller.characterReplyLanguage;
    final requestedSpeed = widget.controller.fishAudioSpeed;
    final sentencePauseMs = clampFishMcpSentencePauseMs(
      widget.controller.fishMcpSentencePauseMs,
    );
    var actualProvider = provider;
    final playbackFormat = provider == TtsProvider.mimo
        ? 'wav'
        : Platform.isAndroid
        ? 'mp3'
        : 'wav';
    final ttsText = compressRepeatedTtsPunctuation(segment.speechText);
    final plainText = displayTextForAssistantSegment(
      ChatSegment(speaker: segment.speaker, text: ttsText),
    );
    final emotionIntensity = widget.controller.ttsEmotionIntensity;
    final plannedEmotion = RegExp(r'^\[([^\]]+)\]')
        .firstMatch(ttsText)
        ?.group(1);
    final voiceDirection = [
      if (emotionIntensity != TtsEmotionIntensity.off &&
          speechEmotionTags.contains(plannedEmotion))
        'Express $plannedEmotion naturally; preserve continuity with the preceding sentence.',
      if (asmr)
        'Maintain a clear close whisper throughout the whole passage; '
            'do not switch to ordinary voiced speech or add breathing sounds.',
    ].join(' ');
    final fishText = normalizeFishAudioSynthesisText(
      segment.isPrimary
          ? applyFishEmotionIntensityPerSentence(
              ttsText,
              emotionIntensity,
              density: widget.controller.ttsCueDensity,
              asmr: asmr,
              drama3:
                  provider == TtsProvider.fishAudioMcp &&
                  widget.controller.fishMcpUsesDrama3,
            )
          : plainText,
      asmr: asmr,
    );
    Future<String> synthesizeFishMcpWithFallback({
      required String text,
      required String format,
      required double speed,
      required TtsEmotionIntensity emotionIntensity,
    }) async {
      final connected =
          _fishMcpService.isReady || await _fishMcpService.restoreConnection();
      if (!mounted || generation != _speechPlaybackGeneration) {
        throw FishMcpException(
          stage: 'cancelled',
          code: 'request_cancelled',
          message: '当前语音请求已取消，未提交生成。',
        );
      }
      if (!connected) {
        // Connection recovery is never a reason to switch to billable REST.
        throw FishMcpException(
          stage: 'connection',
          code: 'oauth_restore_failed',
          message: 'Fish Audio MCP 未恢复连接，请在语音设置中检查 OAuth 授权后重试。',
        );
      }
      try {
        final referenceId = fishReferenceIdForAssistantSpeech(
          segment,
          primaryReferenceId: widget.controller.fishMcpVoiceForMode(asmr: asmr),
        );
        return await _fishMcpService.synthesize(
          isCurrent: () => mounted && generation == _speechPlaybackGeneration,
          text: text,
          voice: referenceId.trim().isEmpty ? null : referenceId.trim(),
          model: widget.controller.fishMcpModel.trim().isEmpty
              ? null
              : widget.controller.fishMcpModel.trim(),
          language: switch (replyLanguage) {
            AppLanguage.chinese => 'zh',
            AppLanguage.japanese => 'ja',
            AppLanguage.english => 'en',
          },
          format: format,
          speed: speed,
          sentencePauseMs: sentencePauseMs,
        );
      } on Object catch (error) {
        RuntimeLog.instance.warning(
          'TTS',
          'Fish MCP 合成失败：${redactFishMcpText(error.toString())}',
        );
        if (!widget.controller.fishMcpAutoFallback ||
            !(error is FishMcpException && error.allowsRestFallback)) {
          rethrow;
        }
        final fallbackKey = await _secretStore.readFishAudioKey();
        if (!mounted || generation != _speechPlaybackGeneration) rethrow;
        final fallbackModel = widget.controller.fishMcpRestFallbackModel;
        final fallbackReferenceId = fishReferenceIdForAssistantSpeech(
          segment,
          primaryReferenceId: widget.controller.fishAudioReferenceIdForMode(
            asmr: asmr,
            model: fallbackModel,
          ),
        );
        if (fallbackKey.isEmpty || fallbackReferenceId.isEmpty) {
          rethrow;
        }
        RuntimeLog.instance.warning(
          'TTS',
          'Fish MCP 未提交生成请求，按已启用的设置回退 Fish Audio REST，'
              'requestedModel=$fallbackModel：$error',
        );
        actualProvider = TtsProvider.fishAudio;
        return _fishAudioClient.synthesize(
          apiKey: fallbackKey,
          referenceId: fallbackReferenceId,
          model: fallbackModel,
          format: format,
          latency: widget.controller.fishAudioLatency,
          speed: speed,
          baseUrl: widget.controller.fishAudioBaseUrl,
          temperature: emotionIntensity.fishTemperature,
          text: text,
        );
      }
    }

    Future<String> synthesizeOnce() => switch (provider) {
      TtsProvider.fishAudio => _fishAudioClient.synthesize(
        apiKey: apiKey,
        referenceId: fishReferenceIdForAssistantSpeech(
          segment,
          primaryReferenceId: widget.controller.fishAudioReferenceIdForMode(
            asmr: asmr,
          ),
        ),
        model: widget.controller.fishAudioModel,
        format: playbackFormat,
        latency: widget.controller.fishAudioLatency,
        speed: requestedSpeed,
        baseUrl: widget.controller.fishAudioBaseUrl,
        temperature: emotionIntensity.fishTemperature,
        text: fishText,
      ),
      TtsProvider.fishAudioMcp => synthesizeFishMcpWithFallback(
        text: fishText,
        format: playbackFormat,
        speed: requestedSpeed,
        emotionIntensity: emotionIntensity,
      ),
      TtsProvider.dashScope => _dashScopeTtsClient.synthesize(
        apiKey: apiKey,
        baseUrl: widget.controller.dashScopeTtsBaseUrl,
        model: widget.controller.dashScopeTtsModel,
        voice: widget.controller.activeDashScopeTtsVoice,
        language: widget.controller.dashScopeTtsLanguage,
        options: widget.controller.dashScopeTtsOptions,
        instructions:
            QwenTtsConfig.supportsInstructions(
              widget.controller.dashScopeTtsModel,
              voice: widget.controller.activeDashScopeTtsVoice,
            )
            ? mergeTtsInstructions(
                '${widget.controller.dashScopeTtsInstructions} $voiceDirection'
                    .trim(),
                emotionIntensity,
              )
            : '',
        text: plainText,
      ),
      TtsProvider.generic => _genericTtsClient.synthesize(
        apiKey: apiKey,
        baseUrl: widget.controller.genericTtsBaseUrl,
        model: widget.controller.genericTtsModel,
        voice: widget.controller.activeGenericTtsVoice,
        format: playbackFormat,
        speed: requestedSpeed,
        instructions:
            widget.controller.genericTtsModel.toLowerCase().contains(
              'gpt-4o-mini-tts',
            )
            ? '${ttsEmotionInstruction(emotionIntensity)} $voiceDirection'
                  .trim()
            : '',
        text: plainText,
      ),
      TtsProvider.mimo => _mimoTtsClient.synthesize(
        config: widget.controller.mimoTts,
        language: replyLanguage,
        apiKey: apiKey,
        text: ttsText,
        intensity: emotionIntensity,
        density: widget.controller.ttsCueDensity,
        asmr: asmr,
      ),
      TtsProvider.local => LocalTtsClient.instance.synthesize(
        text: plainText,
        preferredLanguage: replyLanguage,
        voiceProfileId: widget.controller.localTtsVoiceProfileId,
      ),
    };

    // A completed/uncertain MCP request must never be regenerated merely
    // because local decoding or duration validation failed.
    final maxAttempts = provider == TtsProvider.fishAudioMcp ? 1 : 2;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (!mounted || generation != _speechPlaybackGeneration) {
        throw const AiServiceException('语音播放已取消');
      }
      var path = await synthesizeOnce();
      _temporarySpeechPaths.add(path);
      try {
        if (generation != _speechPlaybackGeneration) {
          throw const AiServiceException('语音播放已取消');
        }
        final balanced = await balanceSpeechLoudness(
          path,
          asmr: asmr,
          stereoEnabled: stereoEnabled,
          stereoPosition: stereoPosition,
          preserveQuietLevels:
              actualProvider == TtsProvider.fishAudio ||
              actualProvider == TtsProvider.fishAudioMcp,
        );
        if (balanced != path) {
          _temporarySpeechPaths.add(balanced);
          await _deleteTemporarySpeech(path);
          path = balanced;
        }
        if (generation != _speechPlaybackGeneration) {
          throw const AiServiceException('语音播放已取消');
        }
        final bytes = await File(path).readAsBytes();
        final envelope = await loadSpeechEnvelope(path, bytes);
        if (!mounted || generation != _speechPlaybackGeneration) {
          throw const AiServiceException('语音播放已取消');
        }
        final actualDuration = envelope == null && Platform.isWindows
            ? await probeSpeechDuration(path)
            : ttsAudioDuration(envelope);
        if (!mounted || generation != _speechPlaybackGeneration) {
          throw const AiServiceException('语音播放已取消');
        }
        if (actualProvider == TtsProvider.fishAudio ||
            actualProvider == TtsProvider.fishAudioMcp) {
          if (envelope != null || !Platform.isWindows) {
            validateSpeechSignal(envelope);
          } else {
            RuntimeLog.instance.info(
              'TTS',
              '音频已通过系统媒体加载校验；当前编码不支持波形检查，未判断静音或呼吸。',
            );
          }
        }
        final durationAssessment = actualDuration == null
            ? null
            : assessTtsAudioDuration(
                TtsDurationContext(
                  text:
                      actualProvider == TtsProvider.fishAudio ||
                          actualProvider == TtsProvider.fishAudioMcp
                      ? fishText
                      : plainText,
                  languageCode: replyLanguage == AppLanguage.japanese
                      ? 'ja'
                      : replyLanguage == AppLanguage.chinese
                      ? 'zh'
                      : 'en',
                  asmr: asmr,
                  effectiveSpeed: switch (actualProvider) {
                    TtsProvider.dashScope
                        when QwenTtsConfig.isModernModel(
                          widget.controller.dashScopeTtsModel,
                        ) =>
                      widget.controller.dashScopeTtsOptions.rate,
                    TtsProvider.fishAudio ||
                    TtsProvider.fishAudioMcp ||
                    TtsProvider.generic => requestedSpeed,
                    _ => 1,
                  },
                ),
                actualDuration,
              );
        if (durationAssessment != null) {
          RuntimeLog.instance.info(
            'TTS',
            '语音时长评估：${jsonEncode(durationAssessment.summary)}',
          );
        }
        if (durationAssessment?.isOverlong == true) {
          throw TtsAudioTooLongException(
            actual: actualDuration!,
            maximum: durationAssessment!.maximum,
          );
        }
        RuntimeLog.instance.info(
          'TTS',
          '音频文件已准备 provider=${actualProvider.label}, '
              'selectedProvider=${provider.label}, '
              'actualProvider=${actualProvider.label}, '
              'format=${detectAudioContainerExtension(bytes)}, bytes=${bytes.length}, '
              'durationMs=${actualDuration?.inMilliseconds ?? 'unknown'}, '
              'file=${path.split(Platform.pathSeparator).last}',
        );
        return _PreparedSpeech(
          path: path,
          envelope: envelope,
          usedFishMcp: actualProvider == TtsProvider.fishAudioMcp,
          mcpSentencePauseMs: sentencePauseMs,
        );
      } on TtsAudioQualityException catch (error) {
        await _deleteTemporarySpeech(path);
        if (provider == TtsProvider.fishAudioMcp) {
          throw FishMcpException(
            stage: 'audio_validation',
            code: error.code,
            message: '${error.message}；未自动重新生成。',
            generationSubmitted: true,
          );
        }
        if (attempt + 1 >= maxAttempts) rethrow;
        RuntimeLog.instance.warning('TTS', '返回语音未通过音频检查，重试一次：${error.code}');
      } on TtsAudioTooLongException catch (error) {
        await _deleteTemporarySpeech(path);
        if (attempt + 1 >= maxAttempts) {
          if (provider == TtsProvider.fishAudioMcp) {
            throw FishMcpException(
              stage: 'audio_validation',
              code: 'audio_too_long',
              message:
                  '语音已由 ${actualProvider.label} 返回，但音频时长异常'
                  '（${error.actual.inSeconds} 秒，文本上限约 ${error.maximum.inSeconds} 秒）；未自动重新生成。',
              generationSubmitted: true,
            );
          }
          rethrow;
        }
        RuntimeLog.instance.warning(
          'TTS',
          '音频时长超出文本预期，丢弃并重新请求：actualMs=${error.actual.inMilliseconds}, '
              'maximumMs=${error.maximum.inMilliseconds}, attempt=${attempt + 1}/$maxAttempts',
        );
      } on Object {
        await _deleteTemporarySpeech(path);
        rethrow;
      }
    }
    throw const AiServiceException('TTS 音频生成失败');
  }

  Future<void> _deleteTemporarySpeech(String path) async {
    _temporarySpeechPaths.remove(path);
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The OS may still hold the decoder handle briefly; temp cleanup is best effort.
    }
  }

  Future<void> _deleteSpeechSegments(
    Iterable<_CachedSpeechSegment> segments,
  ) async {
    for (final segment in segments) {
      await _deleteTemporarySpeech(segment.path);
    }
  }

  Future<void> _replaceLastSpeech(List<_CachedSpeechSegment> segments) async {
    final previous = _lastSpeech;
    _lastSpeech = List<_CachedSpeechSegment>.unmodifiable(segments);
    for (final segment in segments) {
      _temporarySpeechPaths.remove(segment.path);
    }
    await _deleteSpeechSegments(previous);
    if (mounted) setState(() {});
  }

  Future<void> _clearLastSpeech() async {
    _lastSpeechSource = null;
    _lastSpeechPerformance = null;
    final previous = _lastSpeech;
    _lastSpeech = const [];
    await _deleteSpeechSegments(previous);
    if (mounted) setState(() {});
  }

  Future<void> _regenerateLastSpeech() async {
    final message = widget.controller.messages
        .where((m) => !m.isUser && m.text.trim().isNotEmpty)
        .lastOrNull;
    if (message != null) await _regenerateMessageSpeech(message);
  }

  Future<void> _regenerateMessageSpeech(ChatMessage message) async {
    if (_awaitingWake || _isReplying || _regeneratingSpeech || !_mayPlayVoice) {
      return;
    }
    final target = widget.controller.messages
        .where(
          (current) =>
              !current.isUser &&
              !current.isFailure &&
              current.collectionKey == message.collectionKey &&
              current.text == message.text,
        )
        .firstOrNull;
    if (target == null) return;
    if (!widget.controller.fishTtsEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.interfaceLanguage.text(
              '请先开启语音合成',
              'Enable speech synthesis first',
              '先に音声合成を有効にしてください',
            ),
          ),
        ),
      );
      return;
    }
    final latest = widget.controller.messages
        .where((current) => !current.isUser && current.text.trim().isNotEmpty)
        .lastOrNull;
    final isLatest = latest?.collectionKey == target.collectionKey;
    final source = target.text;
    final performance = isLatest && _lastSpeechSource == source
        ? (_lastSpeechPerformance ?? source)
        : source;
    _cancelSpeechPlayback();
    final generation = ++_replyGeneration;
    setState(() {
      _regeneratingSpeech = true;
      _isReplying = true;
    });
    try {
      await _playTtsIfConfigured(
        performance,
        displaySource: source,
        collectionTarget: target,
        highlightLatest: isLatest,
      );
    } catch (error, stack) {
      RuntimeLog.instance.error('TTS', error, stack);
    } finally {
      if (mounted) {
        setState(() {
          _regeneratingSpeech = false;
          if (generation == _replyGeneration) _isReplying = false;
        });
      }
    }
  }

  Future<void> _replayLastSpeech() async {
    if (_awaitingWake) return;
    await _playCachedSpeech(_lastSpeech);
  }

  Future<void> _showBubbleMessageMenu(
    ChatMessage message,
    Offset position,
    String? speechText,
    ChatSpeaker? speaker,
  ) async {
    if (_awaitingWake || _calls.active || _savingCollection) return;
    final characterId = widget.controller.activeCharacterId;
    final revision = widget.controller.dataRevision;
    final language = widget.controller.interfaceLanguage;
    final canSpeak = !message.isUser && !message.isFailure && !_isReplying;
    final action = await showChatBubbleMenu<String>(
      context: context,
      position: position,
      liquidGlass: widget.controller.liquidGlassChatUi,
      actions: [
        ChatBubbleMenuAction(
          key: const ValueKey('chat-message-action-undo'),
          value: 'undo',
          icon: Icons.undo_rounded,
          enabled:
              !_selectingCollection &&
              widget.controller.messages.any((m) => m.isUser),
          label: language.text(
            '回退上一轮对话、状态与时间',
            'Undo last turn, stats and time',
            '直前の会話・状態・時刻を戻す',
          ),
        ),
        if (!message.isUser) ...[
          ChatBubbleMenuAction(
            key: const ValueKey('chat-message-action-replay'),
            value: 'replay',
            icon: Icons.volume_up_outlined,
            enabled:
                canSpeak &&
                !_selectingCollection &&
                speechText != null &&
                speaker != null,
            label: language.text('重播语音', 'Replay speech', '音声を再生'),
          ),
          ChatBubbleMenuAction(
            key: const ValueKey('chat-message-action-regenerate'),
            value: 'regenerate',
            icon: Icons.refresh_rounded,
            enabled: canSpeak && !_selectingCollection && !_regeneratingSpeech,
            label: language.text('重新生成语音', 'Regenerate speech', '音声を再生成'),
          ),
        ],
        ChatBubbleMenuAction(
          key: const ValueKey('chat-message-action-select'),
          value: 'select',
          icon: Icons.checklist_rounded,
          enabled: !_isReplying,
          label: language.text(
            '选择文字与语音',
            'Select text and audio',
            'テキスト・音声を選択',
          ),
        ),
      ],
    );
    // A menu can outlive a save/character change or a withdrawn message.
    if (action == null ||
        !_conversationIsCurrent(characterId, revision) ||
        !widget.controller.messages.any(
          (m) => m.collectionKey == message.collectionKey,
        ) ||
        _awaitingWake ||
        _calls.active) {
      return;
    }
    switch (action) {
      case 'undo':
        if (!_selectingCollection) _undoLastMessage();
      case 'replay':
        if (canSpeak && speechText != null && speaker != null) {
          await _playMessageSpeech(message, speechText, speaker);
        }
      case 'regenerate':
        if (!_selectingCollection) await _regenerateMessageSpeech(message);
      case 'select':
        if (_isReplying) return;
        if (!_selectingCollection) await _toggleCollection();
        if (!_conversationIsCurrent(characterId, revision) ||
            !_selectingCollection) {
          return;
        }
        setState(() {
          _collectionSelection[message.collectionKey] = {
            'text',
            if (!message.isUser &&
                _availableCollectionVoices.contains(message.collectionKey))
              'voice',
          };
        });
    }
  }

  Future<void> _playMessageSpeech(
    ChatMessage message,
    String text,
    ChatSpeaker speaker,
  ) async {
    if (_awaitingWake || _isReplying || !_mayPlayVoice) return;
    final characterId = widget.controller.activeCharacterId;
    final revision = widget.controller.dataRevision;
    try {
      final store = await ConversationCollectionStore.open(
        characterId: characterId,
      );
      final entries = await store.voiceSegments(message.collectionKey);
      if (!_conversationIsCurrent(characterId, revision)) return;
      final normalized = text.replaceAll(RegExp(r'\s+'), '');
      final index = entries.indexWhere(
        (e) =>
            e.speaker == speaker &&
            e.text.replaceAll(RegExp(r'\s+'), '') == normalized,
      );
      if (index < 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.controller.interfaceLanguage.text(
                  '此段没有可定位的缓存语音',
                  'No mapped audio for this passage',
                  'この台詞に対応する音声がありません',
                ),
              ),
            ),
          );
        }
        return;
      }
      final entry = entries[index];
      final bytes = await File(entry.path).readAsBytes();
      final envelope = await loadSpeechEnvelope(entry.path, bytes);
      if (!_conversationIsCurrent(characterId, revision) || _isReplying) {
        return;
      }
      await _playCachedSpeech([
        _CachedSpeechSegment(
          path: entry.path,
          text: entry.text,
          speaker: entry.speaker,
          envelope: envelope,
          expression: null,
          action: null,
        ),
      ], highlightLatest: false);
    } catch (error) {
      if (_conversationIsCurrent(characterId, revision)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _playSpeechClip(
    String path,
    int generation,
    Future<void> cancellation, {
    bool Function()? isCurrent,
  }) async {
    bool current() =>
        mounted &&
        generation == _speechPlaybackGeneration &&
        (isCurrent?.call() ?? true);
    final completed = Completer<void>();
    completed.future.ignore();
    var sourcePrepared = false;
    final subscription = _audioPlayer.onPlayerComplete.listen(
      (_) {
        if (!completed.isCompleted) completed.complete();
      },
      onError: (Object error, StackTrace stack) {
        if (sourcePrepared && !completed.isCompleted) {
          completed.completeError(error, stack);
        }
      },
    );
    try {
      final started = await playSpeechFile(
        _audioPlayer,
        path,
        isCurrent: current,
        onPrepared: () => sourcePrepared = true,
      );
      if (started) {
        await Future.any([
          completed.future.timeout(const Duration(minutes: 10)),
          cancellation,
        ]);
      }
    } on Object {
      if (current()) {
        try {
          await _audioPlayer.stop();
        } on Object {
          // Preserve the original playback error.
        }
      }
      rethrow;
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _playCachedSpeech(
    List<_CachedSpeechSegment> source, {
    bool highlightLatest = true,
  }) async {
    if (!_mayPlayVoice) return;
    if (source.isEmpty || _isReplying) return;
    _cancelDialoguePerformance();
    final segments = List<_CachedSpeechSegment>.of(source);
    final generation = ++_speechPlaybackGeneration;
    final previousCancellation = _speechCancellation;
    if (previousCancellation != null && !previousCancellation.isCompleted) {
      previousCancellation.complete();
    }
    final cancellation = Completer<void>();
    _speechCancellation = cancellation;
    Stopwatch? previousClipFinished;
    try {
      for (var index = 0; index < segments.length; index++) {
        final segment = segments[index];
        if (index > 0 &&
            segments[index - 1].usedFishMcp &&
            segment.usedFishMcp) {
          await _pauseBetweenMcpClips(
            cancellation.future,
            Duration(milliseconds: segments[index - 1].mcpSentencePauseMs) -
                previousClipFinished!.elapsed,
          );
        }
        if (!mounted || generation != _speechPlaybackGeneration) return;
        final latestResponse = widget.controller.messages
            .where(
              (message) => !message.isUser && message.text.trim().isNotEmpty,
            )
            .lastOrNull
            ?.text;
        if (latestResponse != null && highlightLatest) {
          _showAssistantSegment(
            _displayIndexForSpeechSegment(
              latestResponse,
              segment.speaker,
              segment.speakerOrdinal ??
                  segments
                      .take(index)
                      .where((s) => s.speaker == segment.speaker)
                      .length,
            ),
            const Duration(seconds: 6),
          );
        }
        if (_usesProtectedSpine && segment.speaker == ChatSpeaker.ryza) {
          if (segment.posture case final posture?) _selectPosture(posture);
          if (segment.expression case final expression?) {
            _applyExpression(
              expression,
              intensity: segment.expressionIntensity,
            );
          }
          if (segment.action case final action?) {
            _performSemanticAction(action);
          }
        }
        await _audioPlayer.stop();
        await _audioPlayer.setVolume(widget.controller.voiceVolume);
        if (segment.speaker == ChatSpeaker.ryza) {
          _startSpeakingAnimation(
            envelope: segment.envelope,
            awaitingAudio: true,
          );
        } else {
          _stopSpeakingAnimation();
        }
        if (_usesProtectedSpine && segment.speaker == ChatSpeaker.ryza) {
          for (final id in segment.motionGroupIds.take(2)) {
            _performMotionGroupIntent(id);
          }
        }
        await _playSpeechClip(segment.path, generation, cancellation.future);
        if (generation != _speechPlaybackGeneration) return;
        previousClipFinished = Stopwatch()..start();
        if (index + 1 < segments.length) {
          if (segment.speaker == ChatSpeaker.ryza &&
              segments[index + 1].speaker == ChatSpeaker.ryza) {
            _pauseSpeakingBetweenSegments();
          } else {
            _stopSpeakingAnimation();
          }
        } else {
          _stopSpeakingAnimation();
        }
      }
    } on Object {
      if (!mounted || generation != _speechPlaybackGeneration) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('上一条语音文件已失效，请重新生成回复')));
      if (highlightLatest) await _clearLastSpeech();
    } finally {
      if (generation == _speechPlaybackGeneration) _stopSpeakingAnimation();
      _showAssistantSegment(null, Duration.zero);
      if (identical(_speechCancellation, cancellation)) {
        _speechCancellation = null;
      }
    }
  }

  Future<void> _pauseBetweenMcpClips(
    Future<void> cancellation,
    Duration remaining,
  ) async {
    if (remaining <= Duration.zero) return;
    final elapsed = Completer<void>();
    final timer = Timer(remaining, elapsed.complete);
    try {
      await Future.any([elapsed.future, cancellation]);
    } finally {
      timer.cancel();
    }
  }

  void _cancelDialoguePerformance() {
    _dialoguePerformancePlayback?.cancelPending();
    _dialoguePerformancePlayback = null;
  }

  void _cancelSpeechPlayback() {
    _cancelDialoguePerformance();
    _clearPerformanceQueue();
    _speechPlaybackGeneration += 1;
    final cancellation = _speechCancellation;
    if (cancellation != null && !cancellation.isCompleted) {
      cancellation.complete();
    }
    _speechCancellation = null;
    unawaited(_audioPlayer.stop());
    for (final path in _temporarySpeechPaths.toList()) {
      unawaited(_deleteTemporarySpeech(path));
    }
    if (_isCharacterSpeaking) _stopSpeakingAnimation();
    _showAssistantSegment(null, Duration.zero);
  }

  void _handleCompanionRuntimeChange() {
    final stopped = _companionRuntime.stopRequested;
    final newlyStopped = stopped && !_companionStopped;
    _companionStopped = stopped;
    if (!mounted || !newlyStopped) return;
    // Stopping background companionship cancels speech, never the chat reply.
    _cancelSpeechPlayback();
    unawaited(_effectPlayer.stop());
  }

  bool get _mayPlayVoice =>
      !_awaitingWake &&
      !_companionRuntime.stopRequested &&
      !CallAudioPriority.instance.value &&
      (widget.pageActive || widget.controller.backgroundVoicePlayback);

  void _syncBackgroundVoicePolicy() {
    if (!_mayPlayVoice &&
        (_isCharacterSpeaking || _speechCancellation != null)) {
      _cancelSpeechPlayback();
    }
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pauseCharacterAnimation != widget.pauseCharacterAnimation) {
      _syncCharacterAnimationPause();
    }
    if (oldWidget.pageActive != widget.pageActive) {
      if (!widget.pageActive) {
        _cancelFacePull();
        _dialoguePerformancePlayback?.cancelPending();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncBackgroundVoicePolicy();
      });
    }
  }

  Duration _readingDurationFor(String text) => Duration(
    milliseconds: (stripLeadingTtsCues(text).length * 70)
        .clamp(3000, 10000)
        .toInt(),
  );

  int? _displayIndexForSpeechSegment(
    String response,
    ChatSpeaker speaker,
    int speakerOrdinal,
  ) {
    for (final message in widget.controller.messages.reversed) {
      if (!message.isUser && message.text == response) {
        response = message.displayText;
        break;
      }
    }
    var currentSpeaker = 0;
    final segments = parseAssistantSegments(
      response,
      defaultPrimaryCharacterId: widget.controller.activeCharacterId,
    ).where((segment) => displayTextForAssistantSegment(segment).isNotEmpty);
    var displayIndex = 0;
    for (final segment in segments) {
      final matchesSpeaker = speaker == ChatSpeaker.ryza
          ? segment.speaker == ChatSpeaker.ryza
          : isKlaudiaSpeechSegment(
              segment,
              activeCharacterId: widget.controller.activeCharacterId,
            );
      if (matchesSpeaker) {
        if (currentSpeaker == speakerOrdinal) return displayIndex;
        currentSpeaker += 1;
      }
      displayIndex += 1;
    }
    return null;
  }

  void _showAssistantSegment(int? index, Duration duration) {
    if (!mounted ||
        (_activeAssistantSegmentIndex == index &&
            _activeSegmentDisplayDuration == duration)) {
      return;
    }
    setState(() {
      _activeAssistantSegmentIndex = index;
      _activeSegmentDisplayDuration = duration;
    });
  }

  Future<void> _translateReply(
    ChatMessage message,
    String apiKey, {
    required LlmProvider provider,
    required String baseUrl,
    required String model,
    TranslationLanguage? expectedLanguage,
  }) async {
    final language = expectedLanguage ?? widget.controller.translationLanguage;
    final capturedLanguage = expectedLanguage != null;
    if (language == TranslationLanguage.none ||
        (!capturedLanguage && !widget.controller.independentTranslation)) {
      return;
    }
    final revision = widget.controller.dataRevision;
    try {
      final translated = await DialogueTranslator().translate(
        source: message.text,
        language: language.promptLabel!,
        targetLanguage: translationLanguageToAppLanguage(language),
        complete: (messages) => _aiClient.complete(
          lightweight: true,
          provider: provider,
          baseUrl: baseUrl,
          apiKey: apiKey,
          model: model,
          messages: messages,
        ),
      );
      if (!mounted ||
          revision != widget.controller.dataRevision ||
          (!capturedLanguage &&
              (!widget.controller.independentTranslation ||
                  language != widget.controller.translationLanguage))) {
        return;
      }
      final active = _activeAssistantSegmentIndex;
      final sourceSegments = parseAssistantSegments(
        message.text,
        defaultPrimaryCharacterId: widget.controller.activeCharacterId,
      ).where((s) => displayTextForAssistantSegment(s).isNotEmpty).toList();
      final activeSpeaker =
          active != null && active >= 0 && active < sourceSegments.length
          ? sourceSegments[active].speaker
          : null;
      final speechSpeaker = activeSpeaker == ChatSpeaker.ryza
          ? ChatSpeaker.ryza
          : activeSpeaker == ChatSpeaker.character &&
                isKlaudiaSpeechSegment(
                  sourceSegments[active!],
                  activeCharacterId: widget.controller.activeCharacterId,
                )
          ? ChatSpeaker.character
          : null;
      final ordinal = speechSpeaker == null
          ? -1
          : sourceSegments
                    .take(active! + 1)
                    .where(
                      (segment) => speechSpeaker == ChatSpeaker.ryza
                          ? segment.speaker == ChatSpeaker.ryza
                          : isKlaudiaSpeechSegment(
                              segment,
                              activeCharacterId:
                                  widget.controller.activeCharacterId,
                            ),
                    )
                    .length -
                1;
      final attached = await widget.controller.attachTranslation(
        message,
        translated,
      );
      if (attached &&
          mounted &&
          revision == widget.controller.dataRevision &&
          widget.controller.messages.lastOrNull?.id == message.id &&
          ordinal >= 0 &&
          speechSpeaker != null) {
        setState(
          () => _activeAssistantSegmentIndex = _displayIndexForSpeechSegment(
            message.text,
            speechSpeaker,
            ordinal,
          ),
        );
      }
    } on Object catch (error, stack) {
      RuntimeLog.instance.error('Translation', error, stack);
      if (!mounted ||
          revision != widget.controller.dataRevision ||
          !widget.controller.messages.contains(message)) {
        return;
      }
      final ui = widget.controller.interfaceLanguage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ui.text(
              '翻译失败，已保留原文',
              'Translation failed; original text retained',
              '翻訳に失敗しました。原文を表示します',
            ),
          ),
          action: SnackBarAction(
            label: ui.text('重试', 'Retry', '再試行'),
            onPressed: () {
              if (mounted) {
                unawaited(
                  _translateReply(
                    message,
                    apiKey,
                    provider: provider,
                    baseUrl: baseUrl,
                    model: model,
                    expectedLanguage: language,
                  ),
                );
              }
            },
          ),
        ),
      );
    }
  }

  List<ChatMessage> _unconsolidatedDialogue(List<ChatMessage> snapshot) {
    final checkpointId = widget.controller.lastRecentMemoryMessageId;
    final checkpoint = checkpointId == null || checkpointId.isEmpty
        ? -1
        : snapshot.indexWhere(
            (message) => message.isUser && message.id == checkpointId,
          );
    var start = checkpoint + 1;
    while (start < snapshot.length && !snapshot[start].isUser) {
      start++;
    }
    return snapshot.skip(start).where((message) => !message.isFailure).toList();
  }

  Future<String> _longTermMemoryBatchKey(
    AppController controller,
    int start,
    int end,
    List<String> memories,
  ) => buildMemoryBatchRetryKey(
    dataRevision: controller.dataRevision,
    start: start,
    end: end,
    memoryEditRevision: controller.memoryEditRevision,
    memories: memories,
  );

  bool _longTermMemoryBatchCooling(String key) {
    return _longTermMemoryCooldown.isCooling(key);
  }

  void _coolLongTermMemoryBatch(String key) {
    _longTermMemoryCooldown.markFailed(
      key,
      retryAfter: DateTime.now().add(_longTermMemoryRetryCooldown),
    );
  }

  void _clearLongTermMemoryBatchCooldown() {
    _longTermMemoryCooldown.markSucceeded();
  }

  Future<void> _refreshLongTermMemory(
    String apiKey, {
    required LlmProvider provider,
    required String baseUrl,
    required String model,
    List<ChatMessage>? completedMessages,
    int? dataRevision,
  }) async {
    final snapshot = (completedMessages ?? widget.controller.messages)
        .where((message) => !message.isFailure)
        .toList();
    final revision = dataRevision ?? widget.controller.dataRevision;
    if (!mounted ||
        revision != widget.controller.dataRevision ||
        !widget.controller.longTermMemoryEnabled) {
      return;
    }
    if (_memoryRefreshGate.running) {
      _pendingMemoryRefresh = () => _refreshLongTermMemory(
        apiKey,
        provider: provider,
        baseUrl: baseUrl,
        model: model,
        completedMessages: snapshot,
        dataRevision: revision,
      );
      RuntimeLog.instance.info('Memory', '整理正在进行，已合并后续请求');
      return;
    }
    final generation = _memoryRefreshGate.begin()!;
    final pendingMessages = _unconsolidatedDialogue(snapshot);
    final pendingTurns = pendingMessages
        .where((message) => message.isUser)
        .length;
    final lastUserInput = pendingMessages
        .where((message) => message.isUser)
        .lastOrNull
        ?.text;
    final shouldRecordRecent =
        pendingTurns >= 4 ||
        (pendingTurns > 0 &&
            AppController.shouldRefreshMemoryImmediately(lastUserInput ?? ''));
    var recordedRecent = false;
    try {
      if (shouldRecordRecent) {
        var turnCount = 0;
        var batchEnd = pendingMessages.length;
        for (var index = 0; index < pendingMessages.length; index++) {
          if (pendingMessages[index].isUser && ++turnCount > 4) {
            batchEnd = index;
            break;
          }
        }
        final batch = pendingMessages.take(batchEnd).toList();
        final lastUser = batch.where((message) => message.isUser).last;
        final dialogue = batch
            .map(
              (message) => message.isUser
                  ? '用户：${message.text}'
                  : displayTextForAssistantResponse(message.text),
            )
            .join('\n');
        final editRevision = widget.controller.memoryEditRevision;
        RuntimeLog.instance.info(
          'Memory',
          '整理最近记忆：model=$model，turns=${batch.where((message) => message.isUser).length}，characters=${dialogue.length}',
        );
        final recent = await RecentMemoryConsolidator()
            .consolidate(
              dialogue: dialogue,
              now: DateTime.now(),
              summaryLanguage: widget.controller.interfaceLanguage,
              complete: (messages) => _aiClient.complete(
                lightweight: true,
                provider: provider,
                baseUrl: baseUrl,
                apiKey: apiKey,
                model: model,
                messages: messages,
              ),
              completeWithBudget: (messages, {maxCompletionTokens}) =>
                  _aiClient.complete(
                    lightweight: true,
                    provider: provider,
                    baseUrl: baseUrl,
                    apiKey: apiKey,
                    model: model,
                    messages: messages,
                    maxCompletionTokens: maxCompletionTokens,
                  ),
              maxCompletionTokens: 1024,
            )
            .timeout(const Duration(seconds: 45));
        if (!mounted ||
            !_memoryRefreshGate.owns(generation) ||
            revision != widget.controller.dataRevision ||
            !widget.controller.longTermMemoryEnabled) {
          return;
        }
        if (recent != null) {
          recordedRecent = widget.controller.appendRecentMemory(
            recent,
            lastMessageId: lastUser.id,
            expectedEditRevision: editRevision,
          );
          if (recordedRecent) {
            RuntimeLog.instance.info('Memory', '最近记忆已保存');
          } else {
            RuntimeLog.instance.info('Memory', '丢弃最近记忆：对话或手动编辑已改变');
          }
        } else {
          RuntimeLog.instance.warning('Memory', '最近记忆返回无效 JSON，等待下次重试');
        }
      }

      final controller = widget.controller;
      final start = controller.longTermMemoryConsolidatedCount;
      final end = start + 8;
      if (controller.recentMemories.length >= end) {
        final recentBatch = controller.recentMemories
            .skip(start)
            .take(8)
            .toList();
        final batchKey = await _longTermMemoryBatchKey(
          controller,
          start,
          end,
          recentBatch,
        );
        if (_longTermMemoryBatchCooling(batchKey)) {
          RuntimeLog.instance.info(
            'Memory',
            '跳过长期记忆重复整理：batch=$start-$end，冷却中',
          );
        } else {
          final previousMemory = controller.memorySummary;
          final editRevision = controller.memoryEditRevision;
          RuntimeLog.instance.info(
            'Memory',
            '整理长期记忆：model=$model，recent=8，batch=$start-$end',
          );
          try {
            // Long-term consolidation only needs a small JSON ledger.  A
            // bounded completion prevents reasoning-heavy providers from
            // spending 30–60 seconds generating thousands of unused tokens.
            final memory = await MemoryConsolidator()
                .consolidate(
                  previousMemory: previousMemory,
                  recentMemories: recentBatch,
                  promptOverride: controller.memoryConsolidationPrompt,
                  now: DateTime.now(),
                  summaryLanguage: controller.interfaceLanguage,
                  complete: (messages) => _aiClient.complete(
                    lightweight: true,
                    provider: provider,
                    baseUrl: baseUrl,
                    apiKey: apiKey,
                    model: model,
                    messages: messages,
                  ),
                  completeWithBudget: (messages, {maxCompletionTokens}) =>
                      _aiClient.complete(
                        lightweight: true,
                        provider: provider,
                        baseUrl: baseUrl,
                        apiKey: apiKey,
                        model: model,
                        messages: messages,
                        maxCompletionTokens: maxCompletionTokens,
                      ),
                  maxCompletionTokens: 2048,
                )
                .timeout(const Duration(seconds: 75));
            if (!mounted ||
                !_memoryRefreshGate.owns(generation) ||
                revision != controller.dataRevision ||
                !controller.longTermMemoryEnabled ||
                previousMemory != controller.memorySummary) {
              RuntimeLog.instance.info('Memory', '丢弃长期记忆：记忆、存档或开关已改变');
              return;
            }
            if (memory != null &&
                controller.applyConsolidatedLongTermMemory(
                  memory,
                  expectedEditRevision: editRevision,
                  throughRecentMemoryCount: end,
                )) {
              _clearLongTermMemoryBatchCooldown();
              RuntimeLog.instance.info('Memory', '长期记忆整理成功，已保存');
            } else {
              _coolLongTermMemoryBatch(batchKey);
              RuntimeLog.instance.warning(
                'Memory',
                '长期记忆整理无效或已过期，保留旧记忆；本批次进入冷却',
              );
            }
          } on Object catch (error, stackTrace) {
            _coolLongTermMemoryBatch(batchKey);
            RuntimeLog.instance.error('Memory', error, stackTrace);
            RuntimeLog.instance.warning('Memory', '长期记忆整理失败，本批次将在冷却后重试');
          }
        }
      }
      if (recordedRecent &&
          _unconsolidatedDialogue(widget.controller.messages)
                  .where((message) => message.isUser)
                  .length >=
              4 &&
          _pendingMemoryRefresh == null) {
        _pendingMemoryRefresh = () => _refreshLongTermMemory(
          apiKey,
          provider: provider,
          baseUrl: baseUrl,
          model: model,
        );
      }
    } on Object catch (error, stackTrace) {
      RuntimeLog.instance.error('Memory', error, stackTrace);
      // Memory consolidation is best-effort and must not break normal chat.
    } finally {
      if (_memoryRefreshGate.finish(generation)) {
        final pending = _pendingMemoryRefresh;
        _pendingMemoryRefresh = null;
        if (mounted && pending != null) unawaited(pending());
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.minScrollExtent;
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _handleConversationScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final shouldShow = position.pixels > position.minScrollExtent + 12;
    if (shouldShow == _showScrollToBottomIndicator || !mounted) return;
    setState(() => _showScrollToBottomIndicator = shouldShow);
  }

  void _showLatestAssistantFromStartIfOverflow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _latestAssistantMessageKey.currentContext;
      if (!mounted || context == null || !_scrollController.hasClients) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.04,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Widget _virtualPhoneDetailPage(
    BuildContext context, {
    required String title,
    required Widget body,
    Widget? titleContent,
  }) {
    final glass = GlassStyleScope.resolve(
      context,
      fallback: widget.controller.liquidGlassChatUi,
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        // These pages sit on the phone route's black base. Keep the header
        // readable in the light theme even when the body uses liquid glass.
        backgroundColor: glassPageHeaderColor(context),
        title: Padding(
          padding: const EdgeInsets.only(left: 40),
          child:
              titleContent ??
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
      body: GlassPageSurface(liquidGlass: glass, child: body),
    );
  }

  Widget _buildVirtualPhoneStatusPage(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final language = controller.interfaceLanguage;
        final posture = !_usesProtectedSpine
            ? language.text('静态立绘', 'Portrait', '静止画')
            : _appearance.isStanding
            ? language.text('站姿', 'Standing', '立ち姿')
            : _sittingId == 'sitting_agura'
            ? language.text('盘腿坐姿', 'Cross-legged', 'あぐら')
            : language.text('自然坐姿', 'Seated', '自然な座り姿');
        return StatusNumericEditGate(
          title: language.text('角色状态', 'Character status', 'キャラクター状態'),
          language: language,
          resetToken: (controller.activeCharacterId, controller.dataRevision),
          builder: (context, title, access) => _virtualPhoneDetailPage(
            context,
            title: language.text('角色状态', 'Character status', 'キャラクター状態'),
            titleContent: title,
            body: CharacterStatusPanel(
              key: ValueKey('character-status-${controller.activeCharacterId}'),
              language: language,
              characterName: controller.activeCharacterProfile.names.forLocale(
                language == AppLanguage.english
                    ? 'en'
                    : language == AppLanguage.japanese
                    ? 'ja'
                    : 'zh',
              ),
              state: controller.characterState,
              silhouette: _usesProtectedSpine
                  ? CharacterStatusSilhouettes.ryza()
                  : null,
              sensitivity: controller.bodySensitivity,
              manualEditingEnabled: access.value,
              onSensitivityChanged: (part, value) {
                if (access.value) controller.setBodySensitivity(part, value);
              },
              onSensitivityUnlock: (part) {
                if (access.value) controller.unlockBodySensitivity(part);
              },
              touchGrowthEnabled: controller.bodySensitivityTouchEnabled,
              onTouchGrowthChanged: controller.setBodySensitivityTouchEnabled,
              clock: controller.storyClock,
              clockEnabled: controller.storyClockEnabled,
              relationshipPoints: controller.relationshipPoints,
              postureLabel: posture,
              outfitLabel: _usesProtectedSpine ? _appearance.label : null,
              location:
                  '${controller.selectedAreaName}\n${controller.selectedStageName}',
              sceneTimeLabel: switch (controller.sceneTime) {
                SceneTime.morning => language.text('早晨', 'Morning', '朝'),
                SceneTime.afternoon => language.text('午后', 'Afternoon', '午後'),
                SceneTime.evening => language.text('傍晚', 'Evening', '夕方'),
                SceneTime.night => language.text('夜晚', 'Night', '夜'),
              },
              memoryEnabled: controller.longTermMemoryEnabled,
            ),
          ),
        );
      },
    );
  }

  VirtualPhoneStatusInfo _virtualPhoneStatusInfo() {
    final controller = widget.controller;
    return VirtualPhoneStatusInfo(
      llmLatency: controller.llmDialogueLatency,
      signalBars: controller.llmDialogueSignalBars,
      satietyEnabled: controller.storyClockEnabled,
      satiety: controller.storyClock.satiety,
    );
  }

  VirtualPhoneHomeInfo _virtualPhoneHomeInfo() {
    final controller = widget.controller;
    final language = controller.interfaceLanguage;
    final now = DateTime.now();
    final timeLabel = controller.storyClockEnabled
        ? controller.storyClock.timeLabel
        : '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final dayLabel = controller.storyClockEnabled
        ? language.text(
            '第${controller.storyClock.day}天',
            'Day ${controller.storyClock.day}',
            '${controller.storyClock.day}日目',
          )
        : language.text('第${now.day}天', 'Day ${now.day}', '${now.day}日目');
    final weather = VirtualPhoneWeather.estimate(
      areaId: controller.selectedAreaId,
      stageId: controller.selectedStageId,
      sceneTime: controller.sceneTime.name,
    );
    return VirtualPhoneHomeInfo(
      dayLabel: dayLabel,
      timeLabel: timeLabel,
      carrierLabel: controller.virtualPhoneCarrierName,
      locationLabel: controller.selectedAreaName,
      locationDetail: controller.selectedStageName,
      temperatureLabel: '${weather.temperatureCelsius}°C',
      weatherLabel: weather.label(language),
      weatherIcon: weather.icon,
    );
  }

  Widget _buildVirtualPhoneSavesPage(BuildContext context) =>
      _virtualPhoneDetailPage(
        context,
        title: widget.controller.interfaceLanguage.text(
          '本地存档',
          'Local saves',
          'ローカルセーブ',
        ),
        body: LocalSavePage(controller: widget.controller),
      );

  Future<void> _openFullscreenComposer() async {
    if (_awaitingWake) return;
    if (!widget.controller.splitNarrationComposer) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final language = widget.controller.interfaceLanguage;
    final send = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black45,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) => Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: GlassSurface(
            liquidGlass: widget.controller.liquidGlassChatUi,
            readableText: true,
            fallbackColor: Theme.of(context).colorScheme.surface
                .withValues(alpha: .94),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Expanded(
                    child: NarrationComposerFields(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      controllers: [
                        _narrationInputController,
                        _inputController,
                        _narrationBottomInputController,
                      ],
                      hints: [
                        language.text(
                          '旁白（环境、动作、神态）',
                          'Opening narration',
                          '上部ナレーション',
                        ),
                        language.text(
                          '你想说的话',
                          'What you want to say',
                          'あなたが話す内容',
                        ),
                        language.text(
                          '下方旁白（反应、收尾、气氛）',
                          'Closing narration',
                          '下部ナレーション',
                        ),
                      ],
                      expanded: true,
                      onToggleExpanded: () => Navigator.pop(context, false),
                      expandLabel: language.text(
                        '收起输入框',
                        'Collapse input',
                        '入力欄を縮小',
                      ),
                      readOnly:
                          _isReplying &&
                          !widget.controller.unlockInputWhileReplying,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(
                          language.text(
                            '返回（保留草稿）',
                            'Back (keep draft)',
                            '戻る（下書きを保持）',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _isReplying
                            ? null
                            : () => Navigator.pop(context, true),
                        icon: const Icon(Icons.arrow_upward_rounded),
                        label: Text(language.text('发送', 'Send', '送信')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (send == true && !_isReplying) await _sendMessage();
  }

  Future<void> _takePhoto() async {
    if (_isReplying) return;
    final characterId = widget.controller.activeCharacterId;
    final revision = widget.controller.dataRevision;
    if (!Platform.isAndroid && !Platform.isIOS) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('当前平台暂不支持直接拍照，请选择已有图片')));
      return;
    }
    var status = await Permission.camera.status;
    if (!status.isGranted) status = await Permission.camera.request();
    if (!_conversationIsCurrent(characterId, revision)) return;
    if (!status.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status.isPermanentlyDenied
                ? '相机权限已被禁止，请在系统设置中开启后重试'
                : '未授予相机权限，无法拍照',
          ),
        ),
      );
      return;
    }
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 92,
        requestFullMetadata: false,
      );
      if (photo == null || !_conversationIsCurrent(characterId, revision)) {
        return;
      }
      final size = await photo.length();
      if (!_conversationIsCurrent(characterId, revision)) return;
      final currentTotal = _pendingAttachments.fold<int>(
        0,
        (total, attachment) => total + attachment.size,
      );
      if (size > 10 * 1024 * 1024 || currentTotal + size > 10 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('照片或本次附件总大小超过 10MB')));
        return;
      }
      final bytes = await photo.readAsBytes();
      if (!_conversationIsCurrent(characterId, revision)) return;
      final name = photo.name.isEmpty ? 'camera.jpg' : photo.name;
      final attachment = await _createAttachment(
        name: name,
        mimeType: _mimeTypeForFile(name),
        bytes: bytes,
      );
      if (!_conversationIsCurrent(characterId, revision)) return;
      setState(() {
        _pendingAttachments.add(attachment);
      });
    } on Object catch (error, stackTrace) {
      RuntimeLog.instance.error('Camera', error, stackTrace);
      if (!_conversationIsCurrent(characterId, revision)) return;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('拍照失败，请重试或从相册选择图片')));
    }
  }

  Future<void> _pickAttachments({required bool imagesOnly}) async {
    final characterId = widget.controller.activeCharacterId;
    final revision = widget.controller.dataRevision;
    const maxBytes = 10 * 1024 * 1024;
    final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(
        type: imagesOnly ? FileType.image : FileType.custom,
        allowedExtensions: imagesOnly
            ? null
            : const [
                'pdf',
                'txt',
                'md',
                'csv',
                'json',
                'doc',
                'docx',
                'xls',
                'xlsx',
                'ppt',
                'pptx',
              ],
      );
    } on Object catch (error, stackTrace) {
      RuntimeLog.instance.error('Attachment', error, stackTrace);
      if (!mounted || !_conversationIsCurrent(characterId, revision)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.interfaceLanguage.text(
              '无法打开附件，请重试或选择其他文件。',
              'Could not open the attachment. Try again or choose another file.',
              '添付ファイルを開けません。再試行するか、別のファイルを選んでください。',
            ),
          ),
        ),
      );
      return;
    }
    if (files.isEmpty || !_conversationIsCurrent(characterId, revision)) {
      return;
    }
    var totalBytes = _pendingAttachments.fold<int>(
      0,
      (total, attachment) => total + attachment.size,
    );
    final accepted = <ChatAttachment>[];
    final rejected = <String>[];
    for (final file in files) {
      if (!_conversationIsCurrent(characterId, revision)) return;
      try {
        final size = await file.length();
        if (!_conversationIsCurrent(characterId, revision)) return;
        if (size > maxBytes || totalBytes + size > maxBytes) {
          rejected.add(file.name);
          continue;
        }
        final bytes = await file.readAsBytes();
        if (!_conversationIsCurrent(characterId, revision)) return;
        // Document providers may report a stale or unknown length. Enforce the
        // request limit against the data that will actually be sent as well.
        if (bytes.length > maxBytes || totalBytes + bytes.length > maxBytes) {
          rejected.add(file.name);
          continue;
        }
        accepted.add(
          await _createAttachment(
            name: file.name,
            mimeType: _mimeTypeForFile(file.name),
            bytes: bytes,
          ),
        );
        totalBytes += bytes.length;
      } on Object {
        if (!_conversationIsCurrent(characterId, revision)) return;
        rejected.add(file.name);
      }
    }
    if (!_conversationIsCurrent(characterId, revision)) return;
    if (accepted.isNotEmpty) {
      setState(() => _pendingAttachments.addAll(accepted));
    }
    if (rejected.isNotEmpty) {
      RuntimeLog.instance.warning(
        'Attachment',
        '附件读取或大小校验失败，数量=${rejected.length}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('附件读取失败或单次总大小超过 10MB：${rejected.join('、')}')),
      );
    }
  }

  Future<ChatAttachment> _createAttachment({
    required String name,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    Uint8List? thumbnailBytes;
    String? thumbnailKey;
    if (mimeType.startsWith('image/')) {
      thumbnailBytes = await _createImageThumbnail(bytes);
      if (thumbnailBytes != null) {
        thumbnailKey = await AttachmentThumbnailStore.write(thumbnailBytes);
        if (thumbnailKey == null) {
          RuntimeLog.instance.warning('Attachment', '历史图片缩略图写入失败：$name');
        }
      }
    }
    return ChatAttachment(
      name: name,
      mimeType: mimeType,
      size: bytes.length,
      bytes: bytes,
      thumbnailBytes: thumbnailBytes,
      thumbnailKey: thumbnailKey,
    );
  }

  Future<Uint8List?> _createImageThumbnail(Uint8List bytes) async {
    ui.Codec? codec;
    ui.Image? source;
    ui.Image? thumbnail;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      source = (await codec.getNextFrame()).image;
      final scale = min(1.0, min(320 / source.width, 240 / source.height));
      final width = max(1, (source.width * scale).round());
      final height = max(1, (source.height * scale).round());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        source,
        Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..filterQuality = FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      thumbnail = await picture.toImage(width, height);
      picture.dispose();
      final data = await thumbnail.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } on Object catch (error, stackTrace) {
      RuntimeLog.instance.warning('Attachment', '图片缩略图生成失败：$error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    } finally {
      thumbnail?.dispose();
      source?.dispose();
      codec?.dispose();
    }
  }

  String _imagePromptForIntent(ImageGenerationIntent intent) {
    final controller = widget.controller;
    final profile = controller.activeCharacterProfile;
    if (!intent.requiresConversationContext) {
      return buildImageGenerationPrompt(
        intent: intent,
        context: ImageGenerationPromptContext(
          characterName: profile.names.chinese,
        ),
      );
    }
    final home = _virtualPhoneHomeInfo();
    final ryzaContext =
        controller.activeCharacterId == CharacterRuntimeIds.ryza;
    return buildImageGenerationPrompt(
      intent: intent,
      context: ImageGenerationPromptContext(
        characterName: '${profile.names.chinese}（${profile.names.japanese}）',
        characterProfile:
            ryzaContext && controller.characterPersonaInjectionEnabled
            ? controller.editableCharacterPersona
            : '',
        worldBackground: controller.worldSettingInjectionEnabled
            ? controller.editableWorldSetting
            : '',
        location:
            '${controller.selectedAreaName} / ${controller.selectedStageName}',
        storyTime: controller.storyClockEnabled
            ? '第${controller.storyClock.day}天 ${controller.storyClock.timeLabel}，${controller.sceneTime.label}'
            : controller.sceneTime.label,
        weather: '${home.weatherLabel}，${home.temperatureLabel}',
        // A bare image command defaults to Ryza even in another character's
        // conversation. Never apply that character's persona or outfit to her.
        appearance: ryzaContext
            ? '${_appearance.label}。${_appearance.promptDescription}'
            : '',
        history: controller.messages.map(
          (message) => ImageGenerationPromptMessage(
            text: message.text,
            isUser: message.isUser,
            isFailure: message.isFailure,
            isGeneratedImageRecord: message.attachments.any(
              (attachment) => attachment.generatedImageTaskId != null,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startImageGeneration(
    String prompt, {
    String? userMessageId,
    ImageGenerationTask? retryTask,
  }) async {
    final store = _imageGenerationStore;
    final config = widget.controller.imageGeneration;
    final targetCharacterId = widget.controller.activeCharacterId;
    final targetRevision = widget.controller.dataRevision;
    ImageGenerationTask? task = retryTask;
    var receivedGeneratedImage = false;
    try {
      if (!config.enabled) {
        throw const ImageGenerationException(
          code: 'disabled',
          stage: 'configuration',
          message: '请先在“设置 → AI 接口 → 生图接口配置”中启用生图服务。',
        );
      }
      if (task == null) {
        task = await store.createTask(
          prompt: prompt,
          protocol: config.protocol.storageName,
          model: config.model,
          messageId: userMessageId,
        );
      } else {
        task = await store.retry(task.id);
      }
      await store.markGenerating(
        task.id,
        protocol: config.resolvedProtocol.storageName,
        model: config.model,
      );
      final cancellation = ImageGenerationCancellationToken();
      _imageGenerationCancellations[task.id] = cancellation;
      final needsApiKey = config.resolvedProtocol.requiresApiKey;
      final apiKey = await _secretStore.readImageGenerationKey();
      if (needsApiKey && apiKey.trim().isEmpty) {
        throw const ImageGenerationException(
          code: 'missing_api_key',
          stage: 'configuration',
          message: '生图 API Key 为空，请先完成接口配置。',
        );
      }
      final result = await _imageGenerationService.generate(
        config: config,
        apiKey: apiKey,
        prompt: prompt,
        cancellationToken: cancellation,
      );
      receivedGeneratedImage = true;
      final completed = await store.complete(
        task.id,
        bytes: result.bytes,
        mimeType: result.mimeType,
        protocol: result.protocol.storageName,
        model: result.model,
      );
      final thumbnail = await (widget.imageThumbnailer == null
          ? _createImageThumbnail(result.bytes)
          : widget.imageThumbnailer!(result.bytes));
      final thumbnailKey = thumbnail == null
          ? null
          : await AttachmentThumbnailStore.write(thumbnail);
      await _appendGeneratedImageWhenSafe(
        prompt: prompt,
        taskId: completed.id,
        attachment: ChatAttachment(
          name:
              'generated_${completed.id}.${_extensionForImageMime(result.mimeType)}',
          mimeType: result.mimeType,
          size: result.bytes.length,
          bytes: result.bytes,
          thumbnailBytes: thumbnail,
          thumbnailKey: thumbnailKey,
          generatedImageTaskId: completed.id,
        ),
        characterId: targetCharacterId,
        revision: targetRevision,
      );
    } on Object catch (error, stackTrace) {
      RuntimeLog.instance.error('ImageGeneration', error, stackTrace);
      final message = _imageGenerationErrorText(error);
      if (task != null && store.taskById(task.id)?.isActive == true) {
        await store.fail(
          task.id,
          message,
          outcomeUnknown:
              receivedGeneratedImage ||
              error is ImageGenerationException && error.outcomeUnknown,
        );
      }
      await _appendImageNoticeWhenSafe(
        task == null ? '图片生成未开始：$message' : '图片生成失败：$message',
        characterId: targetCharacterId,
        revision: targetRevision,
      );
    } finally {
      if (task != null) _imageGenerationCancellations.remove(task.id);
    }
  }

  Future<void> _appendGeneratedImageWhenSafe({
    required String prompt,
    required String taskId,
    required ChatAttachment attachment,
    required String characterId,
    required int revision,
  }) async {
    // The dialogue streamer owns the last assistant message. Insert the image
    // only after it has finished so an early image response cannot steal its
    // text deltas or attachments.
    while (mounted && _isReplying) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    if (!_conversationIsCurrent(characterId, revision)) return;
    widget.controller.addAssistantMessage(
      '图片已生成：${imageGenerationPromptCaption(prompt)}',
      attachments: [attachment],
    );
    await _imageGenerationStore.linkMessage(
      taskId,
      widget.controller.messages.last.id,
    );
    if (mounted) _scrollToBottom();
  }

  Future<void> _appendImageNoticeWhenSafe(
    String message, {
    required String characterId,
    required int revision,
  }) async {
    while (mounted && _isReplying) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    if (!_conversationIsCurrent(characterId, revision)) return;
    widget.controller.addAssistantMessage(message);
    if (mounted) _scrollToBottom();
  }

  String _extensionForImageMime(String mimeType) => switch (mimeType) {
    'image/jpeg' => 'jpg',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    'image/avif' => 'avif',
    _ => 'png',
  };

  String _imageGenerationErrorText(Object error) =>
      error is ImageGenerationException ? error.message : '图片生成失败，请打开生图管理查看记录。';

  Widget _buildVirtualPhoneCallPage(BuildContext context) {
    final wallpaper = widget.controller.virtualPhoneWallpapers.selected;
    return RealtimeCallPage(
      controller: _calls,
      language: widget.controller.interfaceLanguage,
      wallpaper: wallpaper.filePath != null
          ? Image(
              image: virtualPhoneWallpaperFileImage(wallpaper.filePath!),
              fit: BoxFit.cover,
            )
          : Image.asset(
              wallpaper.assetPath ?? 'assets/images/virtual_phone/bg1.png',
              fit: BoxFit.cover,
            ),
      onBack: () => Navigator.of(context).maybePop(),
      onOpenMessages: (contactId) {
        if (contactId.startsWith('primary:')) {
          Navigator.of(context, rootNavigator: true).pop();
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => NpcMessagesPage(
              controller: widget.controller,
              initialContactId: contactId,
            ),
          ),
        );
      },
      onOpenSettings: () => _openVoiceCallSettings(context),
    );
  }

  Future<void> _startMainVoiceCall() async {
    if (!_calls.contacts.any(
          (c) => c.id == 'primary:${widget.controller.activeCharacterId}',
        ) ||
        _awaitingWake ||
        _isReplying ||
        widget.controller.continuousAsmr) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _mainVoiceVisible = true);
    try {
      await _calls.startCall('primary:${widget.controller.activeCharacterId}');
    } catch (_) {
      if (mounted) {
        final language = widget.controller.interfaceLanguage;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              language.text(
                '无法开始语音通话，请检查语音设置后重试。',
                'Unable to start voice chat. Check voice settings and retry.',
                '音声会話を開始できません。音声設定を確認してください。',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _openVoiceCallSettings(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (callContext) => AnimatedBuilder(
            animation: widget.controller,
            builder: (_, _) => RealtimeCallSettingsPage(
              liquidGlass: widget.controller.liquidGlassChatUi,
              onOpenVoiceSettings: () => Navigator.of(callContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(
                    controller: widget.controller,
                    initialSection: SettingsSection.audio,
                    onMenuPressed: () => Navigator.of(callContext).maybePop(),
                  ),
                ),
              ),
              ttsProvider: widget.controller.ttsProvider,
            ),
          ),
        ),
      );

  Widget _buildVirtualPhoneImagePage(BuildContext context) =>
      ImageGenerationManagerPage(
        store: _imageGenerationStore,
        language: widget.controller.interfaceLanguage,
        liquidGlass: widget.controller.liquidGlassChatUi,
        onRetry: (task) => _startImageGeneration(
          task.prompt,
          userMessageId: task.messageId,
          retryTask: task,
        ),
      );

  Widget _buildVirtualPhoneMotionPage(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => StatefulBuilder(
        builder: (context, refresh) {
          final language = widget.controller.interfaceLanguage;
          if (!_usesProtectedSpine || !_appearance.animated) {
            return _virtualPhoneDetailPage(
              context,
              title: language.text('组合动作', 'Motions', '組み合わせ動作'),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    language.text(
                      '当前角色或服装暂未提供可播放的动作资源。',
                      'No animation resources are available for this character or outfit yet.',
                      '現在のキャラクター・衣装には再生できる動作リソースがありません。',
                    ),
                  ),
                ),
              ),
            );
          }
          return _MotionPickerPage(
            liquidGlass: widget.controller.liquidGlassChatUi,
            language: language,
            recipes: _motionRecipes.where(_canPlayRecipe).toList(),
            postureControls: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => refresh(() {
                    _postureState.manual = false;
                  }),
                  child: Text(language.text('自动姿态', 'Auto posture', '姿勢を自動選択')),
                ),
                if (!_appearance.isStanding)
                  TextButton(
                    onPressed: () => refresh(
                      () => _selectPosture('sitting_normal', byUser: true),
                    ),
                    child: Text(language.text('自然坐姿', 'Sit normally', '通常座り')),
                  ),
                if (_crossLeggedGroup != null)
                  TextButton(
                    onPressed: () => refresh(
                      () => _selectPosture('sitting_agura', byUser: true),
                    ),
                    child: Text(
                      language.text('盘腿坐', 'Sit cross-legged', 'あぐら'),
                    ),
                  ),
              ],
            ),
            onSelected: (recipe) {
              _clearPerformanceQueue();
              _playRecipeStage(recipe, 0);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    language.text(
                      '正在播放：${recipe.name}',
                      'Playing: ${recipe.name}',
                      '再生中：${recipe.name}',
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildVirtualPhoneAppearancePage(BuildContext context) {
    if (!_usesProtectedSpine) {
      return _virtualPhoneDetailPage(
        context,
        title: widget.controller.interfaceLanguage.text(
          '服装切换',
          'Outfits',
          '衣装切り替え',
        ),
        body: Center(
          child: Text(
            widget.controller.interfaceLanguage.text(
              '当前角色的服装资源尚未提供',
              'Outfits are not available for this character yet',
              '現在のキャラクターの衣装はまだ利用できません',
            ),
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => AppearancePickerPage(
        embedded: true,
        appearances: characterAppearances,
        selectedId: _appearance.id,
        language: widget.controller.interfaceLanguage,
        liquidGlass: widget.controller.liquidGlassChatUi,
        previewBuilder: (appearance) => _ProtectedAppearancePreview(
          appearance: appearance,
          fit: BoxFit.contain,
          alignment: Alignment.center,
        ),
        onTextureChanged: () {
          if (mounted) _handleControllerChange(forceAppearanceReload: true);
        },
        onSelected: (appearance) {
          final previous = _appearance;
          widget.controller.setCharacterAppearance(appearance.id);
          if (previous.id != appearance.id && widget.controller.aiEnabled) {
            _pendingOutfitReaction =
                '应用事件：莱莎刚从“${previous.label}”切换为“${appearance.label}”。当前样式：${appearance.promptDescription}。请先用简短旁白描写换装后的神态，再以莱莎口吻回应一两句，遵守当前语言、译文及演出格式。不描述换衣过程，不代写用户评价，不编造未提供的服装细节。';
            _scheduleOutfitReaction();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final usesLiquidGlass = widget.controller.liquidGlassChatUi;
    final mediaQuery = MediaQuery.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, viewportConstraints) {
          // A resized Android floating window is not a keyboard inset.
          final bottomSafeInset = mediaQuery.viewPadding.bottom;
          final liquidContentHeight = max(
            0.0,
            viewportConstraints.maxHeight -
                mediaQuery.viewPadding.top -
                bottomSafeInset,
          );
          final keyboardInset = max(
            0.0,
            mediaQuery.viewInsets.bottom - bottomSafeInset,
          );
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: viewportConstraints.maxHeight,
                child:
                    widget.sceneBackground ??
                    (_usesProtectedSpine
                        ? _SceneBackground(
                            sceneTime: widget.controller.sceneTime,
                            stageId: widget.controller.selectedStageId,
                            frameRate: widget.controller.frameRate,
                          )
                        : const ColoredBox(color: Color(0xFF15191B))),
              ),
              Positioned(
                top: mediaQuery.viewPadding.top,
                left: 0,
                right: 0,
                height: liquidContentHeight,
                child: LayoutBuilder(
                  builder: (context, constraints) => _buildGlassChat(
                    constraints,
                    isWide,
                    keyboardInset,
                    liquidGlass: usesLiquidGlass,
                  ),
                ),
              ),
              if (_usesProtectedSpine && _appearance.animated && !_spineReady)
                Positioned.fill(
                  child: FutureBuilder<ProtectedCharacterAssetBundle>(
                    future: _appearanceBundleFuture,
                    builder: (context, snapshot) => snapshot.hasError
                        ? const SizedBox.shrink()
                        : IgnorePointer(
                            child: Center(
                              child: RyzaLoadingPanel(
                                language: widget.controller.interfaceLanguage,
                              ),
                            ),
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGlassChat(
    BoxConstraints constraints,
    bool isWide,
    double keyboardInset, {
    required bool liquidGlass,
  }) {
    final viewport = constraints.biggest;
    final viewportChanged =
        _lastChatViewport != null && _lastChatViewport != viewport;
    _lastChatViewport = viewport;
    final panelFraction =
        _lockedPanelFraction ??
        _manualPanelFraction ??
        (widget.controller.chatBubbleStyle
            ? .65
            : _automaticPanelFraction(
                constraints.maxWidth,
                constraints.maxHeight,
                isWide,
              ));
    final showVoicePanel =
        _mainVoiceVisible ||
        _calls.active ||
        _calls.snapshot.phase == CallUiPhase.incoming;
    final panelBounds = conversationPanelBounds(
      viewport: viewport,
      keyboardInset: keyboardInset,
      fraction: showVoicePanel
          ? max(panelFraction, 350 / max(1.0, viewport.height))
          : widget.controller.splitNarrationComposer
          ? max(panelFraction, 290 / max(1.0, viewport.height))
          : panelFraction,
      fullscreen: _conversationFullscreen,
      edgeToEdge: widget.controller.chatBubbleStyle,
    );
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Column(
          children: [
            if (!widget.hideUi) const SizedBox(height: 60),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: _buildCharacter(),
              ),
            ),
          ],
        ),
        if (!widget.hideUi)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              language: widget.controller.interfaceLanguage,
              liquidGlass: liquidGlass,
              sceneTime: widget.controller.sceneTime,
              showSceneTime: _usesProtectedSpine,
              onSceneChanged: widget.controller.setSceneTime,
              onMenuPressed: widget.onMenuPressed,
              phoneButton: VirtualPhoneLauncher(
                language: widget.controller.interfaceLanguage,
                languageBuilder: () => widget.controller.interfaceLanguage,
                liquidGlass: liquidGlass,
                wallpapers: widget.controller.virtualPhoneWallpapers,
                liquidGlassBuilder: () => widget.controller.liquidGlassChatUi,
                homeInfo: _virtualPhoneHomeInfo(),
                updates: widget.controller,
                homeInfoBuilder: _virtualPhoneHomeInfo,
                statusInfo: _virtualPhoneStatusInfo(),
                statusInfoBuilder: _virtualPhoneStatusInfo,
                imageGenerationUpdates: _imageGenerationStore,
                imageGenerationActiveBuilder: () =>
                    _imageGenerationStore.activeCount > 0,
                imageGenerationUnreadBuilder: () =>
                    _imageGenerationStore.hasUnseenCompleted,
                pageManagedBackApps: const {
                  VirtualPhoneApp.pcAgent,
                  VirtualPhoneApp.phone,
                  VirtualPhoneApp.imageGeneration,
                },
                fullBleedApps: <VirtualPhoneApp>{
                  VirtualPhoneApp.phone,
                  VirtualPhoneApp.shop,
                  VirtualPhoneApp.pcAgent,
                  VirtualPhoneApp.messages,
                  VirtualPhoneApp.worldMap,
                  VirtualPhoneApp.alchemy,
                  VirtualPhoneApp.missions,
                  VirtualPhoneApp.alarms,
                  VirtualPhoneApp.settings,
                  VirtualPhoneApp.runtimeLogs,
                  VirtualPhoneApp.wallpaper,
                  VirtualPhoneApp.imageGeneration,
                },
                pages: <VirtualPhoneApp, VirtualPhonePageBuilder>{
                  if (AppPlatformCapabilities.supportsRealtimeCalls)
                    VirtualPhoneApp.phone: _buildVirtualPhoneCallPage,
                  VirtualPhoneApp.status: _buildVirtualPhoneStatusPage,
                  VirtualPhoneApp.messages: (_) =>
                      NpcMessagesPage(controller: widget.controller),
                  VirtualPhoneApp.outfit: _buildVirtualPhoneAppearancePage,
                  VirtualPhoneApp.motion: _buildVirtualPhoneMotionPage,
                  VirtualPhoneApp.imageGeneration: _buildVirtualPhoneImagePage,
                  VirtualPhoneApp.wallpaper: (_) => VirtualPhoneWallpaperPage(
                    store: widget.controller.virtualPhoneWallpapers,
                    language: widget.controller.interfaceLanguage,
                  ),
                  VirtualPhoneApp.shop: (_) =>
                      ShopScreen(controller: widget.controller, embedded: true),
                  if (widget.relayService != null)
                    VirtualPhoneApp.pcAgent: (_) => RelayChatScreen(
                      service: widget.relayService!,
                      embedded: true,
                    ),
                  VirtualPhoneApp.worldMap: (phoneContext) => WorldMapScreen(
                    controller: widget.controller,
                    onMenuPressed: () {},
                    onClose: () => VirtualPhoneScope.of(phoneContext).goHome(),
                  ),
                  VirtualPhoneApp.alchemy: (_) => AlchemyScreen(
                    controller: widget.controller,
                    embedded: true,
                  ),
                  VirtualPhoneApp.missions: (_) => MissionScreen(
                    controller: widget.controller,
                    embedded: true,
                  ),
                  if (AppPlatformCapabilities.supportsVoiceAlarms)
                    VirtualPhoneApp.alarms: (_) => AlarmScreen(
                      controller: widget.controller,
                      onMenuPressed: () {},
                      embedded: true,
                    ),
                  VirtualPhoneApp.settings: (_) => SettingsScreen(
                    controller: widget.controller,
                    relayService: widget.relayService,
                    updateRuntime: widget.updateRuntime,
                    backHandledByShell: false,
                    onMenuPressed: () {},
                    embedded: true,
                  ),
                  VirtualPhoneApp.runtimeLogs: (_) => RuntimeLogScreen(
                    language: widget.controller.interfaceLanguage,
                    liquidGlass: liquidGlass,
                    onMenuPressed: () {},
                    embedded: true,
                  ),
                  VirtualPhoneApp.saves: _buildVirtualPhoneSavesPage,
                },
                onShopPressed: widget.onShopPressed,
                onSavesPressed: () =>
                    showLocalSaveDialog(context, widget.controller),
              ),
            ),
          ),
        if (!widget.hideUi)
          AnimatedPositioned(
            key: const ValueKey('chat-conversation-panel'),
            duration: viewportChanged
                ? Duration.zero
                : const Duration(milliseconds: 480),
            curve: Curves.easeOutCubic,
            left: panelBounds.left,
            top: panelBounds.top,
            width: panelBounds.width,
            height: panelBounds.height,
            child: _LiquidGlassConversation(
              language: widget.controller.interfaceLanguage,
              bubbleStyle: widget.controller.chatBubbleStyle,
              panelFraction: panelBounds.height / max(1.0, viewport.height),
              onBubbleMenu: _showBubbleMessageMenu,
              onCancelCollection: () => setState(() {
                _selectingCollection = false;
                _collectionSelection.clear();
              }),
              characterProfile: _activeCharacterProfile,
              liquidGlass: liquidGlass,
              translationOnly:
                  widget.controller.translationOnly &&
                  widget.controller.translationLanguage.name != 'none',
              messages: widget.controller.messages,
              latestReplyMessageId: _latestReplyMessageId,
              isReplying: _isReplying,
              onWakeCharacter: _awaitingWake ? _wakeCharacter : null,
              waking: _waking,
              scrollController: _scrollController,
              inputController: _inputController,
              narrationController: _narrationInputController,
              bottomNarrationController: _narrationBottomInputController,
              splitNarration: widget.controller.splitNarrationComposer,
              onToggleNarration: () {
                widget.controller.setSplitNarrationComposer(
                  !widget.controller.splitNarrationComposer,
                );
              },
              showMicrophone:
                  widget.controller.showMicrophoneButton &&
                  _calls.contacts.any(
                    (c) =>
                        c.id ==
                        'primary:${widget.controller.activeCharacterId}',
                  ),
              onStartVoiceCall:
                  !widget.controller.continuousAsmr && !_isReplying
                  ? _startMainVoiceCall
                  : null,
              voiceControls: showVoicePanel
                  ? MainChatVoicePanel(
                      controller: _calls,
                      language: widget.controller.interfaceLanguage,
                      onClose: () => setState(() => _mainVoiceVisible = false),
                      onOpenSettings: () => _openVoiceCallSettings(context),
                    )
                  : null,
              unlockInputWhileReplying:
                  widget.controller.unlockInputWhileReplying,
              attachments: _pendingAttachments,
              onTakePhoto: _takePhoto,
              onPickImage: () => _pickAttachments(imagesOnly: true),
              onPickFile: () => _pickAttachments(imagesOnly: false),
              onRemoveAttachment: (attachment) {
                setState(() => _pendingAttachments.remove(attachment));
              },
              onSubmitted: (_) => _sendMessage(),
              onSend: _sendMessage,
              onCancel: _cancelReply,
              expanded: false,
              onToggleExpanded: _openFullscreenComposer,
              canUndo:
                  !_awaitingWake &&
                  !_calls.active &&
                  widget.controller.messages.any((message) => message.isUser),
              canReplay:
                  !_awaitingWake &&
                  !_calls.active &&
                  _lastSpeech.isNotEmpty &&
                  !_isReplying,
              canContinue:
                  !_awaitingWake &&
                  !_calls.active &&
                  widget.controller.messages.any(
                    (message) => !message.isUser,
                  ) &&
                  !_isReplying,
              isContinuing: _isContinuing,
              isSuggestingReply: _isSuggestingReply,
              suggestionController: widget.controller,
              activeAssistantSegmentIndex: _activeAssistantSegmentIndex,
              activeSegmentDisplayDuration: _activeSegmentDisplayDuration,
              latestAssistantMessageKey: _latestAssistantMessageKey,
              showScrollToBottomIndicator: _showScrollToBottomIndicator,
              onScrollToBottom: _scrollToBottom,
              onSuggestReply: _suggestUserReply,
              onUndo: _undoLastMessage,
              onReplay: _replayLastSpeech,
              onPlaySpeech: _playMessageSpeech,
              speechProgress: VoicePlaybackProgress(player: _audioPlayer),
              onRegenerateSpeech: _regenerateLastSpeech,
              regeneratingSpeech: _regeneratingSpeech,
              selectingCollection: _selectingCollection,
              savingCollection: _savingCollection,
              collectionSelection: _collectionSelection,
              availableCollectionVoices: _availableCollectionVoices,
              onToggleCollection: _toggleCollection,
              onSelectCollection: (key, type, selected) => setState(() {
                final choices = _collectionSelection.putIfAbsent(
                  key,
                  () => <String>{},
                );
                if (selected) {
                  choices.add(type);
                } else {
                  choices.remove(type);
                }
              }),
              onContinue: _continueConversation,
              showFullscreenButton:
                  _conversationFullscreen || panelFraction >= 0.675,
              conversationFullscreen: _conversationFullscreen,
              onToggleFullscreen: () {
                setState(() {
                  _conversationFullscreen = !_conversationFullscreen;
                  if (_conversationFullscreen) _manualPanelFraction = 0.68;
                });
                widget.onFullscreenChanged?.call(_conversationFullscreen);
              },
              onDragUpdate: (delta) {
                if (_conversationFullscreen || _lockedPanelFraction != null) {
                  return;
                }
                setState(() {
                  _manualPanelFraction =
                      (panelFraction - delta / max(1.0, constraints.maxHeight))
                          .clamp(0.22, 0.68);
                });
              },
              panelLocked: _lockedPanelFraction != null,
              onTogglePanelLock: () => setState(() {
                if (_lockedPanelFraction == null) {
                  _lockedPanelFraction = panelFraction;
                } else {
                  _manualPanelFraction = _lockedPanelFraction;
                  _lockedPanelFraction = null;
                }
              }),
            ),
          ),
      ],
    );
  }

  double? _initialPanelFraction() {
    if (_observedBubbleStyle) return .65;
    final last = widget.controller.messages.lastOrNull;
    // In the compact startup panel the playback controls cover the button.
    return last != null && !identical(last, chatMessageForDisplay(last))
        ? null
        : .22;
  }

  double _automaticPanelFraction(
    double viewportWidth,
    double viewportHeight,
    bool isWide,
  ) {
    final original = widget.controller.messages.lastOrNull;
    final latest = original == null ? null : chatMessageForDisplay(original);
    if (!identical(original, latest)) return .55;
    final text = latest == null
        ? ''
        : (latest.isUser ? latest.text : _glassMessageText(latest));
    final segmentCount = latest == null || latest.isUser
        ? 1
        : parseAssistantSegments(
                latest.displayText,
                defaultPrimaryCharacterId: widget.controller.activeCharacterId,
              )
              .where(
                (segment) => displayTextForAssistantSegment(segment).isNotEmpty,
              )
              .length;
    return conversationPanelFractionForText(
      text: text,
      viewportWidth: viewportWidth,
      viewportHeight: viewportHeight,
      isWide: isWide,
      segmentCount: max(1, segmentCount),
      hasAttachments: latest?.attachments.isNotEmpty == true,
      hasImageAttachments:
          latest?.attachments.any((attachment) => attachment.isImage) == true,
      isReplying: false,
    );
  }

  Widget _buildProtectedCharacter() {
    final spineController = _spineController;
    if (spineController == null) return const SizedBox.shrink();
    return FutureBuilder<ProtectedCharacterAssetBundle>(
      key: ObjectKey(_appearanceBundleFuture),
      future: _appearanceBundleFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && identical(spineController, _spineController)) {
              widget.onCharacterLoadFailed?.call();
            }
          });
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    '服装资源读取失败\n请重新选择皮肤并查看运行日志',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          );
        }
        final bundle = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
        if (bundle == null) {
          return const SizedBox.shrink();
        }
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            CharacterSpineView(
              atlas: _appearance.atlasAsset,
              skeleton: _appearance.skeletonAsset,
              controller: spineController,
              bundle: bundle,
              onLoadFailed: widget.onCharacterLoadFailed,
              key: ValueKey(spineController),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStaticPortrait() {
    final profile = _activeCharacterProfile;
    return Center(
      child: Image.asset(
        profile.staticPortraitAsset,
        key: ValueKey('portrait-${profile.id}'),
        fit: BoxFit.contain,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.high,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if ((wasSynchronouslyLoaded || frame != null) &&
              !_staticPortraitReady) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted ||
                  _activeCharacterId != profile.id ||
                  _staticPortraitReady) {
                return;
              }
              _staticPortraitReady = true;
              widget.onCharacterReady?.call();
            });
          }
          return child;
        },
        errorBuilder: (context, error, stackTrace) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _activeCharacterId == profile.id) {
              widget.onCharacterLoadFailed?.call();
            }
          });
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildCharacter() {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (_usesProtectedSpine)
          CharacterCamera(
            keepSceneProportions: true,
            onTap: _reactToTap,
            onCharacterDragStart: !_awaitingWake && _appearance.animated
                ? _beginFacePull
                : null,
            onCharacterDragUpdate: !_awaitingWake && _appearance.animated
                ? _updateFacePull
                : null,
            onCharacterDragEnd: _endFacePull,
            onCharacterTouchStart: !_awaitingWake && _appearance.animated
                ? _beginTouchPhysics
                : null,
            onCharacterTouchMove: !_awaitingWake && _appearance.animated
                ? _moveTouchPhysics
                : null,
            onCharacterTouchEnd: _endTouchPhysics,
            onGazeChanged:
                !_awaitingWake && widget.controller.gazeTrackingEnabled
                ? _updateGaze
                : null,
            onGazeEnd: !_awaitingWake && widget.controller.gazeTrackingEnabled
                ? _endGaze
                : null,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                if (_appearance.animated && !_appearance.isStanding)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Transform.translate(
                        offset: const Offset(0, -204),
                        child: SpineWidget.fromAsset(
                          'assets/spine/objects/obj_001/obj_001.atlas',
                          'assets/spine/objects/obj_001/obj_001.skel',
                          _seatObjectController,
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                if (_appearance.animated)
                  _buildProtectedCharacter()
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 28, 12, 0),
                    child: _ProtectedAppearancePreview(
                      appearance: _appearance,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
              ],
            ),
          )
        else
          _buildStaticPortrait(),
        if (!widget.hideUi)
          Positioned(
            right: 12,
            top: 10,
            child: _TtsVoiceModeMenu(
              liquidGlass: widget.controller.liquidGlassChatUi,
              currentMode: widget.controller.ttsVoiceMode,
              onModeSelected: _selectTtsVoiceMode,
              onContinuousAsmr: _openContinuousAsmr,
            ),
          ),
        if (!widget.hideUi && _usesProtectedSpine && !_appearance.animated)
          Positioned(
            right: 16,
            bottom: 10,
            child: _StaticAppearanceLabel(
              liquidGlass: widget.controller.liquidGlassChatUi,
            ),
          ),
      ],
    );
  }

  void _selectTtsVoiceMode(TtsVoiceMode mode) {
    if (!widget.controller.setTtsVoiceMode(mode)) {
      final idName = switch (mode) {
        TtsVoiceMode.normal => '普通 Voice model ID',
        TtsVoiceMode.asmr => 'ASMR 模式 Voice model ID',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.ttsProvider == TtsProvider.mimo
                ? '请先完成 MiMo TTS 的参考音频或音色设置'
                : '请先在 ${widget.controller.ttsProvider.label} 设置中填写$idName',
          ),
        ),
      );
    }
  }
}

class _SceneBackground extends StatefulWidget {
  const _SceneBackground({
    required this.sceneTime,
    required this.stageId,
    required this.frameRate,
  });

  final SceneTime sceneTime;
  final String stageId;
  final AdaptiveFrameRateController frameRate;

  @override
  State<_SceneBackground> createState() => _SceneBackgroundState();
}

class _SceneBackgroundState extends State<_SceneBackground> {
  late String _activeSceneId;
  String? _incomingSceneId;
  bool _incomingVisible = false;

  String get _targetSceneId =>
      StageEnvironmentCatalog.sceneAssetIdFor(widget.stageId, widget.sceneTime);

  @override
  void initState() {
    super.initState();
    _activeSceneId = _targetSceneId;
  }

  @override
  void didUpdateWidget(covariant _SceneBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _targetSceneId;
    if (target == _activeSceneId) {
      _incomingSceneId = null;
      _incomingVisible = false;
    } else if (target != _incomingSceneId) {
      _incomingSceneId = target;
      _incomingVisible = false;
    }
  }

  void _showIncoming(String sceneId) {
    if (!mounted || sceneId != _incomingSceneId) return;
    setState(() => _incomingVisible = true);
  }

  void _finishTransition() {
    final incoming = _incomingSceneId;
    if (!mounted || incoming == null || !_incomingVisible) return;
    setState(() {
      _activeSceneId = incoming;
      _incomingSceneId = null;
      _incomingVisible = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final overlay = switch (widget.sceneTime) {
      SceneTime.morning => const Color(0x1AFFD28A),
      SceneTime.afternoon => const Color(0x0AFFFFFF),
      SceneTime.evening => const Color(0x33B75B3D),
      SceneTime.night => const Color(0x66312D55),
    };

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/images/talk_background.png', fit: BoxFit.cover),
        AnimatedOpacity(
          key: ValueKey('scene-$_activeSceneId'),
          opacity: 1,
          duration: const Duration(milliseconds: 280),
          child: _SceneSpineLayer(
            sceneId: _activeSceneId,
            frameRate: widget.frameRate,
          ),
        ),
        if (_incomingSceneId case final incoming?)
          AnimatedOpacity(
            key: ValueKey('scene-$incoming'),
            opacity: _incomingVisible ? 1 : 0,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            onEnd: _finishTransition,
            child: _SceneSpineLayer(
              sceneId: incoming,
              frameRate: widget.frameRate,
              onReady: () => _showIncoming(incoming),
            ),
          ),
        ColoredBox(color: overlay),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black.withValues(alpha: 0.04), Colors.black26],
              stops: const [0.45, 1],
            ),
          ),
        ),
      ],
    );
  }
}

class _SceneSpineLayer extends StatefulWidget {
  const _SceneSpineLayer({
    required this.sceneId,
    required this.frameRate,
    this.onReady,
  });

  final String sceneId;
  final AdaptiveFrameRateController frameRate;
  final VoidCallback? onReady;

  @override
  State<_SceneSpineLayer> createState() => _SceneSpineLayerState();
}

class _SceneSpineLayerState extends State<_SceneSpineLayer> {
  late final SpineWidgetController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SpineWidgetController(
      targetFramesPerSecond: widget.frameRate.effectiveFramesPerSecond,
      onInitialized: (_) {
        if (!mounted) return;
        widget.onReady?.call();
      },
    );
    widget.frameRate.addListener(_syncFrameRate);
  }

  @override
  void didUpdateWidget(covariant _SceneSpineLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frameRate == widget.frameRate) return;
    oldWidget.frameRate.removeListener(_syncFrameRate);
    widget.frameRate.addListener(_syncFrameRate);
    _syncFrameRate();
  }

  void _syncFrameRate() {
    _controller.targetFramesPerSecond =
        widget.frameRate.effectiveFramesPerSecond;
  }

  @override
  void dispose() {
    widget.frameRate.removeListener(_syncFrameRate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final root = 'assets/scenes_runtime';
    return IgnorePointer(
      child: Transform.scale(
        scale: 1.28,
        alignment: Alignment.topCenter,
        child: SpineWidget.fromAsset(
          '$root/${widget.sceneId}.atlas',
          '$root/${widget.sceneId}.skel',
          _controller,
          key: ValueKey(widget.sceneId),
          fit: BoxFit.cover,
          boundsProvider: const SceneBackdropBounds(),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.language,
    required this.liquidGlass,
    required this.sceneTime,
    required this.showSceneTime,
    required this.onSceneChanged,
    required this.onMenuPressed,
    required this.phoneButton,
  });

  final AppLanguage language;
  final bool liquidGlass;
  final SceneTime sceneTime;
  final bool showSceneTime;
  final ValueChanged<SceneTime> onSceneChanged;
  final VoidCallback onMenuPressed;
  final Widget phoneButton;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: .16),
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Row(
          children: [
            const SizedBox(width: 8),
            const Spacer(),
            if (showSceneTime) ...[
              _SceneTimeMenu(
                liquidGlass: liquidGlass,
                language: language,
                sceneTime: sceneTime,
                onSceneChanged: onSceneChanged,
              ),
              const SizedBox(width: 8),
            ],
            phoneButton,
          ],
        ),
      ),
    );
  }
}

class _TtsVoiceModeMenu extends StatefulWidget {
  const _TtsVoiceModeMenu({
    required this.liquidGlass,
    required this.currentMode,
    required this.onModeSelected,
    required this.onContinuousAsmr,
  });

  final bool liquidGlass;
  final TtsVoiceMode currentMode;
  final ValueChanged<TtsVoiceMode> onModeSelected;
  final VoidCallback onContinuousAsmr;

  @override
  State<_TtsVoiceModeMenu> createState() => _TtsVoiceModeMenuState();
}

class _TtsVoiceModeMenuState extends State<_TtsVoiceModeMenu> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey<_FadeSlideOverlayState> _overlayKey = GlobalKey();
  OverlayEntry? _overlayEntry;

  bool get _expanded => _overlayEntry != null;

  IconData _iconForMode(TtsVoiceMode mode) => switch (mode) {
    TtsVoiceMode.normal => Icons.volume_up_rounded,
    TtsVoiceMode.asmr => Icons.headphones_rounded,
  };

  void _select(TtsVoiceMode mode) {
    _closeMenu();
    widget.onModeSelected(mode);
  }

  void _toggleMenu() {
    if (_expanded) {
      _closeMenu();
      return;
    }
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) => _FadeSlideOverlay(
        key: _overlayKey,
        link: _layerLink,
        targetAnchor: Alignment.topLeft,
        followerAnchor: Alignment.topRight,
        offset: const Offset(-8, 0),
        beginOffset: const Offset(0.08, 0),
        onCloseRequested: _closeMenu,
        onClosed: _removeOverlay,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (
              var index = 0;
              index < TtsVoiceMode.values.length;
              index++
            ) ...[
              if (index > 0) const SizedBox(height: 6),
              _VoiceModeOptionPill(
                liquidGlass: widget.liquidGlass,
                icon: _iconForMode(TtsVoiceMode.values[index]),
                label: TtsVoiceMode.values[index].label,
                selected: TtsVoiceMode.values[index] == widget.currentMode,
                onPressed: () => _select(TtsVoiceMode.values[index]),
                onLongPress: TtsVoiceMode.values[index] == TtsVoiceMode.asmr
                    ? () {
                        _removeOverlay();
                        // Commit the visible mode first, then enter the
                        // dedicated continuous ASMR page.
                        widget.onModeSelected(TtsVoiceMode.asmr);
                        widget.onContinuousAsmr();
                      }
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
    overlay.insert(_overlayEntry!);
    setState(() {});
  }

  void _closeMenu() {
    final overlayState = _overlayKey.currentState;
    if (overlayState != null) {
      unawaited(overlayState.close());
      return;
    }
    _removeOverlay();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GlassIconButton(
        liquidGlass: widget.liquidGlass,
        size: 48,
        icon: _expanded
            ? Icons.close_rounded
            : _iconForMode(widget.currentMode),
        tooltip: _expanded ? '收起语音模式' : widget.currentMode.label,
        onPressed: _toggleMenu,
      ),
    );
  }
}

class _SceneTimeMenu extends StatefulWidget {
  const _SceneTimeMenu({
    required this.liquidGlass,
    required this.language,
    required this.sceneTime,
    required this.onSceneChanged,
  });

  final bool liquidGlass;
  final AppLanguage language;
  final SceneTime sceneTime;
  final ValueChanged<SceneTime> onSceneChanged;

  @override
  State<_SceneTimeMenu> createState() => _SceneTimeMenuState();
}

class _SceneTimeMenuState extends State<_SceneTimeMenu> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey<_FadeSlideOverlayState> _overlayKey = GlobalKey();
  OverlayEntry? _overlayEntry;

  bool get _expanded => _overlayEntry != null;

  void _select(SceneTime value) {
    _closeMenu();
    widget.onSceneChanged(value);
  }

  void _toggleMenu() {
    if (_expanded) {
      _closeMenu();
      return;
    }
    final reversedTimes = SceneTime.values.reversed.toList(growable: false);
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) => _FadeSlideOverlay(
        key: _overlayKey,
        link: _layerLink,
        targetAnchor: Alignment.bottomRight,
        followerAnchor: Alignment.topRight,
        offset: const Offset(0, 6),
        beginOffset: const Offset(0, -0.08),
        onCloseRequested: _closeMenu,
        onClosed: _removeOverlay,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var index = 0; index < reversedTimes.length; index++) ...[
              if (index > 0) const SizedBox(height: 6),
              _TimeOptionPill(
                liquidGlass: widget.liquidGlass,
                icon: reversedTimes[index].icon,
                label: reversedTimes[index].label,
                selected: reversedTimes[index] == widget.sceneTime,
                tooltip: widget.language.text(
                  '切换到${reversedTimes[index].label}',
                  'Switch to ${reversedTimes[index].label}',
                  '「${reversedTimes[index].label}」へ切り替え',
                ),
                onPressed: () => _select(reversedTimes[index]),
              ),
            ],
          ],
        ),
      ),
    );
    overlay.insert(_overlayEntry!);
    setState(() {});
  }

  void _closeMenu() {
    final overlayState = _overlayKey.currentState;
    if (overlayState != null) {
      unawaited(overlayState.close());
      return;
    }
    _removeOverlay();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Semantics(
        button: true,
        label: widget.language.text('切换场景时间', 'Change scene time', 'シーンの時間を変更'),
        child: GlassSurface(
          liquidGlass: widget.liquidGlass,
          tone: GlassTone.dark,
          borderRadius: BorderRadius.circular(21),
          fallbackColor: Colors.black.withValues(alpha: 0.38),
          child: SizedBox(
            height: 42,
            child: InkWell(
              borderRadius: BorderRadius.circular(21),
              onTap: _toggleMenu,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _expanded ? Icons.close_rounded : widget.sceneTime.icon,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      widget.sceneTime.label,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_left_rounded
                          : Icons.arrow_drop_down,
                      color: Colors.white70,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FadeSlideOverlay extends StatefulWidget {
  const _FadeSlideOverlay({
    super.key,
    required this.link,
    required this.targetAnchor,
    required this.followerAnchor,
    required this.offset,
    required this.beginOffset,
    required this.onCloseRequested,
    required this.onClosed,
    required this.child,
  });

  final LayerLink link;
  final Alignment targetAnchor;
  final Alignment followerAnchor;
  final Offset offset;
  final Offset beginOffset;
  final VoidCallback onCloseRequested;
  final VoidCallback onClosed;
  final Widget child;

  @override
  State<_FadeSlideOverlay> createState() => _FadeSlideOverlayState();
}

class _FadeSlideOverlayState extends State<_FadeSlideOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late final Tween<Offset> _positionTween;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      reverseDuration: const Duration(milliseconds: 150),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _positionTween = Tween<Offset>(begin: widget.beginOffset, end: Offset.zero);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    });
  }

  Future<void> close() async {
    if (_closing) return;
    _closing = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _controller.reverse();
    }
    if (mounted) widget.onClosed();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: widget.onCloseRequested,
          ),
        ),
        CompositedTransformFollower(
          link: widget.link,
          showWhenUnlinked: false,
          targetAnchor: widget.targetAnchor,
          followerAnchor: widget.followerAnchor,
          offset: widget.offset,
          child: FadeTransition(
            opacity: _curve,
            child: SlideTransition(
              position: _positionTween.animate(_curve),
              child: IgnorePointer(
                ignoring: _closing,
                child: Material(
                  type: MaterialType.transparency,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimeOptionPill extends StatelessWidget {
  const _TimeOptionPill({
    required this.liquidGlass,
    required this.icon,
    required this.label,
    required this.selected,
    required this.tooltip,
    required this.onPressed,
  });

  final bool liquidGlass;
  final IconData icon;
  final String label;
  final bool selected;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassSurface(
        liquidGlass: liquidGlass,
        tone: GlassTone.dark,
        borderRadius: BorderRadius.circular(22),
        fallbackColor: selected
            ? Colors.white.withValues(alpha: 0.30)
            : Colors.black.withValues(alpha: 0.38),
        child: SizedBox(
          width: 150,
          height: 48,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onPressed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 21),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceModeOptionPill extends StatelessWidget {
  final VoidCallback? onLongPress;
  const _VoiceModeOptionPill({
    this.onLongPress,
    required this.liquidGlass,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final bool liquidGlass;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const foreground = Colors.white;
    return GlassSurface(
      liquidGlass: liquidGlass,
      tone: GlassTone.dark,
      borderRadius: BorderRadius.circular(22),
      fallbackColor: selected
          ? Colors.white.withValues(alpha: 0.30)
          : Colors.black.withValues(alpha: 0.38),
      child: SizedBox(
        width: 184,
        height: 48,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onPressed,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(icon, color: foreground, size: 21),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: foreground),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_rounded, color: foreground, size: 17),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassPickerTile extends StatelessWidget {
  const _GlassPickerTile({
    required this.liquidGlass,
    required this.title,
    required this.onTap,
    this.leading,
    this.trailing,
    this.dense = false,
  });

  final bool liquidGlass;
  final Widget title;
  final Widget? leading;
  final Widget? trailing;
  final bool dense;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: GlassContentCard(
        liquidGlass: liquidGlass,
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          dense: dense,
          leading: leading,
          title: title,
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _MotionPickerPage extends StatelessWidget {
  const _MotionPickerPage({
    required this.liquidGlass,
    required this.language,
    required this.recipes,
    required this.onSelected,
    required this.postureControls,
  });

  final bool liquidGlass;
  final AppLanguage language;
  final List<MotionRecipe> recipes;
  final ValueChanged<MotionRecipe> onSelected;
  final Widget postureControls;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Padding(
          padding: const EdgeInsets.only(left: 40),
          child: Text(
            '${language.text('组合动作', 'Motion combinations', '組み合わせ動作')} · ${recipes.length}',
          ),
        ),
      ),
      body: GlassPageSurface(
        liquidGlass: liquidGlass,
        child: Column(
          children: [
            postureControls,
            Expanded(
              child: recipes.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          language.text(
                            '当前皮肤或姿态暂无可播放的组合动作，请尝试切换为自然坐姿。',
                            'No combinations are available for this skin or posture. Try sitting normally.',
                            '現在の衣装・姿勢では再生できる組み合わせがありません。通常座りをお試しください。',
                          ),
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                      itemCount: recipes.length,
                      itemBuilder: (context, index) {
                        final recipe = recipes[index];
                        return _GlassPickerTile(
                          liquidGlass: liquidGlass,
                          dense: true,
                          leading: Icon(
                            Icons.layers_outlined,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          title: Text(
                            recipe.name.replaceFirst(RegExp(r'^\d+_'), ''),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          trailing: Icon(
                            Icons.play_arrow,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          onTap: () => onSelected(recipe),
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

class _ProtectedAppearancePreview extends StatelessWidget {
  const _ProtectedAppearancePreview({
    required this.appearance,
    required this.fit,
    required this.alignment,
  });

  final CharacterAppearance appearance;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (!appearance.hasPreview) {
      return const Center(
        child: Icon(Icons.checkroom_outlined, size: 72, color: Colors.white54),
      );
    }
    final fallback = _ProtectedAppearanceImage(
      appearance: appearance,
      fit: fit,
      alignment: alignment,
    );
    if (LocalSkinStore.instance.usesTexture(appearance.assetName)) {
      return _TextureAppearancePreview(
        appearance: appearance,
        fallback: fallback,
      );
    }
    return fallback;
  }
}

class _ProtectedAppearanceImage extends StatelessWidget {
  const _ProtectedAppearanceImage({
    required this.appearance,
    required this.fit,
    required this.alignment,
  });

  final CharacterAppearance appearance;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: ProtectedCharacterAssets.previewFor(appearance.assetName),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: fit,
            alignment: alignment,
            filterQuality: FilterQuality.high,
            gaplessPlayback: true,
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Icon(
              Icons.checkroom_outlined,
              size: 72,
              color: Colors.white54,
            ),
          );
        }
        return const Center(
          child: SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator.adaptive(strokeWidth: 2),
          ),
        );
      },
    );
  }
}

class _TextureAppearancePreview extends StatefulWidget {
  const _TextureAppearancePreview({
    required this.appearance,
    required this.fallback,
  });

  final CharacterAppearance appearance;
  final Widget fallback;

  @override
  State<_TextureAppearancePreview> createState() =>
      _TextureAppearancePreviewState();
}

class _TextureAppearancePreviewState extends State<_TextureAppearancePreview> {
  late Future<ProtectedCharacterAssetBundle> _bundleFuture;
  late SpineWidgetController _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _TextureAppearancePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appearance.assetName != widget.appearance.assetName) {
      _load();
    }
  }

  void _load() {
    _ready = false;
    _failed = false;
    _bundleFuture = ProtectedCharacterAssets.bundleFor(
      widget.appearance.assetName,
    );
    _controller = SpineWidgetController(
      targetFramesPerSecond: 30,
      onInitialized: (controller) {
        final idle = widget.appearance.idleAnimations.firstOrNull;
        if (idle != null &&
            controller.skeletonData.findAnimation(idle) != null) {
          controller.animationState.setAnimationByName(0, idle, true);
        }
      },
      onAfterUpdateWorldTransforms: (controller) {
        controller.pause();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && identical(controller, _controller)) {
            setState(() => _ready = true);
          }
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;
    return FutureBuilder<ProtectedCharacterAssetBundle>(
      future: _bundleFuture,
      builder: (context, snapshot) {
        final bundle = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
        if (snapshot.hasError) return widget.fallback;
        if (bundle == null) return widget.fallback;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (!_ready) widget.fallback,
            CharacterSpineView(
              key: ObjectKey(_controller),
              atlas: widget.appearance.atlasAsset,
              skeleton: widget.appearance.skeletonAsset,
              bundle: bundle,
              controller: _controller,
              onLoadFailed: () {
                if (mounted) setState(() => _failed = true);
              },
            ),
          ],
        );
      },
    );
  }
}

class _StaticAppearanceLabel extends StatelessWidget {
  const _StaticAppearanceLabel({required this.liquidGlass});

  final bool liquidGlass;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      liquidGlass: liquidGlass,
      tone: GlassTone.dark,
      borderRadius: BorderRadius.circular(16),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, color: Colors.white70, size: 16),
            SizedBox(width: 6),
            Text('静态服装', style: TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _RotatingIcon extends StatefulWidget {
  const _RotatingIcon(this.icon);

  final IconData icon;

  @override
  State<_RotatingIcon> createState() => _RotatingIconState();
}

class _RotatingIconState extends State<_RotatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _controller,
    child: Icon(widget.icon, size: 18),
  );
}

class _SuggestionQuotaButton extends StatefulWidget {
  const _SuggestionQuotaButton({
    required this.language,
    required this.liquidGlass,
    required this.isSuggesting,
    required this.controller,
    required this.onPressed,
  });

  final AppLanguage language;
  final bool liquidGlass;
  final bool isSuggesting;
  final AppController controller;
  final VoidCallback? onPressed;

  @override
  State<_SuggestionQuotaButton> createState() => _SuggestionQuotaButtonState();
}

class _SuggestionQuotaButtonState extends State<_SuggestionQuotaButton> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.controller.suggestionUseTimes.isNotEmpty) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final remaining = widget.controller.suggestionUsesRemaining(now: now);
    final progress = widget.controller.suggestionRefreshProgress(now: now);
    final wait = widget.controller.suggestionTimeUntilNextRefresh(now: now);
    final language = widget.language;
    final waitText = wait == Duration.zero
        ? ''
        : ' ${wait.inMinutes}:${wait.inSeconds.remainder(60).toString().padLeft(2, '0')}';
    final tooltip = remaining > 0
        ? language.text(
            '生成建议回复（剩余 $remaining 次）',
            'Suggest a reply ($remaining left)',
            '返信案を作成（残り $remaining 回）',
          )
        : language.text(
            '建议回复额度恢复倒计时$waitText',
            'Reply suggestion refreshes in$waitText',
            '返信案の回復まで$waitText',
          );
    return SizedBox(
      width: 44,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          SizedBox.square(
            dimension: 40,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 2,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: AlwaysStoppedAnimation<Color>(
                remaining == 0
                    ? Colors.amberAccent.withValues(alpha: 0.82)
                    : Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ),
          Positioned(
            left: 2,
            child: GlassIconButton(
              liquidGlass: widget.liquidGlass,
              icon: widget.isSuggesting
                  ? Icons.autorenew_rounded
                  : Icons.auto_awesome_rounded,
              iconWidget: widget.isSuggesting
                  ? const _RotatingIcon(Icons.autorenew_rounded)
                  : null,
              tooltip: tooltip,
              onPressed: remaining > 0 ? widget.onPressed : null,
              size: 36,
            ),
          ),
          Positioned(
            right: -1,
            top: -2,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: remaining == 0
                      ? const Color(0xFFD99636)
                      : const Color(0xFF59636D),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white70, width: 0),
                ),
                child: Text(
                  '$remaining',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiquidGlassConversation extends StatelessWidget {
  const _LiquidGlassConversation({
    this.onWakeCharacter,
    this.waking = false,
    required this.selectingCollection,
    required this.savingCollection,
    required this.collectionSelection,
    required this.availableCollectionVoices,
    required this.onToggleCollection,
    required this.onSelectCollection,
    required this.language,
    required this.bubbleStyle,
    required this.panelFraction,
    required this.onBubbleMenu,
    required this.onCancelCollection,
    required this.characterProfile,
    required this.liquidGlass,
    required this.translationOnly,
    required this.messages,
    required this.latestReplyMessageId,
    required this.isReplying,
    required this.scrollController,
    required this.inputController,
    required this.narrationController,
    required this.bottomNarrationController,
    required this.splitNarration,
    required this.onToggleNarration,
    required this.showMicrophone,
    required this.onStartVoiceCall,
    required this.voiceControls,
    required this.unlockInputWhileReplying,
    required this.attachments,
    required this.onTakePhoto,
    required this.onPickImage,
    required this.onPickFile,
    required this.onRemoveAttachment,
    required this.onSubmitted,
    required this.onSend,
    required this.onCancel,
    required this.expanded,
    required this.onToggleExpanded,
    required this.canUndo,
    required this.canReplay,
    required this.canContinue,
    required this.isContinuing,
    required this.isSuggestingReply,
    required this.suggestionController,
    required this.activeAssistantSegmentIndex,
    required this.activeSegmentDisplayDuration,
    required this.latestAssistantMessageKey,
    required this.showScrollToBottomIndicator,
    required this.onScrollToBottom,
    required this.onSuggestReply,
    required this.onUndo,
    required this.onReplay,
    required this.onPlaySpeech,
    required this.speechProgress,
    required this.onRegenerateSpeech,
    required this.regeneratingSpeech,
    required this.onContinue,
    required this.showFullscreenButton,
    required this.conversationFullscreen,
    required this.onToggleFullscreen,
    required this.onDragUpdate,
    required this.panelLocked,
    required this.onTogglePanelLock,
  });

  final AppLanguage language;
  final bool bubbleStyle;
  final double panelFraction;
  final void Function(ChatMessage, Offset, String?, ChatSpeaker?) onBubbleMenu;
  final VoidCallback onCancelCollection;
  final VoidCallback? onWakeCharacter;
  final bool waking;
  final CharacterRuntimeProfile characterProfile;
  final bool selectingCollection;
  final bool savingCollection;
  final Map<String, Set<String>> collectionSelection;
  final Set<String> availableCollectionVoices;
  final VoidCallback onToggleCollection;
  final void Function(String, String, bool) onSelectCollection;
  final bool liquidGlass;
  final bool translationOnly;
  final List<ChatMessage> messages;
  final String? latestReplyMessageId;
  final bool isReplying;
  final ScrollController scrollController;
  final TextEditingController inputController;
  final TextEditingController narrationController;
  final TextEditingController bottomNarrationController;
  final bool splitNarration;
  final VoidCallback onToggleNarration;
  final bool showMicrophone;
  final VoidCallback? onStartVoiceCall;
  final Widget? voiceControls;
  final bool unlockInputWhileReplying;
  final List<ChatAttachment> attachments;
  final VoidCallback onTakePhoto;
  final VoidCallback onPickImage;
  final VoidCallback onPickFile;
  final ValueChanged<ChatAttachment> onRemoveAttachment;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onSend;
  final VoidCallback onCancel;
  final bool canUndo;
  final bool canReplay;
  final bool canContinue;
  final bool isContinuing;
  final bool isSuggestingReply;
  final AppController suggestionController;
  final int? activeAssistantSegmentIndex;
  final Duration activeSegmentDisplayDuration;
  final GlobalKey latestAssistantMessageKey;
  final bool showScrollToBottomIndicator;
  final VoidCallback onScrollToBottom;
  final VoidCallback onSuggestReply;
  final VoidCallback onUndo;
  final VoidCallback onReplay;
  final void Function(ChatMessage, String, ChatSpeaker) onPlaySpeech;
  final Widget speechProgress;
  final VoidCallback onRegenerateSpeech;
  final bool regeneratingSpeech;
  final VoidCallback onContinue;
  final bool showFullscreenButton;
  final bool conversationFullscreen;
  final VoidCallback onToggleFullscreen;
  final ValueChanged<double> onDragUpdate;
  final bool panelLocked;
  final VoidCallback onTogglePanelLock;
  final bool expanded;
  final VoidCallback onToggleExpanded;

  Widget _surface(Widget child) => bubbleStyle
      ? ChatConversationBackdrop(child: child)
      : _LiquidGlassSurface(liquidGlass: liquidGlass, child: child);

  Widget _messageViewport(Widget child) => bubbleStyle
      ? ChatMessageEdgeTransition(
          allowSceneBackdrop: liquidGlass,
          child: ChatBubbleBackdropGroup(child: child),
        )
      : child;

  Widget _controlSurface(BuildContext context, String key, Widget child) {
    if (!bubbleStyle) return child;
    final colors = Theme.of(context).colorScheme;
    final glass = GlassStyleScope.resolve(context, fallback: liquidGlass);
    final textStyle = DefaultTextStyle.of(context).style;
    final iconTheme = IconTheme.of(context);
    final sliderTheme = SliderTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: ChatGlassSurface(
        key: ValueKey(key),
        liquidGlass: liquidGlass,
        denseContent: true,
        borderRadius: BorderRadius.circular(16),
        fallbackColor: colors.surfaceContainerHigh.withValues(alpha: .90),
        child: DefaultTextStyle(
          style: glass
              ? textStyle
              : textStyle.copyWith(color: colors.onSurface),
          child: IconTheme(
            data: glass
                ? iconTheme
                : iconTheme.copyWith(color: colors.onSurface),
            child: SliderTheme(
              data: glass
                  ? sliderTheme
                  : sliderTheme.copyWith(
                      activeTrackColor: colors.primary,
                      inactiveTrackColor: colors.primary.withValues(alpha: .18),
                      disabledActiveTrackColor: colors.onSurface.withValues(
                        alpha: .28,
                      ),
                      disabledInactiveTrackColor: colors.onSurface.withValues(
                        alpha: .12,
                      ),
                      thumbColor: colors.primary,
                      disabledThumbColor: colors.onSurface.withValues(
                        alpha: .38,
                      ),
                      overlayColor: colors.primary.withValues(alpha: .12),
                    ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            top: bubbleStyle ? 0 : 18,
            child: _surface(
              Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: _messageViewport(
                            MediaQuery(
                              data: MediaQuery.of(context).copyWith(
                                textScaler: TextScaler.linear(
                                  MediaQuery.textScalerOf(context).scale(14) /
                                      14 *
                                      (Theme.of(context)
                                              .extension<DialogueAppearance>()
                                              ?.fontScale ??
                                          1),
                                ),
                              ),
                              child: _GlassMessageList(
                                bubbleStyle: bubbleStyle,
                                liquidGlass: liquidGlass,
                                onBubbleMenu: onBubbleMenu,
                                characterProfile: characterProfile,
                                selecting: selectingCollection,
                                selection: collectionSelection,
                                availableVoices: availableCollectionVoices,
                                onSelectionChanged: savingCollection
                                    ? null
                                    : onSelectCollection,
                                onPlaySpeech: onPlaySpeech,
                                language: language,
                                messages: messages,
                                latestReplyMessageId: latestReplyMessageId,
                                controller: scrollController,
                                activeAssistantSegmentIndex:
                                    activeAssistantSegmentIndex,
                                activeSegmentDisplayDuration:
                                    activeSegmentDisplayDuration,
                                latestAssistantMessageKey:
                                    latestAssistantMessageKey,
                                translationOnly: translationOnly,
                              ),
                            ),
                          ),
                        ),
                        if (showScrollToBottomIndicator)
                          Positioned(
                            right: 8,
                            bottom: 5,
                            child: _BouncingScrollIndicator(
                              onPressed: onScrollToBottom,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!bubbleStyle)
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  if (bubbleStyle && selectingCollection)
                    _controlSurface(
                      context,
                      'chat-bubble-selection-surface',
                      Material(
                        key: const ValueKey('chat-bubble-selection-bar'),
                        color: Colors.transparent,
                        child: Row(
                          children: [
                            IconButton(
                              key: const ValueKey(
                                'chat-bubble-selection-cancel',
                              ),
                              onPressed: savingCollection
                                  ? null
                                  : onCancelCollection,
                              tooltip: language.text(
                                '退出选择',
                                'Cancel selection',
                                '選択を終了',
                              ),
                              icon: const Icon(Icons.close_rounded),
                            ),
                            Expanded(
                              child: Text(
                                language.text(
                                  '已选择 ${collectionSelection.values.where((v) => v.isNotEmpty).length} 条',
                                  '${collectionSelection.values.where((v) => v.isNotEmpty).length} selected',
                                  '${collectionSelection.values.where((v) => v.isNotEmpty).length} 件選択中',
                                ),
                              ),
                            ),
                            TextButton.icon(
                              key: const ValueKey('chat-bubble-selection-save'),
                              onPressed: savingCollection
                                  ? null
                                  : onToggleCollection,
                              icon: const Icon(
                                Icons.bookmark_add_outlined,
                                size: 18,
                              ),
                              label: Text(language.text('保存收藏', 'Save', '保存')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (voiceControls == null)
                    _controlSurface(
                      context,
                      'chat-bubble-playback-surface',
                      speechProgress,
                    ),
                  if (voiceControls != null && onWakeCharacter == null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: max(0, constraints.maxHeight - 70),
                      ),
                      child: voiceControls,
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: min(
                          MediaQuery.sizeOf(context).height * .5,
                          max(0.0, constraints.maxHeight - 90),
                        ),
                      ),
                      child: SingleChildScrollView(
                        child: IgnorePointer(
                          ignoring: selectingCollection,
                          child: onWakeCharacter != null
                              ? ColdStartWakeButton(
                                  language: language,
                                  onPressed: onWakeCharacter!,
                                  waking: waking,
                                )
                              : _GlassComposer(
                                  bubbleStyle: bubbleStyle,
                                  onSuggestReply:
                                      bubbleStyle &&
                                          !isReplying &&
                                          !isSuggestingReply
                                      ? onSuggestReply
                                      : null,
                                  onContinue:
                                      bubbleStyle &&
                                          canContinue &&
                                          !isContinuing
                                      ? onContinue
                                      : null,
                                  suggestionController: bubbleStyle
                                      ? suggestionController
                                      : null,
                                  availableHeight: min(
                                    MediaQuery.sizeOf(context).height * .5,
                                    max(0.0, constraints.maxHeight - 90),
                                  ),
                                  language: language,
                                  characterProfile: characterProfile,
                                  controller: inputController,
                                  narrationController: narrationController,
                                  bottomNarrationController:
                                      bottomNarrationController,
                                  splitNarration: splitNarration,
                                  onToggleNarration: onToggleNarration,
                                  isReplying: isReplying,
                                  showMicrophone: showMicrophone,
                                  onStartVoiceCall: onStartVoiceCall,
                                  unlockInputWhileReplying:
                                      unlockInputWhileReplying,
                                  attachments: attachments,
                                  liquidGlass: liquidGlass,
                                  onTakePhoto: onTakePhoto,
                                  onPickImage: onPickImage,
                                  onPickFile: onPickFile,
                                  onRemoveAttachment: onRemoveAttachment,
                                  onSubmitted: onSubmitted,
                                  onSend: onSend,
                                  onCancel: onCancel,
                                  expanded: expanded,
                                  onToggleExpanded: onToggleExpanded,
                                ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!bubbleStyle)
            Positioned(
              left: 12,
              right: showFullscreenButton ? 116 : 64,
              top: 0,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SuggestionQuotaButton(
                      language: language,
                      liquidGlass: liquidGlass,
                      isSuggesting: isSuggestingReply,
                      controller: suggestionController,
                      onPressed:
                          onWakeCharacter == null &&
                              voiceControls == null &&
                              !isReplying &&
                              !selectingCollection &&
                              !isSuggestingReply
                          ? onSuggestReply
                          : null,
                    ),
                    const SizedBox(width: 7),
                    GlassIconButton(
                      liquidGlass: liquidGlass,
                      icon: Icons.undo_rounded,
                      tooltip: language.text(
                        '回退上一轮对话、状态与时间',
                        'Undo last turn, stats and time',
                        '直前の会話・状態・時刻を戻す',
                      ),
                      onPressed: canUndo && !selectingCollection
                          ? onUndo
                          : null,
                      size: 36,
                    ),
                    const SizedBox(width: 7),
                    GlassIconButton(
                      liquidGlass: liquidGlass,
                      icon: isContinuing
                          ? Icons.autorenew_rounded
                          : Icons.double_arrow_rounded,
                      iconWidget: isContinuing
                          ? const _RotatingIcon(Icons.autorenew_rounded)
                          : null,
                      tooltip: language.text(
                        '让${characterProfile.names.chinese}继续对话',
                        'Let ${characterProfile.names.english} continue',
                        '${characterProfile.names.japanese}に会話を続けてもらう',
                      ),
                      onPressed:
                          canContinue && !isContinuing && !selectingCollection
                          ? onContinue
                          : null,
                      size: 36,
                    ),
                    const SizedBox(width: 7),
                    GlassIconButton(
                      liquidGlass: liquidGlass,
                      icon: Icons.replay_rounded,
                      iconWidget: regeneratingSpeech
                          ? const _RotatingIcon(Icons.autorenew_rounded)
                          : null,
                      onLongPress:
                          onWakeCharacter == null &&
                              !isReplying &&
                              !selectingCollection &&
                              messages.any(
                                (m) => !m.isUser && m.text.trim().isNotEmpty,
                              )
                          ? onRegenerateSpeech
                          : null,
                      tooltip: language.text(
                        '点击重播语音，长按重新生成',
                        'Tap to replay; hold to regenerate speech',
                        'タップで再生、長押しで音声を再生成',
                      ),
                      onPressed: canReplay && !selectingCollection
                          ? onReplay
                          : null,
                      size: 36,
                    ),
                    const SizedBox(width: 7),
                    GlassIconButton(
                      liquidGlass: liquidGlass,
                      icon: selectingCollection
                          ? Icons.bookmark_add_rounded
                          : Icons.checklist_rounded,
                      tooltip: language.text(
                        selectingCollection ? '保存收藏（未选择则退出）' : '多选收藏文字或语音',
                        selectingCollection
                            ? 'Save collection (empty selection exits)'
                            : 'Select text or audio',
                        selectingCollection ? 'お気に入りを保存（未選択で終了）' : 'テキスト・音声を選択',
                      ),
                      onPressed:
                          isReplying ||
                              savingCollection ||
                              voiceControls != null
                          ? null
                          : onToggleCollection,
                      size: 36,
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            right: 12,
            top: 0,
            child: Semantics(
              key: const ValueKey('chat-panel-resize-handle'),
              label: language.text(
                panelLocked ? '高度已锁定，长按解锁' : '拖动调整高度，长按锁定',
                panelLocked
                    ? 'Height locked; hold to unlock'
                    : 'Drag to resize; hold to lock',
                panelLocked ? '高さ固定中・長押しで解除' : 'ドラッグで高さ変更・長押しで固定',
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPress: onTogglePanelLock,
                onVerticalDragUpdate: panelLocked
                    ? null
                    : (details) => onDragUpdate(details.delta.dy),
                child: Opacity(
                  key: const ValueKey('chat-panel-resize-opacity'),
                  opacity: bubbleStyle
                      ? resizeHandleOpacity(
                          panelFraction,
                          fullscreen: conversationFullscreen,
                        )
                      : 1,
                  child: _GlassDragHandle(
                    liquidGlass: liquidGlass,
                    locked: panelLocked,
                  ),
                ),
              ),
            ),
          ),
          if (showFullscreenButton)
            Positioned(
              right: 64,
              top: 0,
              child: GlassIconButton(
                liquidGlass: liquidGlass,
                size: 44,
                icon: conversationFullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
                tooltip: conversationFullscreen ? '退出全屏对话' : '全屏对话',
                onPressed: onToggleFullscreen,
              ),
            ),
        ],
      ),
    );
  }
}

class _LiquidGlassSurface extends StatelessWidget {
  const _LiquidGlassSurface({required this.child, required this.liquidGlass});

  final Widget child;
  final bool liquidGlass;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      liquidGlass: liquidGlass,
      tone: GlassTone.dark,
      fallbackColor: const Color(0xFF201D1B).withValues(alpha: 0.72),
      readableText: true,
      boxShadow: const [
        BoxShadow(
          color: Color(0x52000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
      child: Padding(padding: const EdgeInsets.only(top: 32), child: child),
    );
  }
}

class _GlassDragHandle extends StatelessWidget {
  const _GlassDragHandle({required this.liquidGlass, required this.locked});

  final bool liquidGlass;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      liquidGlass: liquidGlass,
      tone: GlassTone.light,
      borderRadius: BorderRadius.circular(22),
      fallbackColor: Colors.white.withValues(alpha: 0.82),
      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)],
      child: SizedBox.square(
        dimension: 44,
        child: Icon(
          locked ? Icons.lock_rounded : Icons.unfold_more_rounded,
          size: 23,
          color: Color(0xFF4A2F28),
        ),
      ),
    );
  }
}

class _GlassMessageList extends StatelessWidget {
  const _GlassMessageList({
    required this.bubbleStyle,
    required this.liquidGlass,
    required this.onBubbleMenu,
    required this.characterProfile,
    required this.selecting,
    required this.selection,
    required this.availableVoices,
    required this.onSelectionChanged,
    required this.onPlaySpeech,
    required this.language,
    required this.messages,
    required this.latestReplyMessageId,
    required this.controller,
    required this.activeAssistantSegmentIndex,
    required this.activeSegmentDisplayDuration,
    required this.latestAssistantMessageKey,
    required this.translationOnly,
  });

  final AppLanguage language;
  final bool bubbleStyle;
  final bool liquidGlass;
  final void Function(ChatMessage, Offset, String?, ChatSpeaker?) onBubbleMenu;
  final CharacterRuntimeProfile characterProfile;
  final void Function(ChatMessage, String, ChatSpeaker) onPlaySpeech;
  final List<ChatMessage> messages;
  final String? latestReplyMessageId;
  final ScrollController controller;
  final int? activeAssistantSegmentIndex;
  final Duration activeSegmentDisplayDuration;
  final GlobalKey latestAssistantMessageKey;
  final bool translationOnly;
  final bool selecting;
  final Map<String, Set<String>> selection;
  final Set<String> availableVoices;
  final void Function(String, String, bool)? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final visibleMessages = messages
        .where((message) => message.text.trim().isNotEmpty)
        .toList(growable: false);
    return ListView.separated(
      controller: controller,
      reverse: true,
      padding: EdgeInsets.fromLTRB(14, bubbleStyle ? 20 : 32, 14, 8),
      itemCount: visibleMessages.length,
      separatorBuilder: (_, _) => bubbleStyle
          ? const SizedBox(height: 7)
          : Divider(height: 1, color: Colors.white.withValues(alpha: 0.2)),
      itemBuilder: (context, index) {
        final messageIndex = visibleMessages.length - 1 - index;
        final message = visibleMessages[messageIndex];
        final display = chatMessageForDisplay(message);
        Widget buildMessage() {
          if (bubbleStyle) {
            return _BubbleMessageContent(
              liquidGlass: liquidGlass,
              message: display,
              // Legacy collection keys include the entire JSON-encoded text.
              // Use a short local key for the bubble and its descendants.
              messageKey: message.id.isEmpty
                  ? 'legacy-$messageIndex'
                  : message.id,
              language: language,
              characterProfile: characterProfile,
              translationOnly: translationOnly,
              activeSegmentIndex: index == 0
                  ? activeAssistantSegmentIndex
                  : null,
              onMenu: (position, text, speaker) =>
                  onBubbleMenu(message, position, text, speaker),
              onTapSpeech: selecting
                  ? null
                  : (text, speaker) => onPlaySpeech(message, text, speaker),
              onTapSelect: !selecting || onSelectionChanged == null
                  ? null
                  : () {
                      final value =
                          !(selection[message.collectionKey]?.contains(
                                'text',
                              ) ??
                              false);
                      onSelectionChanged!(message.collectionKey, 'text', value);
                      onSelectionChanged!(
                        message.collectionKey,
                        'voice',
                        value &&
                            !message.isUser &&
                            availableVoices.contains(message.collectionKey),
                      );
                    },
            );
          }
          if (!message.isUser) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: _SeparatedAssistantMessage(
                characterProfile: characterProfile,
                onSpeechText: selecting
                    ? null
                    : (text, speaker) => onPlaySpeech(message, text, speaker),
                response: display.displayText,
                translationOnly: translationOnly,
                language: language,
                attachments: message.attachments,
                glass: true,
                activeSegmentIndex: index == 0
                    ? activeAssistantSegmentIndex
                    : null,
                activeSegmentDisplayDuration: activeSegmentDisplayDuration,
              ),
            );
          }
          final userParts = parseUserComposerParts(display.text);
          final avatar = Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.24),
                width: 0,
              ),
            ),
            child: Icon(
              Icons.person_outline_rounded,
              size: 16,
              color: Colors.white,
            ),
          );
          final body = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  language.text('你', 'You', 'あなた'),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                _UserComposerBody(text: userParts.speech, glass: true),
                if (message.attachments.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SentAttachmentLabels(
                      attachments: message.attachments,
                      glass: true,
                    ),
                  ),
                ],
              ],
            ),
          );
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (userParts.narration.isNotEmpty)
                  _NarratorRun(
                    segments: [
                      ChatSegment(
                        speaker: ChatSpeaker.narrator,
                        text: userParts.narration,
                      ),
                    ],
                    glass: true,
                  ),
                if (userParts.narration.isNotEmpty &&
                    userParts.speech.isNotEmpty)
                  const SizedBox(height: 10),
                if (userParts.speech.isNotEmpty ||
                    message.attachments.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [body, const SizedBox(width: 10), avatar],
                  ),
                if (userParts.bottomNarration.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _NarratorRun(
                    segments: [
                      ChatSegment(
                        speaker: ChatSpeaker.narrator,
                        text: userParts.bottomNarration,
                      ),
                    ],
                    glass: true,
                  ),
                ],
              ],
            ),
          );
        }

        final content = buildMessage();
        final selectable = SwipeCollectionSelection(
          selected:
              selecting &&
              (selection[message.collectionKey]?.contains('text') ?? false),
          selectedLabel: language.text('已选择', 'Selected', '選択済み'),
          onChanged: !selecting || onSelectionChanged == null
              ? null
              : (value) {
                  onSelectionChanged!(message.collectionKey, 'text', value);
                  onSelectionChanged!(
                    message.collectionKey,
                    'voice',
                    value &&
                        !message.isUser &&
                        availableVoices.contains(message.collectionKey),
                  );
                },
          child: content,
        );
        return KeyedSubtree(
          key: message.id.isEmpty ? ObjectKey(message) : ValueKey(message.id),
          child: Column(
            key: index == 0 && !message.isUser
                ? latestAssistantMessageKey
                : null,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!message.isUser &&
                  !message.isFailure &&
                  message.id == latestReplyMessageId)
                _LatestMessageDivider(language: language),
              selectable,
              if (!identical(display, message))
                Align(
                  alignment: message.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    icon: const Icon(Icons.article_outlined, size: 18),
                    label: Text(
                      language.text('查看全文', 'View full message', '全文を表示'),
                    ),
                    onPressed: () => showFullChatMessage(
                      context,
                      language: language,
                      text: message.isUser
                          ? message.text
                          : filterAssistantControlMarkup(message.displayText),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LatestMessageDivider extends StatelessWidget {
  const _LatestMessageDivider({required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final line = Expanded(
      child: Container(height: 1, color: colors.primary.withValues(alpha: .45)),
    );
    return Padding(
      key: const ValueKey('chat-latest-message-divider'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: .88),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                child: Text(
                  language.text('最新消息', 'Latest messages', '最新のメッセージ'),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
          line,
        ],
      ),
    );
  }
}

class _BubbleMessageContent extends StatelessWidget {
  const _BubbleMessageContent({
    required this.message,
    required this.messageKey,
    required this.liquidGlass,
    required this.language,
    required this.characterProfile,
    required this.translationOnly,
    required this.activeSegmentIndex,
    required this.onMenu,
    this.onTapSpeech,
    this.onTapSelect,
  });

  final ChatMessage message;
  final String messageKey;
  final bool liquidGlass;
  final AppLanguage language;
  final CharacterRuntimeProfile characterProfile;
  final bool translationOnly;
  final int? activeSegmentIndex;
  final void Function(Offset, String?, ChatSpeaker?) onMenu;
  final void Function(String, ChatSpeaker)? onTapSpeech;
  final VoidCallback? onTapSelect;

  Widget _avatar(String? asset) => ClipOval(
    child: asset == null
        ? const ColoredBox(
            color: Color(0xFFD6E8DE),
            child: Icon(
              Icons.person_outline_rounded,
              size: 18,
              color: Color(0xFF345E50),
            ),
          )
        : Image.asset(
            asset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.person_outline_rounded, size: 18),
          ),
  );

  ({String name, String? avatar}) _speaker(ChatSegment segment) {
    if (segment.speaker != ChatSpeaker.character) {
      return (
        name: language.text(
          characterProfile.names.chinese,
          characterProfile.names.english,
          characterProfile.names.japanese,
        ),
        avatar: characterProfile.id == CharacterRuntimeIds.ryza
            ? 'assets/images/chara_icons/ryza.png'
            : characterProfile.switchAsset,
      );
    }
    final id = segment.characterId ?? 'unknown';
    final catalog = CharacterCatalog.current;
    final profile =
        characterProfile.id == CharacterRuntimeIds.ryza &&
            !id.startsWith('sophie_')
        ? catalog?.profile(id)
        : null;
    final contact =
        characterProfile.id == CharacterRuntimeIds.sophie &&
            id.startsWith('sophie_')
        ? npcChatContactsFor(
            CharacterRuntimeIds.sophie,
            catalog ?? CharacterCatalog.empty(),
          ).where((c) => c.id == id).firstOrNull
        : null;
    return (
      name:
          contact?.names.forLanguage(language) ??
          profile?.names.forLanguage(language) ??
          id,
      avatar: contact?.avatarAsset ?? profile?.avatarAsset,
    );
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final key = messageKey;
    final textStyle = TextStyle(
      color: Theme.of(context).extension<DialogueAppearance>()?.textColor,
    );
    final onlyTranslation =
        translationOnly ||
        Theme.of(context).extension<DialogueAppearance>()?.translationOnly ==
            true;
    if (message.isUser) {
      final parts = parseUserComposerParts(message.text);
      if (parts.narration.isNotEmpty) {
        children.add(
          ChatNarration(
            textStyle: textStyle,
            text: parts.narration,
            onLongPressStart: (d) => onMenu(d.globalPosition, null, null),
          ),
        );
      }
      if (parts.speech.isNotEmpty || message.attachments.isNotEmpty) {
        children.add(
          ChatBubble(
            textStyle: textStyle,
            liquidGlass: liquidGlass,
            messageKey: '$key:user',
            isUser: true,
            speakerLabel: language.text('你', 'You', 'あなた'),
            avatar: _avatar(null),
            originalText: parts.speech,
            onLongPressStart: (d) => onMenu(d.globalPosition, null, null),
            onTap: onTapSelect,
            child: message.attachments.isEmpty
                ? null
                : _SentAttachmentLabels(
                    attachments: message.attachments,
                    glass: Theme.of(context).brightness == Brightness.dark,
                  ),
          ),
        );
      }
      if (parts.bottomNarration.isNotEmpty) {
        children.add(
          ChatNarration(
            textStyle: textStyle,
            text: parts.bottomNarration,
            onLongPressStart: (d) => onMenu(d.globalPosition, null, null),
          ),
        );
      }
    } else {
      final runs = groupAssistantSegmentsForDisplay(
        message.displayText,
        defaultPrimaryCharacterId: characterProfile.id,
      );
      var offset = 0;
      for (final run in runs) {
        if (run.first.speaker == ChatSpeaker.narrator) {
          children.add(
            ChatNarration(
              textStyle: textStyle,
              text: run.map(displayTextForAssistantSegment).join('\n'),
              onLongPressStart: (d) => onMenu(d.globalPosition, null, null),
            ),
          );
          offset += run.length;
          continue;
        }
        for (var i = 0; i < run.length;) {
          final originalIndex = i;
          final original = run[i];
          final isOrphanTranslation =
              original.speaker == ChatSpeaker.translation;
          final text = isOrphanTranslation
              ? ''
              : displayTextForAssistantSegment(original);
          final translations = <String>[
            if (isOrphanTranslation) displayTextForAssistantSegment(original),
          ];
          i++;
          while (i < run.length && run[i].speaker == ChatSpeaker.translation) {
            translations.add(displayTextForAssistantSegment(run[i++]));
          }
          final identity = _speaker(original);
          final canReplay =
              !isOrphanTranslation &&
              (original.speaker == ChatSpeaker.ryza ||
                  isKlaudiaSpeechSegment(
                    original,
                    activeCharacterId: characterProfile.id,
                  ));
          children.add(
            ChatBubble(
              textStyle: textStyle,
              liquidGlass: liquidGlass,
              messageKey: '$key:${offset + originalIndex}',
              isUser: false,
              speakerLabel: identity.name,
              avatar: _avatar(identity.avatar),
              originalText: text,
              translationText: translations.join('\n'),
              translationOnly: onlyTranslation,
              active:
                  activeSegmentIndex != null &&
                  activeSegmentIndex! >= offset + originalIndex &&
                  activeSegmentIndex! < offset + i,
              onLongPressStart: (d) => onMenu(
                d.globalPosition,
                canReplay ? text : null,
                canReplay ? original.speaker : null,
              ),
              onTap:
                  onTapSelect ??
                  (canReplay && onTapSpeech != null
                      ? () => onTapSpeech!(text, original.speaker)
                      : null),
            ),
          );
        }
        offset += run.length;
      }
      if (message.attachments.isNotEmpty) {
        children.add(
          ChatBubble(
            textStyle: textStyle,
            liquidGlass: liquidGlass,
            messageKey: '$key:attachments',
            isUser: false,
            originalText: '',
            onLongPressStart: (d) => onMenu(d.globalPosition, null, null),
            onTap: onTapSelect,
            child: _SentAttachmentLabels(
              attachments: message.attachments,
              glass: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

String _glassMessageText(ChatMessage message) {
  if (message.isUser) return _userComposerDisplayText(message.text);
  return displayTextForAssistantResponse(message.displayText)
      .replaceAll(
        RegExp(r'^\s*(旁白|莱莎|苏菲|译文|角色\s*\[[^\]]+\])\s*[：:]\s*', multiLine: true),
        '',
      )
      .trim();
}

/// Composer labels are transport markers for the LLM only. Keep them in the
/// stored message so resend/withdraw and prompt history retain the structure,
/// but hide the markers in the user's chat bubble.
String _userComposerDisplayText(String text) {
  return text
      .replaceAll(RegExp(r'^\s*(?:旁白|发言)\s*[：:]\s*', multiLine: true), '')
      .trim();
}

class _UserComposerBody extends StatelessWidget {
  const _UserComposerBody({required this.text, required this.glass});

  final String text;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final lines = text
        .replaceAll('\r\n', '\n')
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .map((line) {
          final match = RegExp(r'^\s*(旁白|发言)\s*[：:]\s*(.*)$').firstMatch(line);
          return (
            isNarration: match?.group(1) == '旁白',
            value: (match?.group(2) ?? line).trim(),
          );
        })
        .where((line) => line.value.isNotEmpty)
        .toList(growable: false);
    final color = glass
        ? Colors.white
        : Theme.of(context).colorScheme.onPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines) ...[
          if (line.isNarration)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.menu,
                    size: 24,
                    color: color.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      line.value,
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        color: color.withValues(alpha: 0.82),
                        fontSize: 14,
                        height: 1.35,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line.value,
                textAlign: TextAlign.right,
                style: TextStyle(color: color, fontSize: 14, height: 1.35),
              ),
            ),
        ],
      ],
    );
  }
}

class _SeparatedAssistantMessage extends StatelessWidget {
  const _SeparatedAssistantMessage({
    this.onSpeechText,
    required this.response,
    required this.translationOnly,
    required this.language,
    this.characterProfile,
    required this.attachments,
    required this.glass,
    this.activeSegmentIndex,
    this.activeSegmentDisplayDuration = Duration.zero,
  });

  final String response;
  final void Function(String, ChatSpeaker)? onSpeechText;
  final bool translationOnly;
  final AppLanguage language;
  final CharacterRuntimeProfile? characterProfile;
  final List<ChatAttachment> attachments;
  final bool glass;
  final int? activeSegmentIndex;
  final Duration activeSegmentDisplayDuration;

  @override
  Widget build(BuildContext context) {
    final runs = groupAssistantSegmentsForDisplay(
      response,
      defaultPrimaryCharacterId: characterProfile?.id ?? 'ryza',
    );
    var segmentOffset = 0;
    final children = <Widget>[];
    for (var index = 0; index < runs.length; index++) {
      final run = runs[index];
      final activeInRun =
          activeSegmentIndex != null &&
              activeSegmentIndex! >= segmentOffset &&
              activeSegmentIndex! < segmentOffset + run.length
          ? activeSegmentIndex! - segmentOffset
          : null;
      if (index > 0) children.add(const SizedBox(height: 10));
      if (run.first.speaker == ChatSpeaker.narrator) {
        children.add(
          _NarratorRun(
            segments: run,
            glass: glass,
            activeSegmentIndex: activeInRun,
            activeSegmentDisplayDuration: activeSegmentDisplayDuration,
          ),
        );
      } else if (run.first.speaker == ChatSpeaker.character) {
        children.add(
          _CharacterRun(
            segments: run,
            primaryCharacterId:
                characterProfile?.id ?? CharacterRuntimeIds.ryza,
            onSpeechText:
                onSpeechText != null &&
                    isKlaudiaSpeechSegment(
                      run.first,
                      activeCharacterId:
                          characterProfile?.id ?? CharacterRuntimeIds.ryza,
                    )
                ? (text) => onSpeechText!(text, ChatSpeaker.character)
                : null,
            language: language,
            glass: glass,
            translationOnly: translationOnly,
            activeSegmentIndex: activeInRun,
            activeSegmentDisplayDuration: activeSegmentDisplayDuration,
          ),
        );
      } else {
        children.add(
          _RyzaRun(
            characterProfile:
                characterProfile ??
                characterRuntimeProfileById(CharacterRuntimeIds.ryza),
            onSpeechText: onSpeechText == null
                ? null
                : (text) => onSpeechText!(text, ChatSpeaker.ryza),
            segments: run,
            language: language,
            glass: glass,
            translationOnly: translationOnly,
            activeSegmentIndex: activeInRun,
            activeSegmentDisplayDuration: activeSegmentDisplayDuration,
          ),
        );
      }
      segmentOffset += run.length;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...children,
        if (attachments.isNotEmpty) ...[
          const SizedBox(height: 7),
          _SentAttachmentLabels(attachments: attachments, glass: glass),
        ],
      ],
    );
  }
}

class _NarratorRun extends StatelessWidget {
  const _NarratorRun({
    required this.segments,
    required this.glass,
    this.activeSegmentIndex,
    this.activeSegmentDisplayDuration = Duration.zero,
  });

  final List<ChatSegment> segments;
  final bool glass;
  final int? activeSegmentIndex;
  final Duration activeSegmentDisplayDuration;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1, right: 8),
          child: Icon(
            Icons.menu_rounded,
            size: 18,
            color: glass
                ? Colors.white70
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: _AutoVisibleDialogueSegment(
            active: activeSegmentIndex != null,
            displayDuration: activeSegmentDisplayDuration,
            child: Text(
              segments.map(displayTextForAssistantSegment).join('\n'),
              style: TextStyle(
                color:
                    Theme.of(context)
                        .extension<DialogueAppearance>()
                        ?.textColor ??
                    (glass
                        ? Colors.white70
                        : Theme.of(context).colorScheme.onSurfaceVariant),
                fontSize: 13,
                fontStyle: FontStyle.italic,
                height: 1.38,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RyzaRun extends StatelessWidget {
  const _RyzaRun({
    required this.characterProfile,
    this.onSpeechText,
    required this.segments,
    required this.language,
    required this.glass,
    this.translationOnly = false,
    this.activeSegmentIndex,
    this.activeSegmentDisplayDuration = Duration.zero,
  });

  final List<ChatSegment> segments;
  final CharacterRuntimeProfile characterProfile;
  final ValueChanged<String>? onSpeechText;
  final AppLanguage language;
  final bool glass;
  final bool translationOnly;
  final int? activeSegmentIndex;
  final Duration activeSegmentDisplayDuration;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: glass
            ? Colors.white.withValues(alpha: 0.16)
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border.all(
          color: glass
              ? Colors.white.withValues(alpha: 0.24)
              : Theme.of(context).colorScheme.outlineVariant,
          width: 0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        characterProfile.id == CharacterRuntimeIds.ryza
            ? 'assets/images/chara_icons/ryza.png'
            : characterProfile.switchAsset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.person_outline_rounded,
          size: 16,
          color: glass ? Colors.white : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        avatar,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                language.text(
                  characterProfile.names.chinese,
                  characterProfile.names.english,
                  characterProfile.names.japanese,
                ),
                style: TextStyle(
                  color: glass
                      ? Colors.white70
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              _DialogueSegmentBody(
                onSpeechText: onSpeechText,
                segments: segments,
                translationOnly: translationOnly,
                glass: glass,
                activeSegmentIndex: activeSegmentIndex,
                activeSegmentDisplayDuration: activeSegmentDisplayDuration,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CharacterRun extends StatelessWidget {
  const _CharacterRun({
    required this.segments,
    required this.primaryCharacterId,
    this.onSpeechText,
    required this.language,
    required this.glass,
    this.translationOnly = false,
    this.activeSegmentIndex,
    this.activeSegmentDisplayDuration = Duration.zero,
  });

  final List<ChatSegment> segments;
  final String primaryCharacterId;
  final ValueChanged<String>? onSpeechText;
  final AppLanguage language;
  final bool glass;
  final bool translationOnly;
  final int? activeSegmentIndex;
  final Duration activeSegmentDisplayDuration;

  @override
  Widget build(BuildContext context) {
    final id = segments.first.characterId ?? 'unknown';
    final catalog = CharacterCatalog.current;
    final profile =
        primaryCharacterId == CharacterRuntimeIds.ryza &&
            !id.startsWith('sophie_')
        ? catalog?.profile(id)
        : null;
    final contact =
        primaryCharacterId == CharacterRuntimeIds.sophie &&
            id.startsWith('sophie_')
        ? npcChatContactsFor(
            CharacterRuntimeIds.sophie,
            catalog ?? CharacterCatalog.empty(),
          ).where((contact) => contact.id == id).firstOrNull
        : null;
    final name =
        contact?.names.forLanguage(language) ??
        profile?.names.forLanguage(language) ??
        id;
    final avatarAsset = contact?.avatarAsset ?? profile?.avatarAsset;
    final fallbackColor = glass
        ? Colors.white.withValues(alpha: 0.16)
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final avatar = Container(
      width: 28,
      height: 28,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fallbackColor,
        border: Border.all(
          color: glass
              ? Colors.white.withValues(alpha: 0.24)
              : Theme.of(context).colorScheme.outlineVariant,
          width: 0,
        ),
      ),
      child: avatarAsset == null
          ? Icon(
              Icons.person_outline_rounded,
              size: 16,
              color: glass
                  ? Colors.white
                  : Theme.of(context).colorScheme.primary,
            )
          : Image.asset(
              avatarAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: glass
                    ? Colors.white
                    : Theme.of(context).colorScheme.primary,
              ),
            ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        avatar,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  color: glass
                      ? Colors.white70
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              _DialogueSegmentBody(
                segments: segments,
                onSpeechText: onSpeechText,
                translationOnly: translationOnly,
                glass: glass,
                activeSegmentIndex: activeSegmentIndex,
                activeSegmentDisplayDuration: activeSegmentDisplayDuration,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DialogueSegmentBody extends StatelessWidget {
  const _DialogueSegmentBody({
    this.onSpeechText,
    required this.segments,
    required this.glass,
    this.translationOnly = false,
    this.activeSegmentIndex,
    this.activeSegmentDisplayDuration = Duration.zero,
  });

  final List<ChatSegment> segments;
  final ValueChanged<String>? onSpeechText;
  final bool glass;
  final bool translationOnly;
  final int? activeSegmentIndex;
  final Duration activeSegmentDisplayDuration;

  @override
  Widget build(BuildContext context) {
    final appearance = Theme.of(context).extension<DialogueAppearance>();
    final visibleIndices = dialogueDisplayIndices(
      segments,
      translationOnly || appearance?.translationOnly == true,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final index in visibleIndices) ...[
          if (index != visibleIndices.first)
            Divider(
              height: 17,
              thickness: 1,
              color: glass
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: 0.13),
            ),
          _AutoVisibleDialogueSegment(
            active: activeSegmentIndex == index,
            displayDuration: activeSegmentDisplayDuration,
            child: GestureDetector(
              onTap: onSpeechText == null
                  ? null
                  : () {
                      final original = segments
                          .take(index + 1)
                          .where((s) => s.speaker == segments.first.speaker)
                          .lastOrNull;
                      if (original != null) {
                        onSpeechText!(displayTextForAssistantSegment(original));
                      }
                    },
              child: Text(
                '${segments[index].speaker == ChatSpeaker.translation ? '译文：' : ''}'
                '${displayTextForAssistantSegment(segments[index])}',
                style: TextStyle(
                  color:
                      appearance?.textColor ??
                      (glass
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AutoVisibleDialogueSegment extends StatefulWidget {
  const _AutoVisibleDialogueSegment({
    required this.active,
    required this.displayDuration,
    required this.child,
  });

  final bool active;
  final Duration displayDuration;
  final Widget child;

  @override
  State<_AutoVisibleDialogueSegment> createState() =>
      _AutoVisibleDialogueSegmentState();
}

class _AutoVisibleDialogueSegmentState
    extends State<_AutoVisibleDialogueSegment> {
  @override
  Widget build(BuildContext context) => widget.child;
}

class _BouncingScrollIndicator extends StatefulWidget {
  const _BouncingScrollIndicator({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_BouncingScrollIndicator> createState() =>
      _BouncingScrollIndicatorState();
}

class _BouncingScrollIndicatorState extends State<_BouncingScrollIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '回到最新消息底部',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: SizedBox.square(
          dimension: 34,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, 4 * _controller.value),
              child: child,
            ),
            child: const Icon(
              Icons.arrow_drop_down_rounded,
              color: Colors.white,
              size: 32,
              shadows: [Shadow(color: Colors.black54, blurRadius: 5)],
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingAttachmentBar extends StatelessWidget {
  const _PendingAttachmentBar({
    required this.attachments,
    required this.onRemove,
    required this.glass,
  });

  final List<ChatAttachment> attachments;
  final ValueChanged<ChatAttachment> onRemove;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 6),
        itemCount: attachments.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final attachment = attachments[index];
          final foreground = glass ? Colors.white : const Color(0xFF262521);
          return Container(
            width: attachment.isImage ? 150 : 190,
            decoration: BoxDecoration(
              color: glass
                  ? Colors.white.withValues(alpha: 0.13)
                  : const Color(0xFFE7E4DD),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: glass ? Colors.white24 : Colors.black12,
                width: 0,
              ),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: _AttachmentThumbnail(
                    attachment: attachment,
                    size: 46,
                    foreground: foreground,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${attachment.name}\n${_attachmentSizeLabel(attachment.size)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: foreground, fontSize: 10.5),
                  ),
                ),
                IconButton(
                  onPressed: () => onRemove(attachment),
                  tooltip: '移除',
                  visualDensity: VisualDensity.compact,
                  color: glass ? Colors.white70 : Colors.black54,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _attachmentSizeLabel(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
  return '${(bytes / 1024).ceil()}KB';
}

class _SentAttachmentLabels extends StatelessWidget {
  const _SentAttachmentLabels({required this.attachments, required this.glass});

  final List<ChatAttachment> attachments;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final foreground = glass ? Colors.white : const Color(0xFF262521);
    return Wrap(
      spacing: 6,
      runSpacing: 5,
      children: [
        for (final attachment in attachments)
          if (attachment.isImage && attachment.previewBytes != null)
            Container(
              constraints: const BoxConstraints(maxWidth: 180),
              decoration: BoxDecoration(
                color: glass
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: glass ? Colors.white24 : Colors.black12,
                  width: 0,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AttachmentThumbnail(
                    attachment: attachment,
                    width: 178,
                    height: 96,
                    foreground: foreground,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    child: Text(
                      attachment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: foreground, fontSize: 11),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              constraints: const BoxConstraints(maxWidth: 240),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: glass
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: glass ? Colors.white24 : Colors.black12,
                  width: 0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.description_outlined, size: 15, color: foreground),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      attachment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: foreground, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _AttachmentThumbnail extends StatelessWidget {
  const _AttachmentThumbnail({
    required this.attachment,
    required this.foreground,
    this.size,
    this.width,
    this.height,
  });

  final ChatAttachment attachment;
  final Color foreground;
  final double? size;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final previewWidth = width ?? size ?? 46;
    final previewHeight = height ?? size ?? 46;
    final bytes = attachment.previewBytes;
    if (attachment.isImage && bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Image.memory(
          bytes,
          width: previewWidth,
          height: previewHeight,
          fit: BoxFit.cover,
          cacheWidth: (previewWidth * 2).round(),
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _attachmentFallback(
            previewWidth,
            previewHeight,
            Icons.broken_image_outlined,
          ),
        ),
      );
    }
    return _attachmentFallback(
      previewWidth,
      previewHeight,
      attachment.isImage ? Icons.image_outlined : Icons.description_outlined,
    );
  }

  Widget _attachmentFallback(double width, double height, IconData icon) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: foreground, size: 22),
    );
  }
}

class _GlassComposer extends StatelessWidget {
  const _GlassComposer({
    this.bubbleStyle = false,
    this.onSuggestReply,
    this.onContinue,
    this.suggestionController,
    required this.availableHeight,
    required this.language,
    required this.characterProfile,
    required this.controller,
    required this.narrationController,
    required this.bottomNarrationController,
    required this.splitNarration,
    required this.onToggleNarration,
    required this.isReplying,
    required this.showMicrophone,
    required this.onStartVoiceCall,
    required this.unlockInputWhileReplying,
    required this.attachments,
    required this.liquidGlass,
    required this.onTakePhoto,
    required this.onPickImage,
    required this.onPickFile,
    required this.onRemoveAttachment,
    required this.onSubmitted,
    required this.onSend,
    required this.onCancel,
    required this.expanded,
    required this.onToggleExpanded,
  });

  final AppLanguage language;
  final bool bubbleStyle;
  final VoidCallback? onSuggestReply;
  final VoidCallback? onContinue;
  final AppController? suggestionController;
  final CharacterRuntimeProfile characterProfile;
  final TextEditingController controller;
  final TextEditingController narrationController;
  final TextEditingController bottomNarrationController;
  final bool splitNarration;
  final VoidCallback onToggleNarration;
  final bool isReplying;
  final bool showMicrophone;
  final VoidCallback? onStartVoiceCall;
  final bool unlockInputWhileReplying;
  final List<ChatAttachment> attachments;
  final bool liquidGlass;
  final VoidCallback onTakePhoto;
  final VoidCallback onPickImage;
  final VoidCallback onPickFile;
  final ValueChanged<ChatAttachment> onRemoveAttachment;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onSend;
  final VoidCallback onCancel;
  final bool expanded;
  final double availableHeight;
  final VoidCallback onToggleExpanded;

  Widget _attachmentMenu() => _AttachmentMenuButton(
    language: language,
    liquidGlass: liquidGlass,
    bubbleStyle: bubbleStyle,
    enabled: !isReplying,
    onTakePhoto: onTakePhoto,
    onPickImage: onPickImage,
    onPickFile: onPickFile,
    onSuggestReply: onSuggestReply,
    onContinue: onContinue,
    suggestionController: suggestionController,
    continueLabel: language.text(
      '让${characterProfile.names.chinese}继续对话',
      'Let ${characterProfile.names.english} continue',
      '${characterProfile.names.japanese}に会話を続けてもらう',
    ),
  );

  Widget _inputSurface(BuildContext context, Widget child) {
    final content = Padding(
      padding: const EdgeInsets.only(left: 14),
      child: child,
    );
    if (!bubbleStyle) return content;
    return ChatGlassSurface(
      key: const ValueKey('chat-bubble-composer-surface'),
      liquidGlass: liquidGlass,
      borderRadius: BorderRadius.circular(24),
      fallbackColor: Theme.of(context).colorScheme.surfaceContainerHigh
          .withValues(alpha: .90),
      child: content,
    );
  }

  Widget _sendSurface(BuildContext context, Widget child) {
    if (!bubbleStyle) return child;
    return GlassSurface(
      key: const ValueKey('chat-bubble-send-surface'),
      liquidGlass: liquidGlass,
      borderRadius: BorderRadius.circular(23),
      fallbackColor: Theme.of(context).colorScheme.primary,
      blurSigma: 10,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark =
        !bubbleStyle || Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final glass = GlassStyleScope.resolve(context, fallback: liquidGlass);
    final foreground = bubbleStyle && !glass
        ? colors.onSurface
        : (dark ? Colors.white : const Color(0xFF203830));
    final sendForeground = bubbleStyle && glass ? foreground : colors.onPrimary;
    return SafeArea(
      top: false,
      bottom: false,
      minimum: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (attachments.isNotEmpty)
            _PendingAttachmentBar(
              attachments: attachments,
              onRemove: onRemoveAttachment,
              glass: true,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (showMicrophone) ...[
                IconButton(
                  key: const ValueKey('main-chat-voice-start'),
                  onPressed: onStartVoiceCall,
                  tooltip: language.text(
                    '开始语音通话',
                    'Start voice chat',
                    '音声会話を開始',
                  ),
                  color: foreground,
                  icon: const Icon(Icons.mic_none_rounded),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Container(
                  height: splitNarration
                      ? min(
                          expanded ? availableHeight : 174.0,
                          max(
                            28.0,
                            availableHeight -
                                18 -
                                (attachments.isNotEmpty ? 108 : 0),
                          ),
                        )
                      : null,
                  constraints: BoxConstraints(
                    minHeight: 46,
                    maxHeight: splitNarration ? double.infinity : 96,
                  ),
                  decoration: bubbleStyle
                      ? null
                      : BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: foreground.withValues(
                              alpha: bubbleStyle ? 0.12 : 0.28,
                            ),
                            width: 0,
                          ),
                        ),
                  child: _inputSurface(
                    context,
                    splitNarration
                        ? Stack(
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  right: bubbleStyle ? 44 : 0,
                                ),
                                child: NarrationComposerFields(
                                  foregroundColor: foreground,
                                  controllers: [
                                    narrationController,
                                    controller,
                                    bottomNarrationController,
                                  ],
                                  hints: [
                                    language.text(
                                      '旁白（环境、动作、神态）',
                                      'Opening narration',
                                      '上部ナレーション',
                                    ),
                                    language.text(
                                      '你想说的话',
                                      'What you want to say',
                                      'あなたが話す内容',
                                    ),
                                    language.text(
                                      '下方旁白（反应、收尾、气氛）',
                                      'Closing narration',
                                      '下部ナレーション',
                                    ),
                                  ],
                                  expanded: expanded,
                                  onToggleExpanded: onToggleExpanded,
                                  expandLabel: expanded
                                      ? language.text(
                                          '收起输入框',
                                          'Collapse input',
                                          '入力欄を縮小',
                                        )
                                      : language.text(
                                          '放大输入框',
                                          'Enlarge input',
                                          '入力欄を拡大',
                                        ),
                                  readOnly:
                                      isReplying && !unlockInputWhileReplying,
                                ),
                              ),
                              if (bubbleStyle)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: _attachmentMenu(),
                                ),
                            ],
                          )
                        : TextField(
                            controller: controller,
                            readOnly: isReplying && !unlockInputWhileReplying,
                            minLines: 1,
                            maxLines: 3,
                            textAlignVertical: TextAlignVertical.center,
                            textInputAction: TextInputAction.send,
                            onSubmitted: isReplying ? null : onSubmitted,
                            style: TextStyle(color: foreground),
                            cursorColor: foreground,
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 13,
                              ),
                              hintText: !isReplying
                                  ? language.text(
                                      '和${characterProfile.names.chinese}说点什么…',
                                      'Say something to ${characterProfile.names.english}…',
                                      '${characterProfile.names.japanese}に話しかける…',
                                    )
                                  : language.text(
                                      '${characterProfile.names.chinese}正在回复…',
                                      '${characterProfile.names.english} is replying…',
                                      '${characterProfile.names.japanese}が返信中…',
                                    ),
                              hintStyle: TextStyle(
                                color: foreground.withValues(alpha: .55),
                              ),
                              border: InputBorder.none,
                              suffixIcon: _attachmentMenu(),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                triggerMode: TooltipTriggerMode.manual,
                message: isReplying
                    ? language.text(
                        '停止回复；长按切换输入模式',
                        'Stop response; hold to switch input mode',
                        '返信を停止・長押しで入力モードを切り替え',
                      )
                    : language.text(
                        '发送；长按切换输入模式',
                        'Send; hold to switch input mode',
                        '送信・長押しで入力モードを切り替え',
                      ),
                child: GestureDetector(
                  onLongPress: onToggleNarration,
                  child: _sendSurface(
                    context,
                    IconButton.filled(
                      key: const ValueKey('chat-send-button'),
                      onPressed: isReplying ? onCancel : onSend,
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(46),
                        backgroundColor: bubbleStyle
                            ? Colors.transparent
                            : Theme.of(context).colorScheme.primary,
                        foregroundColor: sendForeground,
                      ),
                      icon: isReplying
                          ? Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox.square(
                                  dimension: 27,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: sendForeground.withValues(
                                      alpha: .70,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.close_rounded, size: 19),
                              ],
                            )
                          : const Icon(Icons.arrow_upward_rounded),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttachmentMenuButton extends StatefulWidget {
  const _AttachmentMenuButton({
    this.bubbleStyle = false,
    this.onSuggestReply,
    this.onContinue,
    this.suggestionController,
    this.continueLabel,
    required this.language,
    required this.liquidGlass,
    required this.enabled,
    required this.onTakePhoto,
    required this.onPickImage,
    required this.onPickFile,
  });

  final AppLanguage language;
  final bool bubbleStyle;
  final VoidCallback? onSuggestReply;
  final VoidCallback? onContinue;
  final AppController? suggestionController;
  final String? continueLabel;
  final bool liquidGlass;
  final bool enabled;
  final VoidCallback onTakePhoto;
  final VoidCallback onPickImage;
  final VoidCallback onPickFile;

  @override
  State<_AttachmentMenuButton> createState() => _AttachmentMenuButtonState();
}

class _AttachmentMenuButtonState extends State<_AttachmentMenuButton>
    with WidgetsBindingObserver {
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  bool get _expanded => _overlayEntry != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    // Width and available space are measured at open time. Reopen at the new
    // anchor after a keyboard, rotation or window-size change.
    if (_expanded) _close();
  }

  void _toggle() {
    if (_expanded) {
      _close();
      return;
    }
    if (!widget.enabled) return;
    final box = context.findRenderObject()! as RenderBox;
    final topRight = box.localToGlobal(Offset(box.size.width, 0));
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeLeft = MediaQuery.paddingOf(context).left;
    final menuWidth = min(240.0, max(1.0, topRight.dx - safeLeft - 8));
    final menuHeight = max(1.0, topRight.dy - safeTop - 8);
    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _close,
            ),
          ),
          CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topRight,
            followerAnchor: Alignment.bottomRight,
            offset: const Offset(0, -8),
            child: Material(
              type: MaterialType.transparency,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: menuWidth,
                  maxHeight: menuHeight,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (AppPlatformCapabilities.supportsPhotoCapture) ...[
                        _AttachmentMenuOption(
                          liquidGlass: widget.liquidGlass,
                          icon: Icons.camera_alt_outlined,
                          label: widget.language.text('拍照', 'Camera', '撮影'),
                          onPressed: () => _select(widget.onTakePhoto),
                        ),
                        const SizedBox(height: 6),
                      ],
                      _AttachmentMenuOption(
                        liquidGlass: widget.liquidGlass,
                        icon: Icons.image_outlined,
                        label: widget.language.text('图片', 'Image', '画像'),
                        onPressed: () => _select(widget.onPickImage),
                      ),
                      const SizedBox(height: 6),
                      _AttachmentMenuOption(
                        liquidGlass: widget.liquidGlass,
                        icon: Icons.description_outlined,
                        label: widget.language.text('文件', 'File', 'ファイル'),
                        onPressed: () => _select(widget.onPickFile),
                      ),
                      if (widget.bubbleStyle) ...[
                        const SizedBox(height: 6),
                        _AttachmentMenuOption(
                          liquidGlass: widget.liquidGlass,
                          icon: Icons.auto_awesome_outlined,
                          label:
                              widget.language.text(
                                '生成建议回复',
                                'Suggest a reply',
                                '返信案を作成',
                              ) +
                              (widget.suggestionController == null
                                  ? ''
                                  : ' (${widget.suggestionController!.suggestionUsesRemaining()})'),
                          onPressed: widget.onSuggestReply == null
                              ? null
                              : () => _select(widget.onSuggestReply!),
                        ),
                        const SizedBox(height: 6),
                        _AttachmentMenuOption(
                          liquidGlass: widget.liquidGlass,
                          icon: Icons.double_arrow_rounded,
                          label:
                              widget.continueLabel ??
                              widget.language.text(
                                '继续对话',
                                'Continue conversation',
                                '会話を続ける',
                              ),
                          onPressed: widget.onContinue == null
                              ? null
                              : () => _select(widget.onContinue!),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
    setState(() {});
  }

  void _select(VoidCallback callback) {
    _close();
    callback();
  }

  void _close() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant _AttachmentMenuButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _expanded) _close();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: IconButton(
        onPressed: widget.enabled ? _toggle : null,
        tooltip: _expanded
            ? widget.language.text(
                '收起附件菜单',
                'Close attachment menu',
                '添付メニューを閉じる',
              )
            : widget.language.text('添加附件', 'Add attachment', '添付を追加'),
        color:
            widget.bubbleStyle &&
                !GlassStyleScope.resolve(context, fallback: widget.liquidGlass)
            ? Theme.of(context).colorScheme.onSurface
            : widget.bubbleStyle &&
                  Theme.of(context).brightness != Brightness.dark
            ? const Color(0xFF203830)
            : Colors.white,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Icon(
            _expanded ? Icons.close_rounded : Icons.add_rounded,
            key: ValueKey(_expanded),
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _AttachmentMenuOption extends StatelessWidget {
  const _AttachmentMenuOption({
    required this.liquidGlass,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final bool liquidGlass;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      liquidGlass: liquidGlass,
      tone: GlassTone.dark,
      borderRadius: BorderRadius.circular(20),
      fallbackColor: Colors.black.withValues(alpha: 0.58),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: SizedBox(
          width: min(240, MediaQuery.sizeOf(context).width - 32),
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: onPressed == null ? Colors.white38 : Colors.white,
                size: 19,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: onPressed == null ? Colors.white38 : Colors.white,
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

class _ConversationSheet extends StatefulWidget {
  const _ConversationSheet({
    required this.messages,
    required this.isReplying,
    required this.language,
    required this.liquidGlass,
  });

  final List<ChatMessage> messages;
  final bool isReplying;
  final AppLanguage language;
  final bool liquidGlass;

  @override
  State<_ConversationSheet> createState() => _ConversationSheetState();
}

class _ConversationSheetState extends State<_ConversationSheet> {
  final _controller = ScrollController();
  bool _showRawOutput = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: GlassSurface(
        liquidGlass: widget.liquidGlass,
        tone: GlassTone.dark,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        fallbackColor: const Color(0xE8201D1B),
        readableText: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white38,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.language.text(
                        '对话记录',
                        'Conversation history',
                        '会話履歴',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: widget.language.text('关闭', 'Close', '閉じる'),
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.language.text(
                        '显示原始输出',
                        'Show raw output',
                        '生の出力を表示',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: _showRawOutput,
                    onChanged: (value) {
                      setState(() => _showRawOutput = value);
                    },
                    activeTrackColor: Colors.white38,
                  ),
                ],
              ),
            ),
            Flexible(
              child: _MessageList(
                messages: widget.messages,
                isReplying: widget.isReplying,
                language: widget.language,
                controller: _controller,
                reverse: true,
                showRawOutput: _showRawOutput,
                glass: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.isReplying,
    required this.language,
    this.controller,
    this.reverse = false,
    this.showRawOutput = false,
    this.glass = false,
  });

  final List<ChatMessage> messages;
  final bool isReplying;
  final AppLanguage language;
  final ScrollController? controller;
  final bool reverse;
  final bool showRawOutput;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      reverse: reverse,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 22),
      itemCount: messages.length + (isReplying ? 1 : 0),
      itemBuilder: (context, index) {
        final isReplyIndicator =
            isReplying && (reverse ? index == 0 : index == messages.length);
        if (isReplyIndicator) {
          return const SizedBox.shrink();
        }
        final messageIndex = reverse
            ? messages.length - 1 - (index - (isReplying ? 1 : 0))
            : index;
        final message = messages[messageIndex];
        if (message.isUser && !showRawOutput) {
          final parts = parseUserComposerParts(message.text);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (parts.narration.isNotEmpty)
                  _NarratorRun(
                    segments: [
                      ChatSegment(
                        speaker: ChatSpeaker.narrator,
                        text: parts.narration,
                      ),
                    ],
                    glass: glass,
                  ),
                if (parts.narration.isNotEmpty &&
                    (parts.speech.isNotEmpty || message.attachments.isNotEmpty))
                  const SizedBox(height: 10),
                if (parts.speech.isNotEmpty || message.attachments.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 520),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: glass
                            ? Colors.white.withValues(alpha: 0.20)
                            : Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (parts.speech.isNotEmpty)
                            Text(
                              parts.speech,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: glass
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onPrimary,
                                height: 1.4,
                              ),
                            ),
                          if (message.attachments.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            _SentAttachmentLabels(
                              attachments: message.attachments,
                              glass: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (parts.bottomNarration.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _NarratorRun(
                    segments: [
                      ChatSegment(
                        speaker: ChatSpeaker.narrator,
                        text: parts.bottomNarration,
                      ),
                    ],
                    glass: glass,
                  ),
                ],
              ],
            ),
          );
        }
        if (!message.isUser && !showRawOutput) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              margin: const EdgeInsets.symmetric(vertical: 5),
              child: _SeparatedAssistantMessage(
                response: message.displayText,
                translationOnly: false,
                language: language,
                attachments: message.attachments,
                glass: glass,
              ),
            ),
          );
        }
        return Align(
          alignment: message.isUser
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: message.isUser
                  ? (glass
                        ? Colors.white.withValues(alpha: 0.20)
                        : Theme.of(context).colorScheme.primary)
                  : (glass
                        ? Colors.black.withValues(alpha: 0.18)
                        : const Color(0xFFE7E4DD)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                message.isUser && !showRawOutput
                    ? _UserComposerBody(text: message.text, glass: glass)
                    : Text(
                        message.isUser
                            ? message.text
                            : conversationTextForAssistantResponse(
                                message.text,
                                showRawOutput: true,
                              ),
                        style: TextStyle(
                          color: glass ? Colors.white : const Color(0xFF262521),
                          height: 1.4,
                        ),
                      ),
                if (message.attachments.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  _SentAttachmentLabels(
                    attachments: message.attachments,
                    glass: glass || message.isUser,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
