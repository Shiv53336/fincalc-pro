import 'package:share_plus/share_plus.dart';
import '../utils/once.dart';
import 'messenger.dart';

Future<void> shareText(String text) => once('share', () async {
      try {
        await SharePlus.instance.share(ShareParams(text: text));
      } catch (_) {
        showMessage('Couldn’t open the share menu. Please try again.');
      }
    });

/// False when the person closed the share menu without sending.
Future<bool> shareFile(String path, {String? text}) async {
  final result = await SharePlus.instance.share(ShareParams(files: [XFile(path)], text: text));
  return result.status != ShareResultStatus.dismissed;
}
