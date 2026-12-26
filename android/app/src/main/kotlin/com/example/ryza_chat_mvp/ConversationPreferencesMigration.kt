package com.example.ryza_chat_mvp

import android.content.Context
import android.content.SharedPreferences
import android.system.Os
import android.util.Xml
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.FileOutputStream
import java.io.Writer
import org.xml.sax.Attributes
import org.xml.sax.helpers.DefaultHandler

/** Move existing transcripts before the plugin encodes its single getAll reply.
 * Only paths cross the Flutter channel. Keep the old preferences authoritative
 * until every file is durable, so interruption during the copy is retryable.
 */
internal object ConversationPreferencesMigration {
    private const val channel = "agent_atelier_r/conversation_preferences"
    // shared_preferences_android's JSON-encoded StringList marker.
    private const val jsonList = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!"
    private const val name = "FlutterSharedPreferences"
    private val validKey = Regex("flutter[.][a-zA-Z0-9_.]+")

    private fun staged(context: Context) = File(context.filesDir, "$name.migrating")

    // Android loads every value even if the plugin only requests a single key.
    // For large old stores even parsing the XML can exhaust the Java heap. Only
    // rename here; stream on the worker below. A .bak takes precedence exactly
    // as in Android's SharedPreferencesImpl. An interrupted import is replayed.
    // Called only by the Activity on the main thread. Never wait here for
    // prepare(), which may still be copying a previous Activity's data.
    fun stageLargeFile(context: Context) {
        val source = File(context.dataDir, "shared_prefs/$name.xml")
        val backup = File(source.path + ".bak")
        val staged = staged(context)
        if (staged.exists()) return
        val current = if (backup.exists()) backup else source
        if (current.length() < 8L * 1024 * 1024) return
        if (current == backup) Os.rename(backup.path, source.path)
        Os.rename(source.path, staged.path)
    }

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, channel, StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue())
            .setMethodCallHandler { call, result ->
                if (call.method != "prepare") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    result.success(prepare(context, call.arguments as Map<*, *>))
                } catch (e: Exception) {
                    result.error("conversation_storage", "无法迁移本地记录，请检查剩余存储空间并重试。", null)
                }
            }
    }

    @Synchronized
    private fun prepare(context: Context, keys: Map<*, *>): String {
        val directory = File(context.filesDir, "conversation_data_v1")
        check(directory.isDirectory || directory.mkdirs())
        require(keys.keys.all { it is String && validKey.matches(it) })
        val store = context.getSharedPreferences(name, Context.MODE_PRIVATE)
        val staged = staged(context)
        if (staged.exists()) {
            val editor = store.edit().clear()
            StreamingImport(directory, keys, editor).use { handler ->
                staged.inputStream().use { Xml.parse(it, Xml.Encoding.UTF_8, handler) }
            }
            check(editor.commit())
            check(staged.delete())
            return directory.absolutePath
        }
        val stored = store.all
        val editor = store.edit()
        for ((key, type) in keys) {
            key as String
            val value = stored[key] as? String ?: continue
            // Earlier Java-serialized lists are decoded by the plugin itself.
            val offset = if (type == "StringList") {
                if (!value.startsWith(jsonList)) continue
                jsonList.length
            } else 0
            val target = File(directory, key)
            val pending = File(directory, "$key.tmp")
            FileOutputStream(pending).use { stream ->
                val writer = stream.writer(Charsets.UTF_8)
                var start = offset
                while (start < value.length) {
                    val count = minOf(16384, value.length - start)
                    writer.write(value, start, count)
                    start += count
                }
                writer.flush()
                stream.fd.sync()
            }
            Os.rename(pending.path, target.path)
            editor.remove(key)
        }
        // A failed commit can already have modified Android's in-memory map.
        // Retrying must flush those changes even if there are no keys left.
        check(editor.commit())
        return directory.absolutePath
    }

    /** Preserve Android scalar types and sets; only stream the app's known
     * large strings. Never commit partial settings after a parser or I/O error.
     */
    private class StreamingImport(
        private val directory: File,
        private val keys: Map<*, *>,
        private val editor: SharedPreferences.Editor,
    ) : DefaultHandler(), java.io.Closeable {
        private var key = ""
        private var set: MutableSet<String>? = null
        private val buffer = StringBuilder()
        private var stream: FileOutputStream? = null
        private var writer: Writer? = null
        private var inString = false
        private val pending get() = File(directory, "$key.tmp")

        override fun startElement(uri: String, tag: String, qName: String, attrs: Attributes) {
            if (tag == "map") return
            if (set == null) key = requireNotNull(attrs.getValue("name"))
            val value = attrs.getValue("value")
            when (tag) {
                "boolean" -> editor.putBoolean(key, value.toBooleanStrict())
                "int" -> editor.putInt(key, value.toInt())
                "long" -> editor.putLong(key, value.toLong())
                "float" -> editor.putFloat(key, value.toFloat())
                "set" -> set = mutableSetOf()
                "string" -> {
                    inString = true
                    buffer.setLength(0)
                    if (set == null && keys[key] == "String") openFile()
                }
                else -> error("Unsupported preference type")
            }
        }

        private fun openFile() {
            val output = FileOutputStream(pending)
            stream = output
            writer = output.bufferedWriter(Charsets.UTF_8)
        }

        override fun characters(chars: CharArray, start: Int, length: Int) {
            if (!inString) return
            val out = writer
            if (out != null) {
                out.write(chars, start, length)
                return
            }
            val before = buffer.length
            buffer.append(chars, start, length)
            if (set == null && before < jsonList.length && buffer.length >= jsonList.length &&
                keys[key] == "StringList" && buffer.startsWith(jsonList)) {
                openFile()
                writer!!.write(buffer.substring(jsonList.length))
                buffer.setLength(0)
            }
        }

        override fun endElement(uri: String, tag: String, qName: String) {
            when (tag) {
                "string" -> {
                    inString = false
                    val members = set
                    when {
                        writer != null -> {
                            writer!!.flush()
                            stream!!.fd.sync()
                            close()
                            Os.rename(pending.path, File(directory, key).path)
                        }
                        members != null -> members.add(buffer.toString())
                        else -> editor.putString(key, buffer.toString())
                    }
                }
                "set" -> {
                    editor.putStringSet(key, set)
                    set = null
                }
            }
        }

        override fun close() {
            stream?.close()
            stream = null
            writer = null
        }
    }
}
