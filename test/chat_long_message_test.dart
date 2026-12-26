import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/app_controller.dart';
import 'package:ryza_chat_mvp/src/app_localization.dart';
import 'package:ryza_chat_mvp/src/chat_bubble.dart';
import 'package:ryza_chat_mvp/src/chat_long_message.dart';
import 'package:ryza_chat_mvp/src/chat_screen.dart';
import 'package:ryza_chat_mvp/src/chat_segments.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final channels = <String>{
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers.global/events',
    'xyz.luan/audioplayers',
    'agent_atelier_r/companion_runtime/events',
  };
  setUpAll(() async {
    for (final name in channels) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['playerId'];
          final channel = 'xyz.luan/audioplayers/events/$id';
          channels.add(channel);
          messenger.setMockMethodCallHandler(
            MethodChannel(channel),
            (_) async => null,
          );
        }
        return null;
      },
    );
    await AudioPlayer.global.ensureInitialized();
  });
  tearDownAll(() {
    for (final name in channels) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  test(
    'short messages stay intact and dense messages use bounded previews',
    () {
      const ordinary = ChatMessage(
        text: '苏菲：早安！\n译文：Good morning!',
        isUser: false,
      );
      expect(chatMessageForDisplay(ordinary), same(ordinary));
      for (final message in [
        ChatMessage(text: '字\n' * 120, isUser: true),
        ChatMessage(text: '旁白：风。苏菲：嗯。' * 100, isUser: false),
        ChatMessage(text: '原文', translatedText: '译文：好。\n' * 120, isUser: false),
      ]) {
        final preview = chatMessageForDisplay(message);
        expect(preview.text, endsWith('…'));
        expect(preview.displayText, isNot(contains('原文')));
        expect(
          parseAssistantSegments(preview.displayText).length,
          lessThanOrEqualTo(6),
        );
      }
      final response = ChatMessage(
        text: '<think>内部\n\n苏菲：${'隐藏' * 2200}</think>苏菲：已完成。',
        isUser: false,
      );
      expect(chatMessageForDisplay(response).text, isNot(contains('隐藏')));
    },
  );

  for (final bubbles in [false, true]) {
    for (final isUser in [false, true]) {
      testWidgets(
        'bounded first frame and full copy, bubbles=$bubbles user=$isUser',
        (tester) async {
          tester.view.physicalSize = const Size(430, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          SharedPreferences.setMockInitialValues({
            'active_character_id_v1': 'sophie',
            'ai_enabled': false,
            'fish_tts_enabled': false,
          });
          final controller = (await tester.runAsync(AppController.load))!;
          controller.setChatBubbleStyle(bubbles);
          final source = isUser ? '发言：${'今天好。\n' * 12000}' : '苏菲：你好。\n' * 12000;
          final message = ChatMessage(
            text: '$source最后一行 [1] 🌙',
            isUser: isUser,
          );
          controller.messages = [message];
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox.shrink());
            controller.dispose();
          });
          await tester.pumpWidget(
            MaterialApp(
              home: ChatScreen(
                controller: controller,
                onMenuPressed: () {},
                onShopPressed: () {},
                hideUi: false,
                sceneBackground: const SizedBox.shrink(),
              ),
            ),
          );
          await tester.pump();
          expect(find.text('查看全文'), findsOneWidget);
          expect(find.textContaining('最后一行'), findsNothing);
          if (bubbles) {
            final mounted = tester.widgetList<ChatBubble>(
              find.byType(ChatBubble),
            );
            expect(mounted.length, inInclusiveRange(1, 6));
            expect(mounted.every((b) => b.messageKey.length < 64), isTrue);
          } else {
            expect(
              find.textContaining(isUser ? '今天好。' : '你好。').evaluate().length,
              inInclusiveRange(1, 6),
            );
          }
          await tester.tap(find.text('查看全文'));
          await tester.pumpAndSettle();
          expect(find.text('消息全文'), findsOneWidget);
          expect(
            find.byType(SelectableText).evaluate().length,
            inInclusiveRange(1, 3),
          );
          String? copied;
          messenger.setMockMethodCallHandler(SystemChannels.platform, (
            call,
          ) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
            }
            return null;
          });
          addTearDown(
            () => messenger.setMockMethodCallHandler(
              SystemChannels.platform,
              null,
            ),
          );
          await tester.tap(find.byTooltip('复制全文'));
          await tester.pump();
          expect(copied, message.text);
          expect(controller.messages.single, same(message));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('single-line text remains readable through the final block', (
    tester,
  ) async {
    final text = '${'字' * 1023}🌙${'好' * 4700}尾巴';
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    showFullChatMessage(
      tester.element(find.byType(SizedBox).first),
      language: AppLanguage.english,
      text: text,
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Copy full message'), findsOneWidget);
    final first = tester.widget<SelectableText>(
      find.byType(SelectableText).first,
    );
    expect(first.data, '字' * 1023);
    final last = find.byWidgetPredicate(
      (widget) => widget is SelectableText && widget.data!.endsWith('尾巴'),
    );
    await tester.scrollUntilVisible(
      last,
      450,
      scrollable: find.byType(Scrollable).first,
    );
    expect(last, findsOneWidget);
  });
}
