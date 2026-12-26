import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ryza_chat_mvp/src/app_controller.dart';
import 'package:ryza_chat_mvp/src/performance_planner.dart';
import 'package:ryza_chat_mvp/src/chat_segments.dart';
import 'package:ryza_chat_mvp/src/character_expression.dart';

void main() {
  test('a late plan retains faces across idle poses without replaying stale limbs', () {
    CharacterPerformancePromptContext snapshot(String skin, int revision) =>
        CharacterPerformancePromptContext(
          appearanceId: skin,
          posture: 'sitting_normal',
          revision: revision,
          resourcesReady: true,
          playableActionDescriptions: const {},
        );
    const text = '旁白：她低下头。\n莱莎：[face:shy/weak][action:grp_fg_111]谢谢。\n'
        '莱莎：[face:tease][action:none][posture:sitting_agura]逗你的！';
    final original = snapshot('seated_01', 1);
    String resolve(String skin, int rev) =>
        PerformancePlanner.forCurrentCapabilities(
          text, original: original, current: snapshot(skin, rev),
        );
    expect(resolve('seated_01', 1), text);
    expect(resolve('seated_01', 2),
        '旁白：她低下头。\n莱莎：[face:shy/weak]谢谢。\n莱莎：[face:tease]逗你的！');
    expect(resolve('standing_99', 2),
        '旁白：她低下头。\n莱莎：谢谢。\n莱莎：逗你的！');
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  test('an idle reroll preserves a still-playable requested gesture', () {
    CharacterPerformancePromptContext snapshot(
      String posture,
      int revision,
      String supportDescription,
    ) =>
        CharacterPerformancePromptContext(
          appearanceId: 'sofa',
          posture: posture,
          revision: revision,
          resourcesReady: true,
          playableActionDescriptions: const {},
          playableMotionGroupDescriptions: {
            'grp_fg_031': '拍手',
            'grp_fg_025': supportDescription,
          },
        );

    final original = snapshot('sitting_normal', 1, '左手撑住沙发');
    const plan = '莱莎：[face:happy][action:grp_fg_031]好呀！\n'
        '莱莎：[face:neutral][action:grp_fg_025]坐好了。';
    String resolve(String posture) => PerformancePlanner.forCurrentCapabilities(
      plan,
      original: original,
      current: snapshot(posture, 2, '右手撑住沙发'),
    );

    expect(resolve('sitting_normal'), contains('[action:grp_fg_031]'));
    expect(resolve('sitting_normal'), isNot(contains('[action:grp_fg_025]')));
    expect(resolve('sitting_agura'), isNot(contains('[action:')));
    expect(resolve('sitting_agura'), contains('[face:happy]'));
  });
  test('independent planner intensity survives parsing and is hidden from speech', () async {
    final capabilities = CharacterPerformancePromptContext(
      appearanceId: 'test',
      posture: 'sitting_normal',
      revision: 1,
      resourcesReady: true,
      playableActionDescriptions: const {},
      expressionIntensities: const {
        'shy': ['weak', 'normal', 'strong'],
      },
    );
    final result = await PerformancePlanner().plan(
      userInput: '你好',
      source: '旁白：她红着脸。\n莱莎：你好。',
      capabilities: capabilities,
      currentFace: 'neutral',
      recentActions: [],
      complete: (messages) async {
        expect(messages.last['content'], contains('expression_intensities'));
        return '{"segments":[{"id":1,"face":"shy","intensity":"strong","action":"none"}]}';
      },
    );
    final cue = performanceCueForAssistantResponse(result);
    expect(cue.expression, CharacterExpression.shy);
    expect(cue.expressionIntensity, 'strong');
    final line = performanceSegmentsForAssistantResponse(
      result,
      fallbackMood: CharacterMood.neutral,
    ).single;
    expect(line.expressionIntensity, 'strong');
    expect(line.speechText, isNot(contains('face:')));
    expect(result, contains('旁白：她红着脸。'));
  });
  test(
    'voice planning toggle persists and restores traditional voice prompt',
    () async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.load();
      expect(controller.independentSpeechPerformance, isTrue);
      controller.fishTtsEnabled = true;
      expect(
        controller.buildCharacterPrompt(independentPerformance: true),
        contains('不输出任何语音情绪'),
      );
      controller.setIndependentSpeechPerformance(false);
      expect(
        controller.buildCharacterPrompt(independentPerformance: true),
        contains('传统语音演出模式'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final restored = await AppController.load();
      expect(restored.independentSpeechPerformance, isFalse);
      expect(
        (restored.exportData()['preferences']
            as Map)['independentSpeechPerformance'],
        isFalse,
      );
      controller.dispose();
      restored.dispose();
    },
  );
  final capabilities = CharacterPerformancePromptContext(
    appearanceId: 'test',
    posture: 'sitting_normal',
    revision: 1,
    resourcesReady: true,
    playableActionDescriptions: const {},
    playableMotionGroupDescriptions: const {'grp_b_03': '双手叉腰'},
    availablePostures: const {'sitting_normal': '自然坐姿', 'sitting_agura': '盘腿'},
  );
  test('cross-legged plan emits persistent posture and suppresses old-pose gesture', () async {
    final result = await PerformancePlanner().plan(
      userInput: '盘腿坐',
      source: '莱莎：好呀',
      capabilities: capabilities,
      currentFace: 'happy',
      recentActions: [],
      complete: (messages) async {
        expect(messages.last['content'], contains('available_postures'));
        return '{"segments":[{"id":0,"face":"happy","action":"a1","posture":"sitting_agura"}]}';
      },
    );
    expect(result, contains('[action:none][posture:sitting_agura]'));
  });
  test('unsupported posture is rejected', () async {
    await expectLater(
      PerformancePlanner().plan(
        userInput: '站起来',
        source: '莱莎：好呀',
        capabilities: capabilities,
        currentFace: 'happy',
        recentActions: [],
        complete: (_) async => '{"segments":[{"id":0,"face":"happy","action":"none","posture":"standing"}]}',
      ),
      throwsFormatException,
    );
  });
  test(
    'planner binds available action and preserves original dialogue',
    () async {
      final result = await PerformancePlanner().plan(
        userInput: '叉腰看看',
        source: '旁白：她叉着腰。\n莱莎：怎么样？',
        capabilities: capabilities,
        currentFace: 'happy',
        recentActions: [],
        complete: (messages) async {
          expect(messages.last['content'], contains('双手叉腰'));
          expect(messages.last['content'], isNot(contains('grp_b_03')));
          return '{"segments":[{"id":1,"face":"tease","action":"a1"}]}';
        },
      );
      expect(result, contains('莱莎：[face:tease][action:grp_b_03]怎么样？'));
    },
  );
  test('invalid resource never becomes an executable action', () async {
    await expectLater(
      PerformancePlanner().plan(
        userInput: '你好',
        source: '莱莎：你好',
        capabilities: capabilities,
        currentFace: 'happy',
        recentActions: [],
        complete: (_) async =>
            '{"segments":[{"id":0,"face":"happy","action":"grp_unknown"}]}',
      ),
      throwsFormatException,
    );
  });
  test('demo main prompt omits the action catalog', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.load();
    final prompt = controller.buildCharacterPrompt(
      independentPerformance: true,
      performanceContext: capabilities,
    );
    expect(prompt, isNot(contains('motionGroups')));
    expect(prompt, isNot(contains('grp_b_03')));
    expect(prompt, contains('表演由独立模块处理'));
    controller.dispose();
  });

  test('Sophie with a static portrait has no playable actions', () async {
    final staticCapabilities = CharacterPerformancePromptContext(
      appearanceId: 'sophie-portrait',
      posture: 'static',
      revision: 1,
      resourcesReady: false,
      playableActionDescriptions: const {},
    );
    final result = await PerformancePlanner().plan(
      userInput: '你好',
      source: '苏菲：你好！',
      capabilities: staticCapabilities,
      currentFace: 'neutral',
      recentActions: const [],
      complete: (messages) async {
        final data = jsonDecode(messages.last['content']!) as Map;
        expect(data['line_ids'], [0]);
        expect(data['candidates'], {'none': '不发起新动作'});
        return '{"segments":[{"id":0,"face":"happy","action":"none"}]}';
      },
    );
    expect(result, '苏菲：[face:happy][action:none]你好！');
  });
}
