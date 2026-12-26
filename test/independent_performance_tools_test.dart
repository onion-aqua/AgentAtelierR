import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/app_controller.dart';
import 'package:ryza_chat_mvp/src/independent_performance_tools.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final capabilities = CharacterPerformancePromptContext(
    appearanceId: 'test',
    posture: 'sitting_normal',
    revision: 1,
    resourcesReady: true,
    playableActionDescriptions: const {},
    playableMotionGroupDescriptions: {
      for (var i = 0; i < 100; i++) 'grp_fg_$i': '动作$i',
    },
    availablePostures: const {'sitting_normal': '自然坐姿', 'sitting_agura': '盘腿'},
  );

  test('independent requests keep catalogue expansion bounded and preserve narration order', () async {
    var calls = 0;
    var actionCalls = 0;
    final output = await IndependentPerformanceTools().plan(
      userInput: '挥手',
      source: '旁白：她走近。\n莱莎：你好。\n译文：Hello.\n旁白：她笑了。',
      capabilities: capabilities,
      currentFace: 'neutral',
      recentActions: [],
      complete: (messages) async {
        calls++;
        final input = jsonDecode(messages.last['content']!);
        if (input.containsKey('candidates')) {
          actionCalls++;
          if (actionCalls == 1) {
            expect(input['candidates'].length, 17);
            return '{"request_catalog":true}';
          }
          // A retry may expand the retrieval window, but it must not put all
          // generated groups into the prompt. `none` + 48 motion candidates
          // is the current upper bound.
          expect(input['candidates'].length, 49);
          expect(input['candidates']['grp_fg_0'], '动作0');
          expect(input.containsKey('expression_intensities'), isFalse);
          return '{"segments":[{"id":1,"match":"exact","action":"grp_fg_0"}]}';
        }
        expect(input.containsKey('candidates'), isFalse);
        return '{"segments":[{"id":1,"face":"happy"}]}';
      },
    );
    expect(calls, 3);
    expect(
      output,
      '旁白：她走近。\n莱莎：[face:happy][action:grp_fg_0]你好。\n译文：Hello.\n旁白：她笑了。',
    );
  });

  for (final failExpression in [true, false]) {
    test('failure isolation expression=$failExpression', () async {
      var proposals = 0;
      final output = await IndependentPerformanceTools().plan(
        userInput: '你好',
        source: '莱莎：你好。',
        capabilities: capabilities,
        currentFace: 'neutral',
        recentActions: [],
        onStateProposal: (_) => proposals++,
        complete: (messages) async {
          final input = jsonDecode(messages.last['content']!);
          if (input.containsKey('candidates')) {
            return failExpression
                ? '{"segments":[{"id":0,"match":"exact","action":"grp_fg_1"}]}'
                : '{"segments":[{"id":0,"match":"exact","action":"unavailable"}]}';
          }
          return jsonEncode({
            'segments': [
              {'id': 0, 'face': failExpression ? 'invalid' : 'happy'},
            ],
            'state_delta': {'mood': 1},
          });
        },
      );
      expect(proposals, 1);
      expect(
        output,
        failExpression
            ? '莱莎：[action:grp_fg_1]你好。'
            : '莱莎：[face:happy][action:none]你好。',
      );
    });
  }

  test('a malformed expression row does not discard other faces', () async {
    final result = await ExpressionPlannerTool().plan(
      userInput: '你好',
      source: '莱莎：你好。\n莱莎：太好了。\n莱莎：再见。',
      ids: [0, 1, 2],
      currentFace: 'neutral',
      currentIntensity: 'normal',
      intensities: const {
        'happy': ['normal', 'strong'],
      },
      complete: (_) async => jsonEncode({
        'segments': [
          {'id': 0, 'face': 'happy', 'intensity': 'strong'},
          {'id': 1, 'face': 'invalid'},
          {'id': 2, 'face': 'shy', 'intensity': 'strong'},
        ],
      }),
    );
    expect(result, {0: '[face:happy/strong]', 2: '[face:shy]'});
  });

  test('each facial transition uses the source line id across translations', () async {
    const source = '旁白：她移开目光。\n莱莎：哪里有。\n译文：No way.\n莱莎：好啦，是有点开心。';
    final result = await ExpressionPlannerTool().plan(
      userInput: '调得真好。',
      source: source,
      ids: [1, 3],
      currentFace: 'neutral',
      currentIntensity: 'normal',
      intensities: const {'shy': ['weak', 'normal'], 'happy': ['normal']},
      sharedContext: const {'current_reply': source, 'user_intent_text': '调得真好。'},
      complete: (messages) async {
        final input = jsonDecode(messages.last['content']!) as Map;
        expect(input['reply'], '[id:0]旁白：她移开目光。\n[id:1]莱莎：哪里有。\n[id:3]莱莎：好啦，是有点开心。');
        expect(input['line_ids'], [1, 3]);
        expect(input['shared_context'], isEmpty);
        return '{"segments":[{"id":1,"face":"shy","intensity":"weak"},{"id":3,"face":"happy"}]}';
      },
    );
    expect(result, {1: '[face:shy/weak]', 3: '[face:happy]'});
  });

  test('posture switch suppresses actions from previous snapshot', () async {
    final result = await ActionPlannerTool().plan(
      userInput: '盘腿坐',
      source: '莱莎：好呀。\n莱莎：这样很舒服。',
      ids: [0, 1],
      capabilities: capabilities,
      recentActions: [],
      complete: (_) async => '{"segments":[{"id":0,"match":"exact","action":"grp_fg_1","posture":"sitting_agura"},{"id":1,"match":"exact","action":"grp_fg_2"}]}',
    );
    expect(result[0], '[action:none][posture:sitting_agura]');
    expect(result[1], '[action:none]');
  });

  test('narration-only reply still proposes a story time skip', () async {
    Map<String, dynamic>? proposal;
    var calls = 0;
    final output = await IndependentPerformanceTools().plan(
      userInput: '旁白：六小时后，天已经黑了。',
      source: '旁白：夜色降临，莱莎点亮了灯。',
      capabilities: capabilities,
      currentFace: 'neutral',
      recentActions: [],
      storyClockEnabled: true,
      characterState: const {
        'story_clock': {'totalMinutes': 540, 'satiety': 80},
      },
      onStateProposal: (value) => proposal = value,
      complete: (messages) async {
        calls++;
        final input = jsonDecode(messages.last['content']!);
        expect(input['line_ids'], isEmpty);
        expect(messages.first['content'], contains('time_skip'));
        return '{"segments":[],"time_advance":{"kind":"time_skip","minutes":360}}';
      },
    );
    expect(calls, 1);
    expect(output, '旁白：夜色降临，莱莎点亮了灯。');
    expect(proposal?['time_advance'], {'kind': 'time_skip', 'minutes': 360});
  });

  test('narration-only sleep proposes recovery with clock disabled', () async {
    Map<String, dynamic>? proposal;
    var calls = 0;
    await IndependentPerformanceTools().plan(
      userInput: '旁白：莱莎睡了一觉。',
      source: '旁白：莱莎一觉醒来。',
      capabilities: capabilities,
      currentFace: 'neutral',
      recentActions: [],
      onStateProposal: (value) => proposal = value,
      complete: (messages) async {
        calls++;
        expect(jsonDecode(messages.last['content']!)['line_ids'], isEmpty);
        expect(messages.first['content'], contains('剧情时钟虽关闭'));
        expect(messages.first['content'], contains('否定、回忆往事'));
        return '{"segments":[],"time_advance":{"kind":"sleep","minutes":480}}';
      },
    );
    expect(calls, 1);
    expect(proposal?['time_advance'], {'kind': 'sleep', 'minutes': 480});
  });

  test('spoken request can propose an immediate story time skip', () async {
    Map<String, dynamic>? proposal;
    final output = await IndependentPerformanceTools().plan(
      userInput: '发言：现在快进到下午三点。',
      source: '莱莎：好，我们下午再见。',
      capabilities: capabilities,
      currentFace: 'neutral',
      recentActions: [],
      storyClockEnabled: true,
      characterState: const {
        'story_clock': {'totalMinutes': 540, 'satiety': 80},
      },
      onStateProposal: (value) => proposal = value,
      complete: (messages) async {
        final input = jsonDecode(messages.last['content']!);
        expect(input['user'], '发言：现在快进到下午三点。');
        if (input.containsKey('candidates')) {
          return '{"segments":[{"id":0,"action":"none","match":"none"}]}';
        }
        return '{"segments":[{"id":0,"face":"happy"}],"time_advance":{"kind":"time_skip","minutes":360}}';
      },
    );
    expect(output, '莱莎：[face:happy][action:none]好，我们下午再见。');
    expect(proposal?['time_advance'], {'kind': 'time_skip', 'minutes': 360});
  });
}
