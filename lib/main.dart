import 'dart:async';
import 'package:flutter/material.dart';
import 'constants/app_info.dart';
import 'constants/colors.dart';
import 'screens/emi_calculator.dart';
import 'screens/home_screen.dart';
import 'screens/income_tax_screen.dart';
import 'screens/sip_calculator.dart';
import 'screens/welcome_screen.dart';
import 'services/ad_service.dart';
import 'services/analytics_service.dart';
import 'services/app_settings.dart';
import 'services/messenger.dart';
import 'services/nudge_service.dart';
import 'services/premium_manager.dart';
import 'services/purchase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Only what the first screen needs, all of it read from the phone.
  await PremiumManager.init();
  await AppSettings.init();
  runApp(const FinCalcProApp());

  // The rest runs behind it, so a slow Google service never holds the app up.
  AnalyticsService.initialize();
  unawaited(NudgeService.recordInstallDate());
  unawaited(AnalyticsService.logAppOpened());
  unawaited(PurchaseService().sync());
  unawaited(AdService.start());
}

class FinCalcProApp extends StatelessWidget {
  const FinCalcProApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: AppSettings.themeMode,
        builder: (context, mode, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppInfo.name,
          scaffoldMessengerKey: messengerKey,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: mode,
          home: AppSettings.onboardingComplete ? const MainNavigationScreen() : const WelcomeScreen(),
        ),
      );
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);
  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _tab = 0;

  /// Tabs opened so far. They stay alive, so nothing typed is lost.
  final Set<int> _opened = {0};

  static const _tabs = [
    (Icons.home_rounded, 'Home', HomeScreen()),
    (Icons.receipt_long_rounded, 'Tax', IncomeTaxInputScreen()),
    (Icons.show_chart_rounded, 'Invest', SipCalculatorScreen()),
    (Icons.home_work_rounded, 'Loans', EmiCalculatorScreen()),
  ];

  void _open(int i) => setState(() {
        FocusManager.instance.primaryFocus?.unfocus();
        _tab = i;
        _opened.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Back goes to Home first, and closes the app only from there.
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(0);
      },
      child: Scaffold(
        body: IndexedStack(index: _tab, children: [
          for (int i = 0; i < _tabs.length; i++)
            TickerMode(enabled: i == _tab, child: _opened.contains(i) ? _tabs[i].$3 : const SizedBox.shrink()),
        ]),
        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: c.card,
            surfaceTintColor: Colors.transparent,
            indicatorColor: c.accentSoft,
            iconTheme: WidgetStateProperty.resolveWith(
                (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.accent : c.textLight)),
            labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                fontSize: 12,
                fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                color: s.contains(WidgetState.selected) ? c.accent : c.textLight)),
          ),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: _open,
            height: 68,
            destinations: [
              for (final (icon, label, _) in _tabs) NavigationDestination(icon: Icon(icon), label: label, tooltip: ''),
            ],
          ),
        ),
      ),
    );
  }
}
