import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../main.dart';
import '../services/app_settings.dart';
import 'tools.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pages = PageController();
  final TextEditingController _name = TextEditingController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await AppSettings.setUserName(_name.text);
    await AppSettings.finishOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const MainNavigationScreen()));
  }

  void _skip() {
    if (_page == 2) {
      _name.clear();
      _finish();
    } else {
      _pages.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                    padding: const EdgeInsets.only(right: 12, top: 4),
                    child: TextButton(onPressed: _skip, child: const Text('Skip'))),
              ),
              Expanded(
                child: PageView(controller: _pages, onPageChanged: (i) => setState(() => _page = i), children: [
                  _Slide(
                      icon: Icons.calculate_rounded,
                      title: 'Your complete financial toolkit',
                      text: '$toolCount tools for tax, loans and investments, all in one place.'),
                  const _Slide(
                      icon: Icons.trending_up_rounded,
                      title: 'Smart decisions, not guesswork',
                      text: 'SIP, EMI and tax: see real numbers in seconds.'),
                  _Slide(
                    icon: Icons.person_rounded,
                    title: 'What should we call you?',
                    text: 'Only for the greeting on Home. You can leave it empty.',
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      keyboardType: TextInputType.name,
                      maxLength: 40,
                      onSubmitted: (_) => _finish(),
                      decoration: const InputDecoration(labelText: 'Your first name (optional)', counterText: ''),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(
                  label: 'Page ${_page + 1} of 3',
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (int i = 0; i < 3; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: i == _page ? c.accent : c.border, borderRadius: BorderRadius.circular(4)),
                      ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _page < 2
                        ? () => _pages.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeInOut)
                        : _finish,
                    child: Text(_page < 2 ? 'Next' : 'Get started'),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Scrolls when it doesn't fit: held sideways, with large text, or with the
/// keyboard open. The box being typed in then stays in view.
class _Slide extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final Widget? child;
  const _Slide({required this.icon, required this.title, required this.text, this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(builder: (context, box) {
      final bool low = box.maxHeight < 330;
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (!(low && child != null)) ...[
              Container(
                width: low ? 48 : 80,
                height: low ? 48 : 80,
                decoration: BoxDecoration(gradient: c.headerGradient, borderRadius: BorderRadius.circular(low ? 14 : 24)),
                child: Icon(icon, color: Colors.white, size: low ? 26 : 40),
              ),
              SizedBox(height: low ? 12 : 28),
            ],
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: low ? 20 : 24, fontWeight: FontWeight.w800, color: c.text, height: 1.3)),
            const SizedBox(height: 10),
            Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: c.textMed, height: 1.5)),
            if (child != null) ...[const SizedBox(height: 20), child!],
            const SizedBox(height: 8),
          ]),
        ),
      );
    });
  }
}
