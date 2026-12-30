import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/analytics_service.dart';
import '../services/nudge_service.dart';
import '../services/purchase_service.dart';
import 'shared_widgets.dart';

/// What Premium holds. Every offer in the app reads this one list.
const List<String> premiumFeatures = [
  'Full loan prepayment table and PDF',
  'Unlimited goals, with a yearly table',
  'Health score details and tips',
  'Unlimited saved calculations',
  'Unlimited PDFs',
  'No ads',
];

class PremiumNudgeSheet extends StatelessWidget {
  final String headline, body;
  const PremiumNudgeSheet({Key? key, required this.headline, required this.body}) : super(key: key);

  /// Shows the offer unless it was shown in the last few days.
  static Future<void> showIfEligible(BuildContext context,
      {required String nudgeId, required String headline, required String body}) async {
    if (!await NudgeService.shouldShowNudge(nudgeId)) return;
    // Not over another page, dialog or sheet.
    if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    // Nor over another tab, where the person may be typing by now.
    if (!TickerMode.getNotifier(context).value) return;
    await NudgeService.markNudgeShown(nudgeId);
    await AnalyticsService.logPremiumPromptShown(nudgeId);
    if (context.mounted && TickerMode.getNotifier(context).value) await show(context, headline: headline, body: body);
  }

  static Future<void> show(BuildContext context, {required String headline, required String body}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (_) => PremiumNudgeSheet(headline: headline, body: body),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // The words scroll if they have to; both buttons always stay in view.
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(children: [
                Text(headline,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.text)),
                const SizedBox(height: 8),
                Text(body, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.textMed, height: 1.45)),
                const SizedBox(height: 14),
                for (final f in premiumFeatures) PremiumBullet(f),
                const SizedBox(height: 10),
              ]),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: PurchaseService().price,
            builder: (context, price, _) => GoldButton(
              label: 'Unlock Premium for $price',
              onPressed: () {
                Navigator.pop(context);
                PurchaseService().buyPremium();
              },
            ),
          ),
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text('Maybe later', style: TextStyle(color: c.textMed))),
        ]),
      ),
    );
  }
}

class PremiumBullet extends StatelessWidget {
  final String text;
  const PremiumBullet(this.text, {Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.check_circle_rounded, color: context.colors.success, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: context.colors.text))),
        ]),
      );
}
