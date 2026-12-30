import 'package:share_plus/share_plus.dart';

Future<void> shareText(String text) async {
  await SharePlus.instance.share(ShareParams(text: text));
}

/// False when the person closed the share menu without sending.
Future<bool> shareFile(String path, {String? text}) async {
  final result = await SharePlus.instance.share(ShareParams(files: [XFile(path)], text: text));
  return result.status != ShareResultStatus.dismissed;
}
