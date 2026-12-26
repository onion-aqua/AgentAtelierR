import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_localization.dart';
import 'chat_segments.dart';

/// Keep even an unbroken line out of a single enormous native paragraph.
/// Selection stays local to each visible block. Copy uses the complete text.
Future<void> showFullChatMessage(
  BuildContext context, {
  required AppLanguage language,
  required String text,
}) {
  const blockSize = 1024;
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(
          title: Text(language.text('消息全文', 'Full message', 'メッセージ全文')),
          actions: [
            IconButton(
              icon: const Icon(Icons.copy_outlined),
              tooltip: language.text('复制全文', 'Copy full message', '全文をコピー'),
              onPressed: () async {
                String notice;
                try {
                  await Clipboard.setData(ClipboardData(text: text));
                  notice = language.text(
                    '已复制全文',
                    'Message copied',
                    '全文をコピーしました',
                  );
                } on PlatformException {
                  notice = language.text(
                    '复制失败，请分段选择要复制的文字',
                    'Copy failed. Select a shorter passage to copy.',
                    'コピーできません。短い範囲を選択してください。',
                  );
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(notice)));
                }
              },
            ),
          ],
        ),
        body: SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: (text.length / blockSize).ceil(),
            itemBuilder: (context, index) => SelectableText(
              text.substring(
                chatTextBoundary(text, index * blockSize),
                chatTextBoundary(text, (index + 1) * blockSize),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
