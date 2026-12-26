import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/character_appearance.dart';
import 'package:ryza_chat_mvp/src/character_gesture_schema.dart';
import 'package:ryza_chat_mvp/src/character_resource_behavior.dart';
import 'package:ryza_chat_mvp/src/character_startup_sleep.dart';
import 'package:ryza_chat_mvp/src/character_track_transition.dart';
import 'package:ryza_chat_mvp/src/character_wake_performance.dart';
import 'package:spine_flutter/spine_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['AAR_SPINE_NATIVE_TEST'] == '1';
  for (final appearance in characterAppearances) {
    final root = '${appearance.assetRoot}/${appearance.assetName}';
    final source = File('${root}_gesture.json');
    test(
      'authored schema references load in the native rig: ${appearance.id}',
      () async {
        await initSpineFlutter();
        final drawable = await SkeletonDrawable.fromFile(
          '$root.atlas',
          '$root.skel',
        );
        try {
          final data = drawable.skeletonData;
          final raw = jsonDecode(
            normalizeCharacterGestureSchema(source.readAsStringSync()),
          ) as Map;
          final gesture = raw['emotionalGesture'] as Map;
          final config = raw['projectConfig'] as Map;
          String? resolve(String? stem) {
            if (stem == null || stem.isEmpty) return null;
            return [
              stem,
              '${stem}_idle',
            ].where((name) => data.findAnimation(name) != null).firstOrNull;
          }

          void clip(String? name, String reference) {
            expect(name, isNotNull, reason: reference);
            expect(
              name != null && resolve(name) != null,
              isTrue,
              reason: reference,
            );
          }

          final groups = parseCharacterMotionGroups(source.readAsStringSync());
          final groupIds = groups.map((group) => group.id).toSet();
          for (final group in groups) {
            clip(group.animation1, '${group.id} first animation');
            if (group.animation2 != null) {
              clip(group.animation2, '${group.id} second animation');
            }
          }
          for (final pose in gesture['BasePoses'] as List) {
            clip(pose['BasePoseId'] as String, 'base pose');
          }
          for (final binding in gesture['BasePoseDefaults'] as List) {
            expect(
              groupIds,
              contains(binding['GroupId']),
              reason: 'pose default ${binding['BasePoseId']}',
            );
          }
          final behavior = CharacterResourceBehavior.parse(
            source.readAsStringSync(),
          );
          final sequences = <(String, String, int)>{};
          for (final emotion in behavior.profiles.keys) {
            for (final intensity in ['weak', 'normal', 'strong']) {
              final profile = behavior.profile(emotion, intensity)!;
              expect(profile.expressionSets, isNotEmpty);
              for (final face in profile.expressionSets) {
                if (face.eyeOpenAfterRepeat case final rest?) {
                  sequences.add((face.eyeOpen, rest, face.eyeOpenRepeatCount));
                }
                for (final name in [
                  face.eyeOpen,
                  face.eyeClosed,
                  face.eyebrow,
                  face.mouth,
                ]) {
                  clip(name, '$emotion/$intensity ${face.id}');
                }
                clip(
                  face.lipSyncScrubClip,
                  '$emotion/$intensity ${face.id} lip sync',
                );
              }
              for (final effects in profile.effectSets) {
                for (final effect in effects) {
                  clip(
                    behavior.effectAnimations[effect],
                    '$emotion/$intensity effect',
                  );
                  clip(
                    (config['fxOffAnimNames'] as Map)[effect] as String?,
                    '$emotion/$intensity effect off',
                  );
                }
              }
              for (final pose in profile.basePoses) {
                clip(pose.id, '$emotion/$intensity pose');
              }
            }
          }
          expect(behavior.expressionInterval, (minimum: 7.0, maximum: 12.0));
          expect(sequences, isNotEmpty);
          for (final (eye, rest, repeats) in sequences) {
            final entrance = data.findAnimation('${eye}_active')!;
            final restClip = resolve(rest)!;
            expect(entrance.getDuration(), greaterThan(0));
            expect(repeats, greaterThan(0));
            playCharacterEyeSequence(
              drawable.animationState,
              entrance: entrance,
              rest: restClip,
              repeats: repeats,
              mixDuration: .31,
            );
            final frameCount = (entrance.getDuration() * repeats * 60).ceil();
            for (var frame = 0; frame < frameCount ~/ 2; frame++) {
              drawable.update(1 / 60);
            }
            expect(
              drawable.animationState.getCurrent(11)!.getAnimation().getName(),
              entrance.getName(),
            );
            for (
              var frame = frameCount ~/ 2;
              frame <= frameCount + 1;
              frame++
            ) {
              drawable.update(1 / 60);
            }
            expect(
              drawable.animationState.getCurrent(11)!.getAnimation().getName(),
              restClip,
            );
          }
          for (final tap in gesture['TapReactions'] as List) {
            clip(tap['OverlayID'] as String, 'touch ${tap['PartName']}');
          }
          clip(
            config['tapReactionAnimation'] as String?,
            'default touch reaction',
          );
          final sleep = resolveStartupSleepFace(
            appearance.id,
            (name) => data.findAnimation(name) != null,
          );
          clip(sleep.eye, 'sleep closed eye');
          clip(sleep.eyebrow, 'sleep eyebrow');
          clip(sleep.mouth, 'sleep mouth');
          final wake = CharacterWakePerformance(
            state: drawable.animationState,
            data: data,
            appearanceId: appearance.wakeAppearanceId,
            pose: appearance.idleAnimations.first,
          );
          clip(wake.touch, 'wake touch');
          clip(wake.openEye, 'wake open eye');
          clip(wake.restingMouth, 'wake resting mouth');
          clip(wake.yawnMouth, 'wake yawn mouth');
          clip(wake.tear, 'wake tear');
          clip(wake.tearOff, 'wake tear off');
        } finally {
          drawable.dispose();
        }
      },
      skip: !enabled || !source.existsSync()
          ? 'Opt-in native regression: local Spine DLL and owned assets required.'
          : false,
    );
  }
}
