import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spine_flutter/spine_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['AAR_SPINE_NATIVE_TEST'] == '1';
  test(
    '4.2 scenes and 4.3 characters retain their own native runtime',
    () async {
      await initSpineFlutter();
      const character =
          'assets/character/ryza/crf_skn_002_0001_01/'
          'crf_skn_002_0001_01';
      const scene =
          'assets/scenes/stage_00_000_00_mor/spine/'
          'stage_00_000_00_mor';
      final drawables = await Future.wait([
        SkeletonDrawable.fromFile('$character.atlas', '$character.skel'),
        SkeletonDrawable.fromFile('$scene.atlas', '$scene.skel'),
        SkeletonDrawable.fromFile('$character.atlas', '$character.skel'),
      ]);
      try {
        expect(drawables[0].skeletonData.getVersion(), startsWith('4.3.'));
        expect(drawables[1].skeletonData.getVersion(), startsWith('4.2.'));
        final retainedBones = [
          for (final drawable in drawables) drawable.skeleton.getBones().last,
        ];
        final retainedSlots = [
          for (final drawable in drawables) drawable.skeleton.getSlots().first,
        ];
        for (final drawable in drawables) {
          drawable.animationState.setAnimation(
            0,
            drawable.skeletonData.getAnimations().first,
            true,
          );
        }
        for (var frame = 0; frame < 120; frame++) {
          for (var i = 0; i < drawables.length; i++) {
            final drawable = drawables[i];
            drawable.update(1 / 60);
            final bone = retainedBones[i];
            expect(bone.getWorldX().isFinite, isTrue);
            expect(bone.getData().getName(), isNotEmpty);
            expect(retainedSlots[i].getData().getName(), isNotEmpty);
            expect(drawable.animationState.getCurrent(0), isNotNull);
            if (frame % 30 == 0) {
              final commands = drawable.render();
              expect(commands, isNotEmpty);
              for (final command in commands) {
                expect(
                  command.positions.every((value) => value.isFinite),
                  isTrue,
                );
              }
            }
          }
        }
        drawables[0].dispose();
        drawables[1].update(1 / 60);
        drawables[2].update(1 / 60);
        expect(drawables[1].render(), isNotEmpty);
        expect(drawables[2].render(), isNotEmpty);
      } finally {
        for (final drawable in drawables) {
          drawable.dispose();
        }
      }
    },
    skip: !enabled ? 'Requires local Spine 4.2/4.3 native libraries.' : false,
  );
}
