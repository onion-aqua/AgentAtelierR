import 'dart:convert';
import 'dart:math';

/// Projects authored VAP tables onto the application's three expression levels.
/// The source tables remain available alongside the controller-facing fields.
String normalizeCharacterGestureSchema(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  final normalized = normalizeCharacterGestureData(root);
  return identical(root, normalized) ? source : jsonEncode(normalized);
}

Map<String, dynamic> normalizeCharacterGestureData(Map<String, dynamic> root) {
  final sourceGesture = _map(root['emotionalGesture']);
  final profiles = _map(sourceGesture['EmotionProfilesV4']);
  if (sourceGesture['CandidateRegistrations'] is! List ||
      sourceGesture['ReactionDefs'] is! List ||
      profiles.values.every(
        (value) => _map(value)['intensityProfiles'] is Map,
      )) {
    return root;
  }
  final gesture = Map<String, dynamic>.of(sourceGesture);
  final config = Map<String, dynamic>.of(_map(root['projectConfig']));
  final registrations = _rows(gesture['CandidateRegistrations']);
  final regions = <String, List<Map<String, dynamic>>>{};
  for (final row in _rows(gesture['VapRegions'])) {
    regions.putIfAbsent(_text(row['RegistrationId']), () => []).add(row);
  }
  final parts = {
    for (final row in _rows(gesture['FacePartDefs'])) _text(row['PartId']): row,
  };
  final faces = _rows(gesture['FaceGroups']);
  final basePoses = _rows(gesture['BasePoses']);
  final poseIds = basePoses.map((row) => _text(row['BasePoseId'])).toSet();
  final motionWeights = <String, double>{};
  for (final row in _rows(gesture['MotionGroups'])) {
    motionWeights[_text(row['GroupId'])] = _number(row['GroupWeight'], 1);
  }
  final gazeProfiles = _rows(gesture['GazeProfiles']);
  final eyeModes = _rows(gesture['GazeEyeModes']);
  final vap = _map(config['vap']);
  final poseReroll = _map(_map(vap['reroll'])['pose']);
  final timeScale = _map(vap['timeScale']);

  Map<String, double> weights(
    String channel,
    List<double> point, {
    String pose = '',
  }) {
    final result = <String, double>{};
    for (final registration in registrations) {
      if (registration['Channel'] != channel) continue;
      final target = _text(registration['TargetId']);
      final boundPose = _text(registration['BasePoseId']);
      final multiplier = max(0.0, _number(registration['WeightMultiplier'], 1));
      var weight = 0.0;
      if (boundPose.isEmpty || boundPose == pose) {
        if (registration['Eligibility'] == 'always') {
          weight = multiplier;
        } else if (registration['Eligibility'] == 'regions') {
          for (final region
              in regions[_text(registration['RegistrationId'])] ??
                  const <Map<String, dynamic>>[]) {
            var distance = 0.0;
            for (var axis = 0; axis < 3; axis++) {
              final key = const ['V', 'A', 'P'][axis];
              final radius = _number(
                region['Radius$key'],
                _number(vap['defaultRadius$key'], key == 'P' ? .35 : .3),
              );
              final delta = point[axis] - _number(region['Center$key'], 0);
              if (radius <= 0) {
                if (delta != 0) distance = double.infinity;
              } else {
                distance += pow(delta / radius, 2);
              }
            }
            if (distance <= 1) {
              weight +=
                  multiplier * max(0, _number(region['RegionMultiplier'], 1));
            }
          }
        }
      }
      if (motionWeights.containsKey(target)) {
        weight *= max(0, motionWeights[target]!);
      }
      result.update(target, (old) => old + weight, ifAbsent: () => weight);
    }
    return result;
  }

  final generated = Map<String, dynamic>.of(profiles);
  for (final reaction in _rows(gesture['ReactionDefs'])) {
    final emotion = _text(reaction['ReactionType']);
    if (emotion.isEmpty) continue;
    final profile = Map<String, dynamic>.of(_map(profiles[emotion]));
    if (profile['intensityProfiles'] is Map) continue;
    final levels = <String, dynamic>{};
    final bands = <String, dynamic>{};
    final defaultScrubs = <String, double>{};
    final anchor = [
      _number(reaction['AnchorV'], 0),
      _number(reaction['AnchorA'], 0),
      _number(reaction['AnchorP'], 0),
    ];
    for (final (level, band, scaleKey, fallbackScale) in const [
      ('weak', 'low', 'IntensityScaleWeak', .4),
      ('normal', 'mid', 'IntensityScaleNormal', .7),
      ('strong', 'high', 'IntensityScaleStrong', 1.0),
    ]) {
      final scale = _number(reaction[scaleKey], fallbackScale);
      final point = anchor.map((value) => value * scale).toList();
      final expressionWeights = weights('expression', point);
      final expressions = <Map<String, dynamic>>[];
      for (final face in faces) {
        final weight =
            (expressionWeights[_text(face['GroupId'])] ?? 0) *
            max(0, _number(face['VariantWeight'], 1));
        if (weight <= 0) continue;
        final mouth = _text(face['Mouth']);
        final scrub = _text(parts[mouth]?['LipSyncScrubClip']);
        expressions.add({
          'id': '${face['GroupId']}:${face['VariantIndex'] ?? 0}',
          'eyeOpen': face['EyeOpen'],
          'eyeClosed': face['EyeClosed'],
          'eyebrow': face['Eyebrow'],
          'mouth': mouth,
          'weight': weight,
          if (scrub.isNotEmpty) 'lipSyncScrubClip': scrub,
        });
        if (level == 'normal' && scrub.isNotEmpty) {
          defaultScrubs.update(
            scrub,
            (old) => old + weight,
            ifAbsent: () => weight,
          );
        }
      }
      final poseWeights = weights('basePose', point);
      final effectWeights = weights('effect', point);
      final armsByPose = {
        for (final pose in ['', ...poseIds])
          pose: weights('arms', point, pose: pose),
      };
      final torsoByPose = {
        for (final pose in ['', ...poseIds])
          pose: weights('torsoWaist', point, pose: pose),
      };
      levels[level] = {
        'expressionSets': expressions,
        'basePoses': [
          for (final pose in basePoses)
            if ((poseWeights[_text(pose['BasePoseId'])] ?? 0) > 0)
              {
                'id': pose['BasePoseId'],
                'weight': poseWeights[_text(pose['BasePoseId'])],
                'poseTypeIds': [pose['BasePoseId']],
                'applicableSittingIds': _csv(pose['ApplicableSittingIDs']),
              },
        ],
        'effectSets': [
          for (final entry in effectWeights.entries)
            if (entry.value > 0 && parts[entry.key]?['Channel'] == 'effect')
              {
                'names': [entry.key],
                'weight': entry.value,
              },
        ],
        'armGroupWeightsByPoseType': armsByPose,
        'mixDurationEye': _number(reaction['MixEye'], .45),
        'mixDurationEyebrow': _number(reaction['MixEyebrow'], .45),
        'poseRerollIntervalMin': _number(poseReroll['minSeconds'], 5),
        'poseRerollIntervalMax': _number(poseReroll['maxSeconds'], 8),
      };
      final gazeWeights = weights('gaze', point);
      Map<String, dynamic>? gaze;
      var bestGaze = 0.0;
      for (final row in gazeProfiles) {
        final weight = gazeWeights[_text(row['ProfileId'])] ?? 0;
        if (row['TensionLevel'] == band && weight > bestGaze) {
          gaze = row;
          bestGaze = weight;
        }
      }
      bands[band] = {
        'torsoWaistGroupWeightsByPoseType': torsoByPose,
        'gaze': {
          'eyeModeEntries': [
            if (gaze != null)
              for (final mode in eyeModes)
                if (mode['ProfileId'] == gaze['ProfileId'] &&
                    mode['TensionLevel'] == band)
                  {
                    'mode': mode['Mode'],
                    'weight': _number(mode['Weight'], 0),
                    'animationSpeed': _number(mode['AnimationSpeed'], 1),
                    'durationSeconds': _number(mode['DurationSeconds'], 1),
                    'intervalSeconds': _number(mode['IntervalSeconds'], 3),
                    'jitterSeconds': _number(mode['JitterSeconds'], 0),
                  },
          ],
          if (gaze != null) ...{
            'motionModifiers': {
              for (final key in [
                'springDampingScale',
                'springFrequencyScale',
                'strengthScale',
                'tempoScale',
              ])
                key: _number(gaze[key], 1),
            },
            'tremor': {
              'enabled':
                  gaze['TremorEnabled'] == true ||
                  gaze['TremorEnabled'] == 'true',
              'amplitude': _number(gaze['TremorAmplitude'], 0),
              'frequency': _number(gaze['TremorFrequency'], 0),
            },
          },
        },
      };
    }
    final defaultScrub = defaultScrubs.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    generated[emotion] = {
      ...profile,
      'id': emotion,
      'intensityProfiles': levels,
      'tensionProfiles': bands,
      if (defaultScrub.isNotEmpty) 'lipSyncScrubClip': defaultScrub.first.key,
      'mixDurationMin': _number(config['mixDurationMin'], 1),
      'mixDurationMax': _number(config['mixDurationMax'], 2),
      'baseAnimTimeScale':
          (1 +
                  _number(timeScale['kA'], .35) *
                      anchor[1] *
                      _number(reaction['IntensityScaleNormal'], .7))
              .clamp(
                _number(timeScale['min'], .7),
                _number(timeScale['max'], 1.3),
              ),
    };
  }
  gesture['EmotionProfilesV4'] = generated;
  config.putIfAbsent(
    'fxOnAnimNames',
    () => {
      for (final entry in parts.entries)
        if (entry.value['Channel'] == 'effect') entry.key: entry.key,
    },
  );
  config.putIfAbsent(
    'fxOffAnimNames',
    () => {
      for (final entry in parts.entries)
        if (entry.value['Channel'] == 'effect')
          entry.key: entry.value['OffClip'],
    },
  );
  return {...root, 'projectConfig': config, 'emotionalGesture': gesture};
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};
List<Map<String, dynamic>> _rows(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList()
    : const [];
String _text(Object? value) => value is String ? value.trim() : '';
double _number(Object? value, double fallback) {
  final parsed = value is num ? value.toDouble() : double.tryParse('$value');
  return parsed != null && parsed.isFinite ? parsed : fallback;
}

List<String> _csv(Object? value) =>
    _text(value)
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
