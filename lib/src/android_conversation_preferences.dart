import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'character_runtime_profile.dart';

/// Keep the existing preference keys and synchronous Dart cache. The Android
/// plugin must never build a single platform message containing all transcripts.
class AndroidConversationPreferences extends SharedPreferencesStorePlatform {
  AndroidConversationPreferences(this._platform, this._prepare);

  static const _channel = MethodChannel(
    'agent_atelier_r/conversation_preferences',
  );

  static void install() {
    if (!Platform.isAndroid) return;
    final platform = SharedPreferencesStorePlatform.instance;
    if (platform is AndroidConversationPreferences) return;
    SharedPreferencesStorePlatform.instance = AndroidConversationPreferences(
      platform,
      () async =>
          Directory((await _channel.invokeMethod<String>('prepare', keys))!),
    );
  }

  static final keys = Map<String, String>.unmodifiable({
    'flutter.chat_messages': 'String',
    'flutter.character_sessions_v1': 'String',
    'flutter.settings_slots_v1': 'String',
    'flutter.character_persona': 'String',
    'flutter.world_setting': 'String',
    'flutter.memory_consolidation_prompt_v1': 'String',
    'flutter.memory_summary': 'String',
    'flutter.recent_memories_v1': 'StringList',
    'flutter.runtime_debug_logs_v1': 'StringList',
    for (final id in CharacterRuntimeIds.all) ...{
      'flutter.rag_archive_v1.$id': 'String',
      'flutter.npc_chats_v1.$id': 'String',
      'flutter.call_records_v1.$id': 'String',
      for (var index = 0; index < 6; index++)
        'flutter.local_save_slot_${id == CharacterRuntimeIds.ryza ? '' : '${id}_'}$index':
            'String',
    },
  });

  final SharedPreferencesStorePlatform _platform;
  final Future<Directory> Function() _prepare;
  late Directory _directory;
  final _legacyLists = <String>{};
  // The alarm plugin reloads preferences on each foreground/background event.
  // Reuse references to our own files. Only the native settings can change
  // outside this store while the Flutter engine is running.
  final _records = <String, Object>{};
  bool _loaded = false;
  Future<void> _pending = Future.value();

  File _file(String key) => File('${_directory.path}/$key');

  @override
  Future<Map<String, Object>> getAll() async {
    if (_loaded) {
      final settings = await _platform.getAll();
      await _pending;
      return {...settings, ..._records};
    }
    // Run before even the first getAll. A failed migration must not fall back
    // to the original, potentially fatal, channel call.
    _directory = await _prepare();
    final values = Map.of(await _platform.getAll());
    for (final key in keys.keys) {
      final file = _file(key);
      if (values.containsKey(key)) _legacyLists.add(key);
      if (!await file.exists()) continue;
      try {
        final raw = await file.openRead().transform(utf8.decoder).join();
        if (keys[key] == 'StringList') {
          final list = jsonDecode(raw);
          if (list is! List || list.any((item) => item is! String)) {
            throw const FormatException('Invalid stored string list');
          }
          _records[key] = list.cast<String>();
        } else {
          _records[key] = raw;
        }
      } on FormatException {
        // Damaged diagnostics must not block access to the user's saves.
        if (key != 'flutter.runtime_debug_logs_v1') rethrow;
      }
    }
    _loaded = true;
    return {...values, ..._records};
  }

  // Sequence writes, removals and clears. Limit concurrent encoding to one
  // snapshot and keep the previous file intact if a write fails.
  Future<bool> _enqueue(Future<bool> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<bool> _removeLegacyList(String key) async {
    if (!_legacyLists.contains(key)) return true;
    if (!await _platform.remove(key)) return false;
    _legacyLists.remove(key);
    return true;
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    if (!keys.containsKey(key)) {
      return _platform.setValue(valueType, key, value);
    }
    if (keys[key] != valueType) throw ArgumentError.value(valueType, key);
    final snapshot = value is List<String> ? List<String>.of(value) : value;
    return _enqueue(() async {
      final file = _file(key);
      final pending = File('${file.path}.tmp');
      final text = snapshot is String ? snapshot : jsonEncode(snapshot);
      try {
        await pending.writeAsString(text, flush: true);
        await pending.rename(file.path);
      } on FileSystemException {
        if (await pending.exists()) await pending.delete();
        rethrow;
      }
      _records[key] = snapshot;
      return _removeLegacyList(key);
    });
  }

  Future<bool> _delete(String key) async {
    if (!await _removeLegacyList(key)) return false;
    final file = _file(key);
    if (await file.exists()) await file.delete();
    _records.remove(key);
    return true;
  }

  @override
  Future<bool> remove(String key) => keys.containsKey(key)
      ? _enqueue(() => _delete(key))
      : _platform.remove(key);

  @override
  Future<bool> clear() => _enqueue(() async {
    if (!await _platform.clear()) return false;
    _legacyLists.clear();
    for (final key in keys.keys) {
      await _delete(key);
    }
    return true;
  });
}
