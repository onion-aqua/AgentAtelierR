import 'dart:convert';
import 'dart:math';

import 'character_gesture_schema.dart';
import 'character_motion_dynamics.dart';

/// The gesture resource's authored dialogue behavior.
///
/// Animation names are kept verbatim: some eye/mouth names are stems and must
/// be resolved against the active skeleton before they can be played.
class CharacterResourceBehavior {
  const CharacterResourceBehavior._(
    this.profiles, {
    this.fixedBasePoseMode = true,
    this.lockSittingAxis = true,
    this.transitions,
    this.windAnimationPrefix = 'effect_wind',
    this.restGroupsBySitting = const {},
    this.intensityProfiles = const {},
    this.effectAnimations = const {},
    this.poseTypeTransitions = const {},
    this.fingerTracking = const CharacterFingerTracking(),
    this.lipSyncClosure = const CharacterLipSyncClosure(),
    this.expressionInterval,
  });

  final Map<String, CharacterResourceEmotionProfile> profiles;
  final Map<String, String> effectAnimations;
  final Map<String, Map<String, CharacterResourceEmotionProfile>>
  intensityProfiles;

  CharacterResourceEmotionProfile? profile(String emotion, String intensity) =>
      intensityProfiles[emotion]?[intensity] ?? profiles[emotion];
  final bool fixedBasePoseMode;
  final bool lockSittingAxis;
  final CharacterMotionTransitions? transitions;
  final String windAnimationPrefix;
  final Map<String, String> restGroupsBySitting;
  final Map<String, Map<String, double>> poseTypeTransitions;
  final CharacterFingerTracking fingerTracking;
  final CharacterLipSyncClosure lipSyncClosure;
  final ({double minimum, double maximum})? expressionInterval;

  String? choosePoseType(
    List<String> available,
    String? previous,
    Random random,
  ) {
    if (available.isEmpty) return null;
    final source = available.contains(previous) ? previous! : available.first;
    final transitions = poseTypeTransitions[source];
    if (transitions == null) return source;
    final weights = [for (final id in available) transitions[id] ?? 0.0];
    final total = weights.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) return source;
    var ticket = random.nextDouble() * total;
    for (var index = 0; index < available.length; index++) {
      ticket -= weights[index];
      if (ticket < 0) return available[index];
    }
    return available.last;
  }

  factory CharacterResourceBehavior.parse(String source) {
    Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      return const CharacterResourceBehavior._({});
    }
    final root = normalizeCharacterGestureData(_map(decoded));
    final gesture = _map(root['emotionalGesture']);
    final emotions = _map(gesture['EmotionProfilesV4']);
    final config = _map(root['projectConfig']);
    final closedEye = _text(config['closedEyeAnimation']);
    final reroll = _map(_map(config['vap'])['reroll']);
    final expressionTiming = _map(reroll['expression']);
    final minimum = _number(expressionTiming['minSeconds']);
    final maximum = _number(expressionTiming['maxSeconds']);
    // Schema 5 keeps the eye sequence in FaceGroups, including in previously
    // packed profiles. The projected expression id identifies its source row.
    final eyeSequences = <String, ({String rest, int repeats})>{};
    for (final entry in _list(gesture['FaceGroups'])) {
      final row = _map(entry);
      final rest = _text(row['EyeOpenAfterRepeat']);
      final repeats = _number(row['EyeOpenRepeatCount'])?.toInt() ?? 0;
      if (rest.isNotEmpty && repeats > 0) {
        eyeSequences['${row['GroupId']}:${row['VariantIndex'] ?? 0}'] = (
          rest: rest,
          repeats: repeats,
        );
      }
    }
    final result = <String, CharacterResourceEmotionProfile>{};
    final variants = <String, Map<String, CharacterResourceEmotionProfile>>{};
    for (final entry in emotions.entries) {
      final name = entry.key.trim().toLowerCase();
      final data = _map(entry.value);
      if (name.isEmpty || data.isEmpty) continue;
      variants[name] = Map.unmodifiable({
        for (final level in ['weak', 'normal', 'strong'])
          if (_map(data['intensityProfiles']).containsKey(level))
            level: CharacterResourceEmotionProfile._parse(
              data,
              closedEye,
              eyeSequences,
              level,
            ),
      });
      result[name] =
          variants[name]!['normal'] ??
          CharacterResourceEmotionProfile._parse(data, closedEye, eyeSequences);
    }
    return CharacterResourceBehavior._(
      Map.unmodifiable(result),
      intensityProfiles: Map.unmodifiable(variants),
      expressionInterval:
          minimum != null &&
              minimum > 0 &&
              maximum != null &&
              maximum >= minimum
          ? (minimum: minimum, maximum: maximum)
          : null,
      effectAnimations: Map.unmodifiable({
        for (final entry in _map(config['fxOnAnimNames']).entries)
          if (entry.value is String) entry.key: entry.value as String,
      }),
      fixedBasePoseMode: config['fixedBasePoseMode'] != false,
      lockSittingAxis: config['lockSittingAxis'] != false,
      transitions: CharacterMotionTransitions(root),
      restGroupsBySitting: {
        for (final entry in _map(
          _map(_map(config['armInOutPartConfig'])['idleGroupIds'])['byPosture'],
        ).entries)
          if (entry.value is String) entry.key: entry.value as String,
      },
      poseTypeTransitions: {
        for (final row in _list(gesture['PoseTypeSets']))
          if (_text(_map(row)['previousId']).isNotEmpty)
            _text(_map(row)['previousId']): {
              for (final candidate in _list(gesture['PoseTypeSets']))
                if (_text(_map(candidate)['previousId']) ==
                        _text(_map(row)['previousId']) &&
                    _text(_map(candidate)['newId']).isNotEmpty &&
                    _weight(_map(candidate)) > 0)
                  _text(_map(candidate)['newId']): _weight(_map(candidate)),
            },
      },
      fingerTracking: CharacterFingerTracking.fromConfig(config),
      lipSyncClosure: CharacterLipSyncClosure.fromConfig(
        _map(config['lipSyncClosure']),
      ),
      windAnimationPrefix: _text(config['windAnimationPrefix']).isEmpty
          ? 'effect_wind'
          : _text(config['windAnimationPrefix']),
    );
  }
}

class CharacterLipSyncClosure {
  const CharacterLipSyncClosure({
    this.enabled = false,
    this.ratio = 0.1,
    this.dipThreshold = 0.1,
    this.minHoldMs = 50,
    this.refWindowMs = 500,
    this.rmsCeiling = 1,
    this.opennessFloorDb = -40,
    this.opennessCeilingDb = -3,
    this.opennessOutputScale = 1,
    this.attackMs = 20,
    this.releaseMs = 60,
    this.crossfadeMs = 60,
  });

  final bool enabled;
  final double ratio;
  final double dipThreshold;
  final double minHoldMs;
  final double refWindowMs;
  final double rmsCeiling;
  final double opennessFloorDb;
  final double opennessCeilingDb;
  final double opennessOutputScale;
  final double attackMs;
  final double releaseMs;
  final double crossfadeMs;

  factory CharacterLipSyncClosure.fromConfig(Map<String, Object?> data) =>
      CharacterLipSyncClosure(
        enabled: data['enabled'] == true,
        ratio: _nonNegative(data['ratio'], 0.1),
        dipThreshold: _nonNegative(data['dipThreshold'], 0.1),
        minHoldMs: _nonNegative(data['minHoldMs'], 50),
        refWindowMs: _positive(data['refWindowMs'], 500),
        rmsCeiling: _positive(data['rmsCeiling'], 1),
        opennessFloorDb: _number(data['opennessFloorDb']) ?? -40,
        opennessCeilingDb: _number(data['opennessCeilingDb']) ?? -3,
        opennessOutputScale: _nonNegative(data['opennessOutputScale'], 1),
        attackMs: _positive(data['opennessAttackMs'], 20),
        releaseMs: _positive(data['opennessReleaseMs'], 60),
        crossfadeMs: _positive(data['crossfadeMs'], 60),
      );
}

class CharacterFingerTracking {
  const CharacterFingerTracking({
    this.centerBone = 'rig_face',
    this.maxRange = 514.7,
    this.delay = 0.1,
    this.headScale = 1,
    this.bodyScale = 1,
    this.headThreshold = 0,
    this.bodyThreshold = 0,
  });

  final String centerBone;
  final double maxRange;
  final double delay;
  final double headScale;
  final double bodyScale;
  final double headThreshold;
  final double bodyThreshold;

  factory CharacterFingerTracking.fromConfig(Map<String, Object?> config) =>
      CharacterFingerTracking(
        centerBone: _text(config['fingerTrackCenterBone']).isEmpty
            ? 'rig_face'
            : _text(config['fingerTrackCenterBone']),
        maxRange: _positive(config['fingerTrackMaxRange'], 514.7),
        delay: _positive(config['fingerTrackDelay'], 0.1),
        headScale: _nonNegative(config['fingerTrackHeadScale'], 1),
        bodyScale: _nonNegative(config['fingerTrackBodyScale'], 1),
        headThreshold: _nonNegative(config['fingerTrackHeadThreshold'], 0),
        bodyThreshold: _nonNegative(config['fingerTrackBodyThreshold'], 0),
      );
}

class CharacterResourceEmotionProfile {
  const CharacterResourceEmotionProfile._({
    this.hasEffectSets = false,
    this.effectSets = const [],
    this.effectSetWeights = const [],
    required this.expressionSets,
    required this.basePoses,
    required this.mixDurationEye,
    required this.mixDurationEyebrow,
    required this.lipSyncScrubClip,
    required this.baseAnimTimeScale,
    required this.mixDurationMin,
    required this.mixDurationMax,
    required this.poseRerollIntervalMin,
    required this.poseRerollIntervalMax,
    required this.fixedGestureBindingsByAttitude,
  });

  final List<ResourceExpressionSet> expressionSets;
  final List<List<String>> effectSets;
  final bool hasEffectSets;
  final List<double> effectSetWeights;
  final List<ResourceBasePose> basePoses;
  final double mixDurationEye;
  final double mixDurationEyebrow;
  final String? lipSyncScrubClip;
  final double baseAnimTimeScale;
  final double mixDurationMin;
  final double mixDurationMax;
  final double poseRerollIntervalMin;
  final double poseRerollIntervalMax;
  final Map<String, List<ResourceAttitudeBinding>>
  fixedGestureBindingsByAttitude;

  List<String> chooseEffects(Random random) {
    if (effectSets.isEmpty) return const [];
    final index = chooseResourceWeighted<int>(
      List.generate(effectSets.length, (index) => index),
      (index) => effectSetWeights[index],
      random,
    );
    return index == null ? const [] : effectSets[index];
  }

  ResourceExpressionSet? chooseExpression(
    Random random, {
    required bool Function(ResourceExpressionSet) isPlayable,
    ResourceExpressionSet? previous,
  }) {
    final available = expressionSets.where(isPlayable).toList();
    final alternatives = previous == null
        ? available
        : available
              .where((face) => face.restingPose != previous.restingPose)
              .toList();
    return chooseResourceWeighted(
      alternatives.isEmpty ? available : alternatives,
      (face) => face.weight,
      random,
    );
  }

  factory CharacterResourceEmotionProfile._parse(
    Map<String, Object?> data,
    String closedEyeFallback,
    Map<String, ({String rest, int repeats})> eyeSequences, [
    String intensity = 'normal',
  ]) {
    final normal = _map(_map(data['intensityProfiles'])[intensity]);
    final expressions = <ResourceExpressionSet>[];
    for (final value in _list(normal['expressionSets'])) {
      final row = _map(value);
      final expression = ResourceExpressionSet._parse(
        row,
        closedEyeFallback,
        eyeSequences[_text(row['id'])],
      );
      if (expression != null) expressions.add(expression);
    }
    // Base fields provide a conservative fallback only when no complete
    // expression was authored. Never mix components from different sets.
    if (expressions.isEmpty && _list(normal['expressionSets']).isEmpty) {
      final base = ResourceExpressionSet._parse({
        'id': 'base',
        'eyeOpen': normal['eyeBase'],
        'eyebrow': normal['eyebrowBase'],
        'mouth': normal['mouthBase'],
      }, closedEyeFallback);
      if (base != null) expressions.add(base);
    }
    final poses = <ResourceBasePose>[];
    for (final value in _list(normal['basePoses'])) {
      final pose = ResourceBasePose._parse(_map(value));
      if (pose != null) poses.add(pose);
    }
    final attitudes = <String, List<ResourceAttitudeBinding>>{};
    for (final entry in _map(data['fixedGestureBindingsByAttitude']).entries) {
      final attitude = entry.key.trim().toLowerCase();
      if (attitude.isEmpty) continue;
      final bindings = <ResourceAttitudeBinding>[];
      for (final value in _list(entry.value)) {
        final binding = ResourceAttitudeBinding._parse(_map(value), attitude);
        if (binding != null) bindings.add(binding);
      }
      attitudes[attitude] = List.unmodifiable(bindings);
    }
    final mixMin = _nonNegative(data['mixDurationMin'], 1);
    final mixMax = _nonNegative(data['mixDurationMax'], 2);
    final rerollMin = _positive(normal['poseRerollIntervalMin'], 5);
    final rerollMax = _positive(normal['poseRerollIntervalMax'], 8);
    final lipSync = _text(data['lipSyncScrubClip']);
    final effects = _list(normal['effectSets'])
        .map(_map)
        .where((value) => _weight(value) > 0)
        .toList();
    return CharacterResourceEmotionProfile._(
      hasEffectSets: normal['effectSets'] is List,
      effectSets: List.unmodifiable([
        for (final value in effects)
          List<String>.unmodifiable(_strings(value['names'])),
      ]),
      effectSetWeights: List.unmodifiable(effects.map(_weight)),
      expressionSets: List.unmodifiable(expressions),
      basePoses: List.unmodifiable(poses),
      mixDurationEye: _nonNegative(normal['mixDurationEye'], 0.45),
      mixDurationEyebrow: _nonNegative(normal['mixDurationEyebrow'], 0.45),
      lipSyncScrubClip: lipSync.isEmpty ? null : lipSync,
      baseAnimTimeScale: _positive(data['baseAnimTimeScale'], 1),
      mixDurationMin: min(mixMin, mixMax),
      mixDurationMax: max(mixMin, mixMax),
      poseRerollIntervalMin: min(rerollMin, rerollMax),
      poseRerollIntervalMax: max(rerollMin, rerollMax),
      fixedGestureBindingsByAttitude: Map.unmodifiable(attitudes),
    );
  }
}

class ResourceExpressionSet {
  const ResourceExpressionSet({
    required this.id,
    required this.eyeOpen,
    required this.eyeClosed,
    required this.eyebrow,
    required this.mouth,
    this.weight = 1,
    this.lipSyncScrubClip,
    this.eyeOpenAfterRepeat,
    this.eyeOpenRepeatCount = 0,
  });

  final String id;
  final String eyeOpen;
  final String eyeClosed;
  final String eyebrow;
  final String mouth;
  final double weight;
  final String? lipSyncScrubClip;
  final String? eyeOpenAfterRepeat;
  final int eyeOpenRepeatCount;
  (String, String, String) get restingPose =>
      (eyeOpenAfterRepeat ?? eyeOpen, eyebrow, mouth);

  static ResourceExpressionSet? _parse(
    Map<String, Object?> data,
    String closedEyeFallback, [
    ({String rest, int repeats})? sourceSequence,
  ]) {
    final eye = _text(data['eyeOpen']);
    final brow = _text(data['eyebrow']);
    final mouth = _text(data['mouth']);
    final weight = _weight(data);
    if (eye.isEmpty || brow.isEmpty || mouth.isEmpty || weight <= 0) {
      return null;
    }
    final closedEye = _text(data['eyeClosed']);
    final rest = sourceSequence?.rest ?? _text(data['eyeOpenAfterRepeat']);
    final repeats =
        sourceSequence?.repeats ??
        _number(data['eyeOpenRepeatCount'])?.toInt() ??
        0;
    return ResourceExpressionSet(
      id: _text(data['id']),
      eyeOpen: eye,
      eyeClosed: closedEye.isEmpty ? closedEyeFallback : closedEye,
      eyebrow: brow,
      mouth: mouth,
      eyeOpenAfterRepeat: rest.isNotEmpty && repeats > 0 ? rest : null,
      eyeOpenRepeatCount: repeats,
      weight: weight,
      lipSyncScrubClip: _text(data['lipSyncScrubClip']).isEmpty
          ? null
          : _text(data['lipSyncScrubClip']),
    );
  }
}

class ResourceBasePose {
  const ResourceBasePose({
    required this.id,
    this.weight = 1,
    this.poseTypeIds = const [],
    this.applicableSittingIds = const [],
  });

  final String id;

  /// This is the pose's explicit weight, not a PoseTypeSets transition weight.
  final double weight;
  final List<String> poseTypeIds;
  final List<String> applicableSittingIds;

  bool supportsSitting(String sittingId) =>
      applicableSittingIds.isEmpty || applicableSittingIds.contains(sittingId);

  static ResourceBasePose? _parse(Map<String, Object?> data) {
    final id = _text(data['id']);
    final weight = _weight(data);
    if (id.isEmpty || weight <= 0) return null;
    return ResourceBasePose(
      id: id,
      weight: weight,
      poseTypeIds: _strings(data['poseTypeIds']),
      applicableSittingIds: _strings(data['applicableSittingIds']),
    );
  }
}

class ResourceAttitudeBinding {
  const ResourceAttitudeBinding({
    required this.attitude,
    required this.oneShotAnimation,
    required this.fixedGestureId,
    required this.eye,
    this.weight = 1,
  });

  final String attitude;
  final String oneShotAnimation;
  final String fixedGestureId;
  final String eye;
  final double weight;

  static ResourceAttitudeBinding? _parse(
    Map<String, Object?> data,
    String attitude,
  ) {
    final animation = _text(data['oneShotAnimation']);
    final gesture = _text(data['fixedGestureId']);
    final weight = _weight(data);
    if ((animation.isEmpty && gesture.isEmpty) || weight <= 0) return null;
    return ResourceAttitudeBinding(
      attitude: attitude,
      oneShotAnimation: animation,
      fixedGestureId: gesture,
      eye: _text(data['eye']),
      weight: weight,
    );
  }
}

/// Returns null for no eligible entries. Zero weights remain disabled, even
/// when every entry is disabled. The caller may filter skeleton compatibility
/// before passing candidates to this function.
T? chooseResourceWeighted<T>(
  Iterable<T> items,
  double Function(T item) weightOf,
  Random random,
) {
  final candidates = <(T, double)>[];
  var maximum = 0.0;
  for (final item in items) {
    final weight = weightOf(item);
    if (!weight.isFinite || weight <= 0) continue;
    candidates.add((item, weight));
    maximum = max(maximum, weight);
  }
  if (candidates.isEmpty) return null;
  // Normalize before summing so valid, very large weights cannot overflow.
  final total = candidates.fold<double>(
    0,
    (sum, item) => sum + item.$2 / maximum,
  );
  var draw = random.nextDouble() * total;
  for (final candidate in candidates) {
    draw -= candidate.$2 / maximum;
    if (draw < 0) return candidate.$1;
  }
  return candidates.last.$1;
}

Map<String, Object?> _map(Object? value) => value is Map
    ? {
        for (final entry in value.entries)
          if (entry.key is String) entry.key as String: entry.value,
      }
    : const {};

List<Object?> _list(Object? value) => value is List ? value : const [];

String _text(Object? value) => value is String ? value.trim() : '';

List<String> _strings(Object? value) =>
    List.unmodifiable(_list(value).map(_text).where((item) => item.isNotEmpty));

double? _number(Object? value) {
  final result = value is num
      ? value.toDouble()
      : value is String
      ? double.tryParse(value.trim())
      : null;
  return result != null && result.isFinite ? result : null;
}

double _weight(Map<String, Object?> data) =>
    data.containsKey('weight') ? max(0, _number(data['weight']) ?? 0) : 1;

double _nonNegative(Object? value, double fallback) {
  final number = _number(value);
  return number != null && number >= 0 ? number : fallback;
}

double _positive(Object? value, double fallback) {
  final number = _number(value);
  return number != null && number > 0 ? number : fallback;
}
