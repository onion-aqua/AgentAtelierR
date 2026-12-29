import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/character_appearance.dart';
import 'package:ryza_chat_mvp/src/character_wake_variants.dart';
import 'package:ryza_chat_mvp/src/local_skin_store.dart';

void main() {
  const stretches = [
    'motion_add_B_016_active',
    'motion_add_B_017_active',
    'motion_add_B_018_active',
  ];
  CharacterWakeMotions select(
    Set<String> clips, {
    String appearance = 'seated_01',
    String? pose = 'motion_A_001_idle',
    String sitting = 'sitting_normal',
    String? touch,
    int variant = 0,
  }) => CharacterWakeMotions.resolve(
    appearanceId: appearance,
    pose: pose,
    sittingId: sitting,
    touchAnimation: touch,
    variant: variant,
    hasAnimation: clips.contains,
  );

  test('chooses three distinct authored stretches without mixing rigs', () {
    for (var variant = 0; variant < 6; variant++) {
      expect(
        select(stretches.toSet(), variant: variant).stretch,
        stretches[variant % 3],
      );
    }
    final ignoreOnly = stretches.map((name) => '${name}_ignore').toSet();
    for (var variant = 0; variant < 3; variant++) {
      expect(
        select(ignoreOnly, variant: variant).stretch,
        '${stretches[variant]}_ignore',
      );
    }
    final archived = stretches
        .map((name) => 'work/old_motion/${name}_ignore')
        .toSet();
    for (var variant = 0; variant < 3; variant++) {
      expect(
        select(archived, variant: variant).stretch,
        'work/old_motion/${stretches[variant]}_ignore',
      );
    }
  });

  test(
    'costumes without a stretch cover the mouth using their own arm clips',
    () {
      const clips = {
        'motion_add_F_030_active',
        'motion_add_G_030_active',
        'motion_add_F_051_active',
        'motion_add_G_051_active',
      };
      final left = select(clips, appearance: 'summer_yellow_01');
      expect(left.stretch, isNull);
      expect(left.yawnLeft, 'motion_add_F_030_active');
      expect(left.yawnRight, 'motion_add_G_051_active');
      final right = select(clips, appearance: 'summer_yellow_01', variant: 1);
      expect(right.yawnLeft, 'motion_add_F_051_active');
      expect(right.yawnRight, 'motion_add_G_030_active');
      for (final motion in [
        select(clips, sitting: 'sitting_agura'),
        select(clips, appearance: 'standing_99'),
        select(clips, pose: 'motion_A_003_idle'),
        select({'motion_add_F_030_active'}),
      ]) {
        expect(motion.yawnLeft, isNull);
        expect(motion.yawnRight, isNull);
      }
    },
  );

  test('missing variants fall back within the same stretch family', () {
    expect(select({stretches[2]}, variant: 2).stretch, stretches[2]);
    expect(select({'motion_add_B_001_active'}).stretch, isNull);
    expect(select({}).stretch, isNull);
    expect(select({...stretches}, appearance: 'standing_99').stretch, isNull);
    for (final skin in [
      'relaxed_shirt_01',
      'crf_skn_002_0004_01',
      'crf_skn_002_0009_01',
      'crf_skn_002_0010_01',
    ]) {
      expect(
        select({...stretches}, appearance: skin).stretch,
        isNull,
        reason: 'The sleeves on $skin do not follow raised upper arms',
      );
    }
  });

  for (final base in ['crf_skn_002_0009_01', 'crf_skn_002_0010_01']) {
    test('imported and built-in $base use the same sleeved rig', () {
      final id = 'local_$base';
      final record = {'id': id, 'base': base, 'label': base};
      LocalSkinStore.instance.skins.add(record);
      addTearDown(() {
        LocalSkinStore.instance.skins.remove(record);
        characterAppearances.removeWhere((skin) => skin.id == id);
      });
      registerLocalSkinAppearances();
      for (final outfit in [base, id]) {
        final skin = characterAppearanceById(outfit);
        expect(skin.wakeAppearanceId, base);
        final wake = select({
          for (final clip in stretches) 'work/old_motion/${clip}_ignore',
          'motion_add_F_030_active',
          'motion_add_G_051_active',
        }, appearance: skin.wakeAppearanceId);
        expect(wake.stretch, isNull);
        expect(wake.yawnLeft, 'motion_add_F_030_active');
        expect(wake.yawnRight, 'motion_add_G_051_active');
      }
    });
  }

  test(
    'incompatible arms, unknown poses and persistent leg poses skip stretch',
    () {
      for (final pose in [
        null,
        'motion_A_003_idle',
        'motion_A_004_idle',
        'motion_A_007_idle',
        'motion_A_008_idle',
        'motion_A_026_idle',
        'imported_pose',
      ]) {
        expect(select({...stretches}, pose: pose).stretch, isNull);
      }
      for (final sitting in ['sitting_agura', 'standing', 'unknown']) {
        expect(select({...stretches}, sitting: sitting).stretch, isNull);
      }
      for (final pose in CharacterWakeMotions.stretchPoses) {
        expect(select({...stretches}, pose: pose).stretch, stretches.first);
      }
    },
  );

  test('uses the clicked body part only when it exists in this skeleton', () {
    for (var part = 1; part <= 7; part++) {
      final touch = 'motion_touch_A_${part.toString().padLeft(3, '0')}_active';
      expect(select({touch}, touch: touch).touch, touch);
    }
    expect(
      select({
        'motion_touch_A_001_active',
      }, touch: 'motion_touch_A_006_active').touch,
      'motion_touch_A_001_active',
    );
    expect(select({}, touch: 'motion_touch_A_006_active').touch, isNull);
  });

  test('button wake alternates head reactions and rejects unrelated clips', () {
    const head = {'motion_touch_A_001_active', 'motion_touch_A_002_active'};
    expect(select(head).touch, 'motion_touch_A_001_active');
    expect(select(head, variant: 1).touch, 'motion_touch_A_002_active');
    expect(
      select({
        'motion_add_B_001_active',
      }, touch: 'motion_add_B_001_active').touch,
      isNull,
    );
  });
}
