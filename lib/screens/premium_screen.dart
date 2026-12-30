import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../constants/colors.dart';
import '../services/analytics_service.dart';
import '../services/premium_manager.dart';
import '../services/purchase_service.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'tools.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = PurchaseService();
    // The same icon as on Home.
    IconData iconOf(String tool) => allTools.firstWhere((t) => t.name == tool).icon;
    return ListenableBuilder(
      listenable: Listenable.merge([PremiumManager.notifier, store.busy, store.price]),
      builder: (context, _) {
        final bool premium = PremiumManager.isPremium;
        return CalcPage(title: '${AppInfo.name} Premium', ad: false, children: [
          ResultCard(
            title: premium ? 'Thank you' : 'One payment, once. No subscription.',
            value: premium ? 'You’re Premium' : store.price.value,
            note: premium ? 'Everything below is open, and there are no ads.' : 'Everything below, for good.',
          ),
          _Feature(iconOf('Loan Prepayment'), c.gold, 'Loan Prepayment',
              'The full table of what you pay and still owe, and a PDF of it.'),
          _Feature(iconOf('Goal Planner'), c.accent, 'Goal Planner', 'Save as many goals as you like, each with a yearly table.'),
          _Feature(iconOf('Financial Health Score'), c.success, 'Financial Health Score', 'All six parts of your score, with tips.'),
          _Feature(iconOf('Save & Compare'), c.purple, 'Save & Compare',
              'Keep as many calculations as you like and compare two side by side.'),
          _Feature(Icons.picture_as_pdf_rounded, c.accent, 'Unlimited PDFs', 'Free use stops at 3 a month.'),
          _Feature(Icons.block_rounded, c.danger, 'No ads', 'None on any of the $toolCount tools.'),
          if (!premium) ...[
            GoldButton(
              label: 'Buy Premium for ${store.price.value}',
              busy: store.busy.value,
              onPressed: () {
                AnalyticsService.logPremiumPromptShown('premium_screen');
                store.buyPremium();
              },
            ),
            TextButton(
                onPressed: store.busy.value ? null : store.restorePurchases,
                child: const Text('Restore an earlier purchase')),
          ],
          Text(
            premium
                ? 'Premium belongs to this store account and works on your other phones too: use Restore there.'
                : 'Works on every phone with the same store account. Google Play’s terms apply to the payment.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: c.textLight, height: 1.5),
          ),
        ]);
      },
    );
  }
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, about;
  const _Feature(this.icon, this.color, this.title, this.about);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      child: Row(children: [
        Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.text)),
            const SizedBox(height: 2),
            Text(about, style: TextStyle(fontSize: 13, color: c.textLight, height: 1.4)),
          ]),
        ),
      ]),
    );
  }
}
