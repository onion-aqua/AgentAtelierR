import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/character_appearance.dart';
import 'package:ryza_chat_mvp/src/character_expression.dart';
import 'package:ryza_chat_mvp/src/character_gesture_schema.dart';
import 'package:ryza_chat_mvp/src/character_idle_behavior.dart';

CharacterMotionGroup motion(
  String id, {
  double weight = 0,
  String occupancy = 'F',
  String poses = '',
  String sittings = '',
}) => CharacterMotionGroup.fromJson(
  {
    'GroupId': id,
    'AnimName_1': 'motion_$id',
    'OccupancyLetters': occupancy,
    'ApplicablePoseIds': poses,
    'ApplicableSittingIDs': sittings,
  },
  emotionWeights: {CharacterExpression.neutral: weight},
);

void main() {
  test('direct selection respects weight, direction and the previous clip', () {
    CharacterMotionGroup variant(String clip, String weight, String label) =>
        CharacterMotionGroup.fromJson({
          'GroupId': 'grp_c_01',
          'AnimName_1': clip,
          'OccupancyLetters': 'C',
          'Label': label,
          'VariantWeight': weight,
        });
    final rows = [
      variant('swing1', '1', 'swing'),
      variant('swing2', '4', 'swing'),
      variant('off', '0', 'swing'),
      variant('cross', '100', 'cross legs'),
    ];
    final random = Random(42);
    var secondCount = 0;
    for (var i = 0; i < 1000; i++) {
      final first = chooseCharacterMotionVariant(rows, null, random)!;
      if (first.animation1 == 'swing2') secondCount++;
      final next = chooseCharacterMotionVariant(rows, first, random)!;
      expect({first.animation1, next.animation1}, {'swing1', 'swing2'});
    }
    expect(secondCount, inInclusiveRange(740, 860));
    expect(
      chooseCharacterMotionVariant([rows.last], rows.last, random),
      rows.last,
    );
  });

  for (final appearance in characterAppearances) {
    final file = File(appearance.gestureAsset);
    test(
      'speaking gestures use authored rows for ${appearance.assetName}',
      () {
        final source = normalizeCharacterGestureSchema(file.readAsStringSync());
        final gesture = jsonDecode(source)['emotionalGesture'];
        final groups = parseCharacterMotionGroups(source);
        final sitting = appearance.isStanding ? 'standing' : 'sitting_normal';
        final pose = appearance.idleAnimations.first;
        final weights = conversationArmWeights(
          gesture['EmotionProfilesV4'] as Map<String, dynamic>,
          'neutral',
          'normal',
          pose,
        )!;
        final hands = groups.where(
          (g) =>
              isConversationHandRest(g.id, g.occupancy, sitting) &&
              (weights[g.id] ?? 0) > 0 &&
              g.supportsSitting(sitting) &&
              g.supportsPose(pose),
        );
        expect(hands.map((g) => g.id).toSet().length, greaterThanOrEqualTo(3));
        expect(
          hands.any(
            (g) => isConversationHandRest(g.id, g.occupancy, 'sitting_agura'),
          ),
          isFalse,
        );
        if (!appearance.isStanding) {
          final swings = groups.where((g) => g.id == 'grp_c_01').toList();
          final random = Random(27);
          final reached = <String>{};
          CharacterMotionGroup? previous;
          for (var i = 0; i < 32; i++) {
            final selected = chooseCharacterMotionVariant(
              swings,
              previous,
              random,
            )!;
            expect(selected.animation1, isNot(previous?.animation1));
            reached.add(selected.animation1);
            previous = selected;
          }
          expect(reached, hasLength(4));
        }
      },
      skip: !file.existsSync() ? 'Local character resources required.' : false,
    );
  }

  test('the active expression intensity and current pose own hand weights', () {
    final profiles = {
      'shy': {
        'intensityProfiles': {
          'normal': {
            'armGroupWeights': {'cover': 1.0},
          },
          'weak': {
            'armGroupWeightsByPoseType': {
              '': {'rest': 1.0},
              'sitting': {'cover': 0.0, 'chin': 2.0},
            },
          },
        },
      },
    };
    expect(conversationArmWeights(profiles, 'shy', 'weak', 'sitting'), {
      'cover': 0.0,
      'chin': 2.0,
    });
    expect(conversationArmWeights(profiles, 'shy', 'weak', 'other'), {
      'rest': 1.0,
    });
    expect(conversationArmWeights(profiles, 'shy', 'normal', null), {
      'cover': 1.0,
    });
  });
  test('authored ambient never explores zero weight groups', () {
    final groups = [motion('unweighted'), motion('allowed', weight: 1)];
    final random = Random(9);
    for (var i = 0; i < 100; i++) {
      expect(
        selectCharacterAmbientMotionGroup(
          groups: groups,
          expression: CharacterExpression.neutral,
          pose: 'pose-a',
          recentGroupIds: {},
          random: random,
          allowLargePostureChanges: true,
          authoredOnly: true,
          explorationChance: 1,
        )?.id,
        'allowed',
      );
    }
    expect(
      selectCharacterAmbientMotionGroup(
        groups: groups,
        expression: CharacterExpression.sad,
        pose: 'pose-a',
        recentGroupIds: {},
        random: random,
        allowLargePostureChanges: true,
        authoredOnly: true,
      ),
      isNull,
    );
  });

  test(
    'a small exhausted hand pool still avoids the immediately previous group',
    () {
      final groups = [motion('chin', weight: 1), motion('hip', weight: 100)];
      final selected = selectCharacterAmbientMotionGroup(
        groups: groups,
        expression: CharacterExpression.neutral,
        pose: null,
        recentGroupIds: {'chin', 'hip'},
        random: Random(42),
        allowLargePostureChanges: false,
        authoredOnly: true,
      );
      expect(selected?.id, 'chin');
    },
  );

  test(
    'recent fallback can repeat allowed motions but not unweighted ones',
    () {
      final selected = selectCharacterAmbientMotionGroup(
        groups: [motion('recent', weight: 1), motion('fresh-but-forbidden')],
        expression: CharacterExpression.neutral,
        pose: 'pose-a',
        recentGroupIds: {'recent'},
        random: Random(1),
        allowLargePostureChanges: true,
        authoredOnly: true,
      );
      expect(selected?.id, 'recent');
    },
  );

  test(
    'pose, sitting and large posture filters also constrain recent fallback',
    () {
      final groups = [
        motion('wrong-pose', weight: 1, poses: 'pose-b'),
        motion('cross-legged', weight: 1, sittings: 'sitting_agura'),
        motion('large-posture', weight: 1, occupancy: 'C'),
        motion('no-tracks', weight: 1, occupancy: ''),
      ];
      expect(groups[1].supportsSitting(), isFalse);
      expect(groups[1].supportsSitting('sitting_agura'), isTrue);
      expect(
        selectCharacterAmbientMotionGroup(
          groups: groups,
          expression: CharacterExpression.neutral,
          pose: 'pose-a',
          recentGroupIds: groups.map((group) => group.id).toSet(),
          random: Random(1),
          allowLargePostureChanges: false,
          authoredOnly: true,
        ),
        isNull,
      );
      expect(
        selectCharacterAmbientMotionGroup(
          groups: groups,
          expression: CharacterExpression.neutral,
          pose: 'pose-a',
          recentGroupIds: {},
          random: Random(1),
          allowLargePostureChanges: false,
          sittingId: 'sitting_agura',
          authoredOnly: true,
        )?.id,
        'cross-legged',
      );
    },
  );

  test('group variants do not multiply the authored probability', () {
    final groups = [
      motion('single', weight: 1),
      for (var i = 0; i < 10; i++) motion('many-variants', weight: 1),
    ];
    final random = Random(12);
    var singles = 0;
    for (var i = 0; i < 5000; i++) {
      final selected = selectCharacterAmbientMotionGroup(
        groups: groups,
        expression: CharacterExpression.neutral,
        pose: null,
        recentGroupIds: {},
        random: random,
        allowLargePostureChanges: true,
        authoredOnly: true,
      );
      if (selected?.id == 'single') singles++;
    }
    expect(singles / 5000, closeTo(0.5, 0.03));
  });

  test(
    'speech can select approved leg groups without enabling posture changes',
    () {
      final groups = [
        motion('grp_c_01', weight: 0.45, occupancy: 'C'),
        motion('grp_c_02', weight: 1, occupancy: 'C'),
      ];
      expect(
        selectCharacterAmbientMotionGroup(
          groups: groups,
          expression: CharacterExpression.neutral,
          pose: null,
          recentGroupIds: {},
          random: Random(1),
          allowLargePostureChanges: false,
          allowSubtleLegChanges: true,
          authoredOnly: true,
        )?.id,
        'grp_c_01',
      );
    },
  );

  test(
    'pose type tables override defaults including zero and missing groups',
    () {
      final groups = parseCharacterMotionGroups(
        jsonEncode({
          'emotionalGesture': {
            'MotionGroups': [
              for (final id in ['gesture', 'rest', 'absent'])
                {
                  'GroupId': id,
                  'AnimName_1': 'motion_$id',
                  'OccupancyLetters': 'F',
                  'ApplicableSittingIDs': ' sitting_normal, sitting_agura ',
                },
            ],
            'EmotionProfilesV4': {
              'neutral': {
                'intensityProfiles': {
                  'normal': {
                    'armGroupWeightsByPoseType': {
                      '': {'gesture': 1, 'rest': 0, 'absent': 1},
                      'posetype_12_freehand_resting': {'gesture': 0, 'rest': 1},
                    },
                  },
                },
              },
            },
          },
        }),
      );
      expect(groups.first.applicableSittingIds, [
        'sitting_normal',
        'sitting_agura',
      ]);
      expect(groups.first.weightFor(CharacterExpression.neutral), 1);
      expect(
        groups.first.weightFor(
          CharacterExpression.neutral,
          poseType: 'posetype_12_freehand_resting',
        ),
        0,
      );
      expect(
        groups.last.weightFor(
          CharacterExpression.neutral,
          poseType: 'posetype_12_freehand_resting',
        ),
        0,
      );
      expect(
        groups.first.weightFor(
          CharacterExpression.neutral,
          poseType: 'unknown',
        ),
        1,
      );
      expect(
        selectCharacterAmbientMotionGroup(
          groups: groups,
          expression: CharacterExpression.neutral,
          pose: null,
          poseType: 'posetype_12_freehand_resting',
          recentGroupIds: {},
          random: Random(1),
          allowLargePostureChanges: true,
          authoredOnly: true,
        )?.id,
        'rest',
      );
    },
  );

  test(
    'legacy callers keep exploration when authored mode is not requested',
    () {
      expect(
        selectCharacterAmbientMotionGroup(
          groups: [motion('unweighted')],
          expression: CharacterExpression.neutral,
          pose: null,
          recentGroupIds: {},
          random: Random(1),
          allowLargePostureChanges: true,
        )?.id,
        'unweighted',
      );
    },
  );
}
