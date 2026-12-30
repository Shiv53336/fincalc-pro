import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../constants/colors.dart';
import '../services/ad_service.dart';
import '../services/app_settings.dart';
import '../services/messenger.dart';
import '../services/premium_manager.dart';
import '../services/purchase_service.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';
import 'premium_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _name = TextEditingController(text: AppSettings.userName.value);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    FocusScope.of(context).unfocus();
    await AppSettings.setUserName(_name.text);
    showMessage(_name.text.trim().isEmpty ? 'Name removed.' : 'Name saved.');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = PurchaseService();
    void open(Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

    Widget row(IconData icon, String title, {String? note, VoidCallback? onTap}) => ListTile(
          minTileHeight: 56,
          leading: Icon(icon),
          title: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.text)),
          subtitle: note == null ? null : Text(note, style: TextStyle(fontSize: 13, color: c.textLight)),
          trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );

    return CalcPage(title: 'Settings', ad: false, children: [
      const SectionTitle('Your name'),
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.words,
        keyboardType: TextInputType.name,
        maxLength: 40,
        onSubmitted: (_) => _saveName(),
        decoration: const InputDecoration(
            labelText: 'First name', helperText: 'Used in the greeting on Home, and kept on this phone.', counterText: ''),
      ),
      OutlinedButton(onPressed: _saveName, child: const Text('Save name')),
      ValueListenableBuilder(
        valueListenable: AppSettings.themeMode,
        builder: (context, mode, _) => ChoiceBar(
          title: 'Appearance',
          labels: const ['Same as phone', 'Light', 'Dark'],
          selected: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark].indexOf(mode),
          onChanged: (i) => AppSettings.setThemeMode(const [ThemeMode.system, ThemeMode.light, ThemeMode.dark][i]),
        ),
      ),
      const SizedBox(height: 4),
      ListenableBuilder(
        listenable: Listenable.merge([PremiumManager.notifier, store.busy, store.price, AdService.hasChoices]),
        builder: (context, _) => AppCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: Column(children: [
              row(Icons.auto_awesome_rounded, 'Premium',
                  note: PremiumManager.isPremium ? 'Active. Thank you!' : '${store.price.value}, one payment',
                  onTap: () => open(const PremiumScreen())),
              row(Icons.restore_rounded, 'Restore an earlier purchase',
                  note: store.busy.value ? 'Asking the store…' : null,
                  onTap: store.busy.value ? null : store.restorePurchases),
              if (AdService.hasChoices.value)
                row(Icons.ads_click_rounded, 'Ad choices', onTap: AdService.showChoices),
              row(Icons.privacy_tip_outlined, 'Privacy policy', onTap: () => open(const PrivacyScreen())),
              row(Icons.description_outlined, 'Open-source licences',
                  onTap: () => showLicensePage(
                      context: context, applicationName: AppInfo.name, applicationVersion: AppInfo.version)),
              row(Icons.info_outline_rounded, 'Version ${AppInfo.version}${AppInfo.isTest ? ', test app' : ''}'),
            ]),
          ),
        ),
      ),
    ]);
  }
}
