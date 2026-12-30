import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_info.dart';
import '../constants/colors.dart';
import '../services/app_settings.dart';
import '../services/nudge_service.dart';
import '../services/premium_manager.dart';
import '../services/purchase_service.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/calc_page.dart';
import '../widgets/premium_nudge_sheet.dart';
import '../widgets/shared_widgets.dart';
import 'premium_screen.dart';
import 'settings_screen.dart';
import 'tools.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Offer Premium to people who have used the app for two weeks.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (PremiumManager.isPremium) return;
      final days = await NudgeService.daysSinceInstall();
      if (days < 14 || !mounted) return;
      await PremiumNudgeSheet.showIfEligible(
        context,
        nudgeId: 'long_time_user',
        headline: 'You’ve used ${AppInfo.name} for $days days',
        body: 'Premium is one payment, once. No subscription.',
      );
    });
  }

  void _open(WidgetBuilder page) => Navigator.push(context, MaterialPageRoute<void>(builder: page));

  static String _greeting() {
    final hour = DateTime.now().hour;
    return hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([PremiumManager.notifier, AppSettings.userName, PurchaseService().price]),
      builder: (context, _) => _StatusBar(
        // Once the blue header has scrolled away the page itself is behind the clock.
        light: Theme.of(context).brightness == Brightness.dark,
        child: SingleChildScrollView(
        child: Column(children: [
          _StatusBar(light: true, child: _header(context)),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SectionTitle('Quick Calculate'),
                  const SizedBox(height: 10),
                  _Grid(minWidth: 140, items: (columns) => [
                    // One under the other, they look like the rows below.
                    for (final t in quickTools)
                      columns == 1 ? _ToolRow(t, () => _open(t.open)) : _QuickCard(t, () => _open(t.open)),
                  ]),
                  for (final (name, tools) in toolGroups) ...[
                    if (name == toolGroups.last.$1) const BannerAdWidget(),
                    const SizedBox(height: 12),
                    SectionTitle(name),
                    const SizedBox(height: 10),
                    _Grid(minWidth: 320, items: (_) => [for (final t in tools) _ToolRow(t, () => _open(t.open))]),
                  ],
                ]),
              ),
            ),
          ),
        ]),
      )),
    );
  }

  Widget _header(BuildContext context) {
    final String name = AppSettings.userName.value;
    final bool premium = PremiumManager.isPremium;
    return Container(
      decoration: BoxDecoration(
          gradient: context.colors.headerGradient,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24))),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name.isEmpty ? _greeting() : '${_greeting()}, $name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppPalette.onHeaderMuted, fontSize: 14)),
                      Row(children: [
                        const Flexible(
                            child: FitText(AppInfo.name,
                                alignment: Alignment.centerLeft,
                                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800))),
                        if (premium) const Padding(padding: EdgeInsets.only(left: 8), child: _ProTag()),
                      ]),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  if (!premium)
                    ElevatedButton(
                      onPressed: () => _open((_) => const PremiumScreen()),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppPalette.goldFill,
                          foregroundColor: AppPalette.onGold,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12)),
                      child: Text(PurchaseService().price.value, semanticsLabel: 'Premium, ${PurchaseService().price.value}'),
                    ),
                  IconButton(
                      onPressed: () => _open((_) => const SettingsScreen()),
                      icon: const Icon(Icons.settings_rounded, color: Colors.white),
                      tooltip: 'Settings'),
                ]),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.2))),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _open(taxTips.open),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                  gradient: AppPalette.goldGradient, borderRadius: BorderRadius.circular(12)),
                              child: Icon(taxTips.icon, color: AppPalette.onGold)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(taxTips.name,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                              Text(taxTips.about,
                                  style: const TextStyle(color: AppPalette.onHeaderMuted, fontSize: 13)),
                            ]),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppPalette.onHeaderMuted),
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// As many columns as fit, with every card in a row as tall as the tallest.
class _Grid extends StatelessWidget {
  final double minWidth;
  final List<Widget> Function(int columns) items;
  const _Grid({required this.minWidth, required this.items});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const double gap = 10;
        final double least = minWidth * textScaleOf(context).clamp(1.0, 1.6);
        final int columns = ((box.maxWidth + gap) / (least + gap)).floor().clamp(1, 4);
        final children = items(columns);
        return Column(spacing: gap, children: [
          for (int i = 0; i < children.length; i += columns)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: [
                for (int j = i; j < i + columns; j++)
                  Expanded(child: j < children.length ? children[j] : const SizedBox.shrink()),
              ]),
            ),
        ]);
      });
}

Color _tint(BuildContext context, ToolTint t) {
  final c = context.colors;
  return switch (t) {
    ToolTint.accent => c.accent,
    ToolTint.success => c.success,
    ToolTint.warning => c.warning,
    ToolTint.danger => c.danger,
    ToolTint.purple => c.purple,
    ToolTint.gold => c.gold,
  };
}

class _ToolIcon extends StatelessWidget {
  final Tool tool;
  const _ToolIcon(this.tool);
  @override
  Widget build(BuildContext context) {
    final Color tint = _tint(context, tool.tint);
    return Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Icon(tool.icon, color: tint, size: 22));
  }
}

class _Tappable extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _Tappable({required this.onTap, required this.child});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: context.colors.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), side: BorderSide(color: context.colors.borderLight)),
          child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: child),
        ),
      );
}

class _QuickCard extends StatelessWidget {
  final Tool tool;
  final VoidCallback onTap;
  const _QuickCard(this.tool, this.onTap);

  @override
  Widget build(BuildContext context) => _Tappable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _ToolIcon(tool),
            const SizedBox(height: 10),
            Text(tool.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.text)),
            const SizedBox(height: 2),
            Text(tool.about, style: TextStyle(fontSize: 12, color: context.colors.textLight)),
          ]),
        ),
      );
}

class _ToolRow extends StatelessWidget {
  final Tool tool;
  final VoidCallback onTap;
  const _ToolRow(this.tool, this.onTap);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Tappable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          _ToolIcon(tool),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 8, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(tool.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
                    if (tool.pro) const _ProTag(),
                  ]),
                  Text(tool.about, style: TextStyle(fontSize: 12, color: c.textLight)),
                ]),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textLight, size: 20),
        ]),
      ),
    );
  }
}

class _ProTag extends StatelessWidget {
  const _ProTag();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(gradient: AppPalette.goldGradient, borderRadius: BorderRadius.circular(6)),
        child: const Text('PRO',
            semanticsLabel: 'Premium', style: TextStyle(color: AppPalette.onGold, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}

/// The colour of the clock and the battery sign at the top of the phone. Other
/// pages get it from their title bar, which Home doesn't have.
class _StatusBar extends StatelessWidget {
  final bool light;
  final Widget child;
  const _StatusBar({required this.light, required this.child});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
            statusBarBrightness: light ? Brightness.dark : Brightness.light),
        child: child,
      );
}
