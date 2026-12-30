import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/premium_manager.dart';
import '../services/purchase_service.dart';
import 'premium_nudge_sheet.dart';
import 'shared_widgets.dart';

/// Shows [child] to Premium users, and an offer in its place to everyone else.
/// "Maybe later" folds the offer to one line and leaves the page as it is.
class PremiumGate extends StatefulWidget {
  final Widget child;
  final String featureName, description;
  const PremiumGate({Key? key, required this.child, required this.featureName, required this.description})
      : super(key: key);

  @override
  State<PremiumGate> createState() => _PremiumGateState();
}

class _PremiumGateState extends State<PremiumGate> {
  bool _folded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = PurchaseService();
    return ListenableBuilder(
      listenable: Listenable.merge([PremiumManager.notifier, store.busy, store.price]),
      builder: (context, _) {
        if (PremiumManager.isPremium) return widget.child;
        if (_folded) {
          return AppCard(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                minTileHeight: 52,
                leading: Icon(Icons.lock_outline_rounded, color: c.gold),
                title: Text('${widget.featureName} is part of Premium',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
                trailing: Icon(Icons.expand_more_rounded, color: c.textLight),
                onTap: () => setState(() => _folded = false),
              ),
            ),
          );
        }
        return AppCard(
          color: c.goldSoft,
          borderColor: c.gold,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.lock_rounded, color: c.gold, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.featureName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text)),
                  const SizedBox(height: 4),
                  Text(widget.description, style: TextStyle(fontSize: 13, height: 1.45, color: c.textMed)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            GoldButton(
              label: 'Unlock Premium for ${store.price.value}',
              busy: store.busy.value,
              onPressed: () => showPremiumDialog(context),
            ),
            TextButton(
                onPressed: () => setState(() => _folded = true),
                child: Text('Maybe later', style: TextStyle(color: c.text))),
          ]),
        );
      },
    );
  }
}

Future<void> showPremiumDialog(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Go Premium'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('One payment, once. No subscription.'),
          const SizedBox(height: 12),
          for (final f in premiumFeatures) PremiumBullet(f),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Later')),
          GoldButton(
            label: 'Buy for ${PurchaseService().price.value}',
            onPressed: () {
              Navigator.pop(context);
              PurchaseService().buyPremium();
            },
          ),
        ],
      ),
    );
