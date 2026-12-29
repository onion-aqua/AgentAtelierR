/// Select only authored wake/touch clips that belong to the loaded skeleton.
/// This is deliberately independent of native Spine so missing and imported
/// resources can be validated without opening a drawable.
class CharacterWakeMotions {
  const CharacterWakeMotions({
    this.touch,
    this.stretch,
    this.yawnLeft,
    this.yawnRight,
  });

  final String? touch;
  final String? stretch;
  final String? yawnLeft;
  final String? yawnRight;

  static const stretchPoses = {
    'motion_A_001_idle',
    'motion_A_002_idle',
    'motion_A_005_idle',
    'motion_A_006_idle',
    'motion_A_024_idle',
    'motion_A_025_idle',
    'motion_A_029_idle',
    'motion_A_030_idle',
    'motion_A_031_idle',
    'motion_A_032_idle',
    'motion_A_033_idle',
    'motion_A_034_idle',
  };

  static const _touchClips = {
    'motion_touch_A_001_active',
    'motion_touch_A_002_active',
    'motion_touch_A_003_active',
    'motion_touch_A_004_active',
    'motion_touch_A_005_active',
    'motion_touch_A_006_active',
    'motion_touch_A_007_active',
  };

  static CharacterWakeMotions resolve({
    required String appearanceId,
    required String? pose,
    required bool Function(String) hasAnimation,
    String sittingId = 'sitting_normal',
    String? touchAnimation,
    int variant = 0,
  }) {
    final touches = [
      if (_touchClips.contains(touchAnimation)) touchAnimation!,
      if (variant.isOdd) 'motion_touch_A_002_active',
      'motion_touch_A_001_active',
      'motion_touch_A_002_active',
    ];
    final touch = touches.where(hasAnimation).firstOrNull;
    final stretches = <String>[];
    // A B arm stretch cannot be layered over a persistent cross-legged FG
    // hand-rest pose. Other base poses retain their authored arm placement.
    // These sleeved outfits use the paired yawn instead of legacy bare-arm
    // stretch clips that can duplicate the arms.
    final raisedArmsSupported = !const {
      'standing_99',
      'relaxed_shirt_01',
      'crf_skn_002_0004_01',
      'crf_skn_002_0009_01',
      'crf_skn_002_0010_01',
    }.contains(appearanceId);
    if (raisedArmsSupported &&
        sittingId == 'sitting_normal' &&
        stretchPoses.contains(pose)) {
      for (final stem in [
        'motion_add_B_016_active',
        'motion_add_B_017_active',
        'motion_add_B_018_active',
      ]) {
        final clip = [
          stem,
          '${stem}_ignore',
          'work/old_motion/${stem}_ignore',
        ].where(hasAnimation).firstOrNull;
        if (clip != null) stretches.add(clip);
      }
    }
    String? yawnLeft;
    String? yawnRight;
    if (stretches.isEmpty &&
        appearanceId != 'standing_99' &&
        sittingId == 'sitting_normal' &&
        stretchPoses.contains(pose)) {
      final pair = variant.isOdd
          ? ('motion_add_F_051_active', 'motion_add_G_030_active')
          : ('motion_add_F_030_active', 'motion_add_G_051_active');
      if (hasAnimation(pair.$1) && hasAnimation(pair.$2)) {
        yawnLeft = pair.$1;
        yawnRight = pair.$2;
      }
    }
    return CharacterWakeMotions(
      touch: touch,
      stretch: stretches.isEmpty ? null : stretches[variant % stretches.length],
      yawnLeft: yawnLeft,
      yawnRight: yawnRight,
    );
  }
}
