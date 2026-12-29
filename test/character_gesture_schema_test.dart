import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/character_appearance.dart';
import 'package:ryza_chat_mvp/src/character_expression.dart';
import 'package:ryza_chat_mvp/src/character_gesture_schema.dart';
import 'package:ryza_chat_mvp/src/character_idle_behavior.dart';
import 'package:ryza_chat_mvp/src/character_resource_behavior.dart';
import 'package:ryza_chat_mvp/src/character_speech_driver.dart';

Map<String, dynamic> fixture() => {
  'projectConfig': {
    'closedEyeAnimation': 'closed',
    'vap': {
      'reroll': {
        'pose': {'minSeconds': 6, 'maxSeconds': 9},
      },
    },
  },
  'emotionalGesture': {
    'EmotionProfilesV4': {
      'happy': {'id': 'happy'},
    },
    'ReactionDefs': [
      {
        'ReactionType': 'happy',
        'AnchorV': '1',
        'AnchorA': '0',
        'AnchorP': '0',
        'IntensityScaleWeak': '.4',
        'IntensityScaleNormal': '.7',
        'IntensityScaleStrong': '1',
        'MixEye': '.32',
        'MixEyebrow': '.53',
      },
    ],
    'FaceGroups': [
      for (final level in ['weak', 'normal', 'strong'])
        {
          'GroupId': 'face_$level',
          'EyeOpen': 'eye_$level',
          'EyeClosed': 'closed',
          'Eyebrow': 'brow_$level',
          'Mouth': 'mouth_$level',
          'VariantIndex': '0',
          'VariantWeight': '2',
        },
    ],
    'FacePartDefs': [
      for (final level in ['weak', 'normal', 'strong'])
        {
          'PartId': 'mouth_$level',
          'Channel': 'mouth',
          'LipSyncScrubClip': 'scrub_$level',
        },
      {
        'PartId': 'blush_on',
        'Channel': 'effect',
        'EffectGroup': 'blush',
        'OffClip': 'blush_off',
      },
      {
        'PartId': 'tear_on',
        'Channel': 'effect',
        'EffectGroup': 'tear',
        'OffClip': 'tear_off',
      },
    ],
    'BasePoses': [
      {'BasePoseId': 'pose_a', 'ApplicableSittingIDs': 'sitting_normal'},
      {'BasePoseId': 'pose_b', 'ApplicableSittingIDs': 'sitting_agura'},
    ],
    'MotionGroups': [
      {
        'GroupId': 'arm',
        'GroupWeight': '.5',
        'AnimName_1': 'arm_clip',
        'OccupancyLetters': 'F',
      },
      {
        'GroupId': 'disabled_arm',
        'GroupWeight': '0',
        'AnimName_1': 'disabled_clip',
        'OccupancyLetters': 'F',
      },
      {
        'GroupId': 'sway',
        'GroupWeight': '1',
        'AnimName_1': 'sway_clip',
        'OccupancyLetters': 'E',
      },
    ],
    'SittingSets': [
      {'previousId': 'sitting_normal', 'newId': 'sitting_agura', 'weight': 0},
    ],
    'SittingMandatorySlots': [
      {'SittingId': 'sitting_agura', 'SlotId': 'leg'},
    ],
    'CandidateRegistrations': [
      for (final level in ['weak', 'normal', 'strong'])
        {
          'RegistrationId': level,
          'Channel': 'expression',
          'TargetId': 'face_$level',
          'Eligibility': 'regions',
          'WeightMultiplier': '3',
        },
      {
        'RegistrationId': 'pose_a',
        'Channel': 'basePose',
        'TargetId': 'pose_a',
        'Eligibility': 'always',
        'WeightMultiplier': '1',
      },
      {
        'RegistrationId': 'pose_b',
        'Channel': 'basePose',
        'TargetId': 'pose_b',
        'Eligibility': 'always',
        'WeightMultiplier': '1',
      },
      {
        'RegistrationId': 'arm',
        'BasePoseId': 'pose_a',
        'Channel': 'arms',
        'TargetId': 'arm',
        'Eligibility': 'always',
        'WeightMultiplier': '4',
      },
      {
        'RegistrationId': 'disabled',
        'Channel': 'arms',
        'TargetId': 'disabled_arm',
        'Eligibility': 'always',
        'WeightMultiplier': '1',
      },
      {
        'RegistrationId': 'sway',
        'Channel': 'torsoWaist',
        'TargetId': 'sway',
        'Eligibility': 'always',
        'WeightMultiplier': '1',
      },
      {
        'RegistrationId': 'gaze',
        'Channel': 'gaze',
        'TargetId': 'gaze_happy',
        'Eligibility': 'always',
        'WeightMultiplier': '1',
      },
      {
        'RegistrationId': 'blush',
        'Channel': 'effect',
        'TargetId': 'blush_on',
        'Eligibility': 'always',
        'WeightMultiplier': '1',
      },
      {
        'RegistrationId': 'tear',
        'Channel': 'effect',
        'TargetId': 'tear_on',
        'Eligibility': 'always',
        'WeightMultiplier': '9',
      },
    ],
    'VapRegions': [
      for (final (level, center) in [
        ('weak', '.4'),
        ('normal', '.7'),
        ('strong', '1'),
      ])
        {
          'RegistrationId': level,
          'CenterV': center,
          'CenterA': '0',
          'CenterP': '0',
          'RadiusV': '.05',
          'RadiusA': '.05',
          'RadiusP': '.05',
          'RegionMultiplier': '2',
        },
    ],
    'GazeProfiles': [
      for (final band in ['low', 'mid', 'high'])
        {
          'ProfileId': 'gaze_happy',
          'TensionLevel': band,
          'strengthScale': '.8',
          'tempoScale': '1.2',
          'TremorEnabled': 'false',
        },
    ],
    'GazeEyeModes': [
      for (final band in ['low', 'mid', 'high'])
        {
          'ProfileId': 'gaze_happy',
          'TensionLevel': band,
          'Mode': 'blink',
          'Weight': '.8',
          'IntervalSeconds': '4',
          'JitterSeconds': '1',
          'AnimationSpeed': '1.3',
        },
    ],
  },
};

void main() {
  test('three intensity anchors select complete authored face tuples and mouth scrubs', () {
    final source = jsonEncode(fixture());
    final behavior = CharacterResourceBehavior.parse(source);
    for (final level in ['weak', 'normal', 'strong']) {
      final profile = behavior.profile('happy', level)!;
      final face = profile.expressionSets.single;
      expect(
        [face.eyeOpen, face.eyeClosed, face.eyebrow, face.mouth],
        ['eye_$level', 'closed', 'brow_$level', 'mouth_$level'],
      );
      expect(face.weight, 12);
      expect(face.lipSyncScrubClip, 'scrub_$level');
      expect(profile.mixDurationEye, .32);
      expect(profile.mixDurationEyebrow, .53);
      expect(profile.poseRerollIntervalMin, 6);
    }
    expect(behavior.profiles['happy']!.lipSyncScrubClip, 'scrub_normal');
  });

  test('normalization preserves tables, fixed actions and sitting restrictions and is idempotent', () {
    final original = fixture();
    final before = jsonEncode(original);
    final normalized = normalizeCharacterGestureData(original);
    expect(jsonEncode(original), before);
    final gesture = normalized['emotionalGesture'] as Map;
    for (final key in [
      'FaceGroups',
      'CandidateRegistrations',
      'VapRegions',
      'MotionGroups',
      'BasePoses',
      'SittingSets',
      'SittingMandatorySlots',
    ]) {
      expect(gesture[key], original['emotionalGesture'][key]);
    }
    final source = jsonEncode(normalized);
    expect(normalizeCharacterGestureSchema(source), source);
    final poses = CharacterResourceBehavior.parse(before)
        .profile('happy', 'normal')!
        .basePoses;
    expect(poses.map((pose) => pose.id), ['pose_a', 'pose_b']);
    expect(poses[0].supportsSitting('sitting_agura'), isFalse);
    expect(poses[1].supportsSitting('sitting_agura'), isTrue);
  });

  test('direct motion and gaze parsers respect pose scope, disabled groups and numeric table fields', () {
    final source = jsonEncode(fixture());
    final groups = parseCharacterMotionGroups(source);
    final arm = groups.firstWhere((group) => group.id == 'arm');
    expect(arm.weightFor(CharacterExpression.happy, poseType: 'pose_a'), 2);
    expect(arm.weightFor(CharacterExpression.happy, poseType: 'pose_b'), 0);
    expect(
      groups
          .firstWhere((group) => group.id == 'disabled_arm')
          .weightFor(CharacterExpression.happy, poseType: 'pose_a'),
      0,
    );
    final performance = CharacterPerformanceProfile.parse(source);
    final gaze = performance.tensionProfile('happy', 'mid')['gaze'] as Map;
    expect(gaze['motionModifiers']['tempoScale'], 1.2);
    expect(gaze['eyeModeEntries'].single['intervalSeconds'], 4);
    expect(gaze['tremor']['enabled'], isFalse);
  });

  test(
    'weighted effects preserve the table distribution and off clip mapping',
    () {
      final source = jsonEncode(fixture());
      final behavior = CharacterResourceBehavior.parse(source);
      final profile = behavior.profiles['happy']!;
      final random = Random(41);
      var tears = 0;
      for (var i = 0; i < 1000; i++) {
        if (profile.chooseEffects(random).single == 'tear_on') tears++;
      }
      expect(tears, inInclusiveRange(850, 950));
      expect(behavior.effectAnimations['blush_on'], 'blush_on');
      final normalized = jsonDecode(normalizeCharacterGestureSchema(source));
      expect(
        normalized['projectConfig']['fxOffAnimNames']['tear_on'],
        'tear_off',
      );
    },
  );

  test('idle supplementation fills only missing drivers without replacing new face/gaze data', () {
    final original = fixture();
    final source = jsonEncode(original);
    final reference = jsonEncode({
      'emotionalGesture': {
        'DriverDefs': [
          {
            'Spec': jsonEncode({'id': 'idle_driver', 'driver': 'head'}),
          },
        ],
        'EmotionProfilesV4': {
          'happy': {
            'tensionProfiles': {
              for (final band in ['low', 'mid', 'high'])
                band: {
                  'ambientBindings': [
                    {'driverDefId': 'idle_driver', 'weight': 1},
                  ],
                },
            },
          },
        },
      },
    });
    final merged = restoreMissingIdleDrivers(source, reference);
    final behavior = CharacterResourceBehavior.parse(merged);
    expect(
      behavior.profile('happy', 'normal')!.expressionSets.single.mouth,
      'mouth_normal',
    );
    final performance = CharacterPerformanceProfile.parse(merged);
    expect(performance.drivers.single['id'], 'idle_driver');
    expect(
      performance
          .tensionProfile('happy', 'low')['ambientBindings']
          .single['driverDefId'],
      'idle_driver',
    );
    expect(
      performance.tensionProfile('happy', 'low')['gaze']['eyeModeEntries'],
      isNotEmpty,
    );
  });

  for (final id in [
    '0001_01',
    '0001_99',
    '0002_01',
    '0003_01',
    '0004_01',
    '0005_01',
    '0006_01',
    '0007_01',
    '0008_01',
    '0009_01',
    '0010_01',
  ]) {
    final name = 'crf_skn_002_$id';
    final file = File('assets/character/ryza/$name/${name}_gesture.json');
    test(
      'schema tables retain usable face, pose, gaze and driver references for $id',
      () {
        final source = file.readAsStringSync();
        final root = jsonDecode(normalizeCharacterGestureSchema(source));
        final gesture = root['emotionalGesture'] as Map;
        final behavior = CharacterResourceBehavior.parse(source);
        final authoredPoses = (gesture['BasePoses'] as List)
            .map((row) => row['BasePoseId'])
            .toSet();
        final authoredFaces = (gesture['FaceGroups'] as List).cast<Map>();
        expect(behavior.profiles.length, 9);
        for (final emotion in behavior.profiles.keys) {
          for (final level in ['weak', 'normal', 'strong']) {
            final profile = behavior.profile(emotion, level)!;
            expect(
              profile.expressionSets,
              isNotEmpty,
              reason: '$id $emotion $level',
            );
            expect(
              profile.basePoses,
              isNotEmpty,
              reason: '$id $emotion $level',
            );
            expect(
              authoredPoses.containsAll(
                profile.basePoses.map((pose) => pose.id),
              ),
              isTrue,
            );
            for (final face in profile.expressionSets) {
              expect(
                authoredFaces.any(
                  (row) =>
                      row['EyeOpen'] == face.eyeOpen &&
                      row['EyeClosed'] == face.eyeClosed &&
                      row['Eyebrow'] == face.eyebrow &&
                      row['Mouth'] == face.mouth,
                ),
                isTrue,
              );
            }
          }
        }
        final reference = File(
          'assets/character/ryza/idle_references/${id.endsWith('_99') ? 'standing' : 'seated'}.json',
        );
        final supplemented = restoreMissingIdleDrivers(
          source,
          reference.readAsStringSync(),
        );
        final performance = CharacterPerformanceProfile.parse(supplemented);
        final driverIds = performance.drivers
            .map((driver) => driver['id'])
            .toSet();
        expect(driverIds, isNotEmpty);
        for (final emotion in performance.emotionProfiles.keys) {
          for (final band in ['low', 'mid', 'high']) {
            final profile = performance.tensionProfile(emotion, band);
            expect(
              profile['gaze']['eyeModeEntries'],
              isNotEmpty,
              reason: '$id $emotion $band',
            );
            for (final binding in profile['ambientBindings'] as List? ?? []) {
              expect(driverIds, contains(binding['driverDefId']));
            }
          }
        }
        final groups = parseCharacterMotionGroups(source);
        expect(groups.length, (gesture['MotionGroups'] as List).length);
      },
      skip: !file.existsSync()
          ? 'Requires locally owned character sources'
          : false,
    );
  }
}
