import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryza_chat_mvp/src/android_conversation_preferences.dart';
import 'package:ryza_chat_mvp/src/app_controller.dart';
import 'package:ryza_chat_mvp/src/character_runtime_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

class _NativeSettings extends InMemorySharedPreferencesStore {
  _NativeSettings() : super.empty();
  int reads = 0;

  @override
  Future<Map<String, Object>> getAll() async {
    reads++;
    return super.getAll();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late _NativeSettings platform;
  const archive = 'flutter.rag_archive_v1.ryza';
  const recent = 'flutter.recent_memories_v1';
  const messages = 'flutter.chat_messages';
  const slot = 'flutter.local_save_slot_sophie_5';
  File file(String key) => File('${directory.path}/$key');

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('conversation-prefs-');
    platform = _NativeSettings();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    SharedPreferences.setMockInitialValues({});
    await directory.delete(recursive: true);
  });

  Future<SharedPreferences> coldStart() {
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = AndroidConversationPreferences(
      platform,
      () async => directory,
    );
    return SharedPreferences.getInstance();
  }

  test('damaged diagnostics do not prevent reading a saved chat', () async {
    await file(messages).writeAsString('原有对话');
    await file('flutter.runtime_debug_logs_v1').writeAsString('[null]');
    final prefs = await coldStart();
    expect(prefs.getString('chat_messages'), '原有对话');
    expect(prefs.getStringList('runtime_debug_logs_v1'), isNull);
  });

  test(
    'migration failure never falls back to an unbounded native read',
    () async {
      final store = AndroidConversationPreferences(platform, () async {
        throw const FileSystemException('full');
      });
      await expectLater(store.getAll(), throwsA(isA<FileSystemException>()));
      expect(platform.reads, 0);
    },
  );

  test('first read imports files, alarm reload reuses text and reads native changes', () async {
    final history = jsonEncode(['夏天🌞<&>\n' * 150000]);
    await file(archive).writeAsString(history);
    await file(recent).writeAsString(jsonEncode(['以前', '🌞']));
    await file('$archive.tmp').writeAsString('incomplete');
    final prefs = await coldStart();
    final firstRead = prefs.getString('rag_archive_v1.ryza');
    expect(firstRead, history);
    expect(prefs.getStringList('recent_memories_v1'), ['以前', '🌞']);
    await platform.setValue('Bool', 'flutter.alarm', true);
    await prefs.reload();
    expect(prefs.getBool('alarm'), true);
    expect(
      identical(prefs.getString('rag_archive_v1.ryza'), firstRead),
      isTrue,
    );
    expect(platform.reads, 2);
    expect(AndroidConversationPreferences.keys, contains(messages));
    for (final id in CharacterRuntimeIds.all) {
      for (var i = 0; i < AppController.localSaveSlotCount; i++) {
        final prefix = id == CharacterRuntimeIds.ryza ? '' : '${id}_';
        expect(
          AndroidConversationPreferences.keys,
          contains('flutter.local_save_slot_$prefix$i'),
        );
      }
    }
  });

  test(
    'writes and removal survive reload and restart without native copies',
    () async {
      final prefs = await coldStart();
      final recentValues = ['新对话', 'ひらがな'];
      final write = prefs.setStringList('recent_memories_v1', recentValues);
      recentValues.clear();
      await write;
      await Future.wait([
        prefs.setString('chat_messages', '旧对话'),
        prefs.setString('chat_messages', '新对话'),
        prefs.setString('local_save_slot_sophie_5', '存档'),
        prefs.setBool('voice_enabled', false),
        prefs.reload(),
      ]);
      expect(prefs.getString('chat_messages'), '新对话');
      expect(await file(slot).readAsString(), '存档');
      expect(await platform.getAll(), {'flutter.voice_enabled': false});
      final reopened = await coldStart();
      expect(reopened.getString('chat_messages'), '新对话');
      expect(reopened.getStringList('recent_memories_v1'), ['新对话', 'ひらがな']);
      await reopened.remove('local_save_slot_sophie_5');
      expect(await file(slot).exists(), isFalse);
      await reopened.clear();
      expect((await coldStart()).getKeys(), isEmpty);
    },
  );

  test(
    'older plugin lists move on write, clear cannot resurrect them',
    () async {
      await platform.setValue('StringList', recent, ['旧']);
      final prefs = await coldStart();
      expect(prefs.getStringList('recent_memories_v1'), ['旧']);
      await prefs.setStringList('recent_memories_v1', ['新']);
      expect(await platform.getAll(), isEmpty);
      expect((await coldStart()).getStringList('recent_memories_v1'), ['新']);
      await (await coldStart()).remove('recent_memories_v1');
      expect((await coldStart()).containsKey('recent_memories_v1'), isFalse);
    },
  );

  test(
    'failed write preserves the last commit and future writes continue',
    () async {
      final prefs = await coldStart();
      await prefs.setString('chat_messages', '保存成功');
      final blocked = await Directory(file('$messages.tmp').path).create();
      await expectLater(
        prefs.setString('chat_messages', '未保存'),
        throwsA(isA<FileSystemException>()),
      );
      expect(await file(messages).readAsString(), '保存成功');
      await blocked.delete();
      await prefs.reload();
      expect(prefs.getString('chat_messages'), '保存成功');
      await prefs.setString('chat_messages', '重试成功');
      expect((await coldStart()).getString('chat_messages'), '重试成功');
    },
  );
}
