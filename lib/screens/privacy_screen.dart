import 'package:flutter/material.dart';
import '../constants/app_info.dart';
import '../constants/colors.dart';
import '../widgets/calc_page.dart';
import '../widgets/shared_widgets.dart';

/// The same words as privacy_policy.html in this project (a test compares
/// them). Change both together.
const String privacyUpdated = '30 December 2026';

const List<(String, List<String>)> privacyPolicy = [
  ('In short', [
    'Your figures stay on your phone. We have no server, and there is no account to make.',
    'The free version shows ads from Google. To do that, Google collects some data about your phone, described below. Premium shows no ads.',
  ]),
  ('What stays on your phone', [
    'What you type into the calculators, such as salary, loans and savings, is worked out on your phone. It is not sent to us or to Google.',
    'The app keeps a few things on the phone so that they are there next time: your first name if you gave one, your light or dark choice, the goals and calculations you saved, how many PDFs you shared this month, the day you first opened the app, when an offer was last shown, and whether you have Premium.',
    'Deleting the app, or clearing its data in the phone’s settings, removes all of it. Your phone’s own backup may keep a copy in your Google account.',
  ]),
  ('Ads (Google AdMob)', [
    'In the free version Google shows the ads. Google may collect your phone’s advertising ID, its IP address and rough location, the kind of phone, and how you use the ads. It uses this to show and measure ads and to stop fraud.',
    'You can reset or delete the advertising ID in your phone’s settings, under Google and then Ads. Where the law asks for it, such as in Europe and the UK, the app asks before ads use your data, and you can change your answer in Settings.',
    'Google explains how it uses this data at policies.google.com/technologies/partner-sites.',
  ]),
  ('Buying Premium (Google Play)', [
    'Google Play takes the payment. We never see your card or bank details. When the app opens it asks Google Play whether this account owns Premium.',
  ]),
  ('Sharing', [
    'A result or PDF leaves your phone only when you press Share and choose where to send it.',
  ]),
  ('Children', [
    'The app is made for adults who manage money. It is not meant for children under 13.',
  ]),
  ('Changes and contact', [
    'If this policy changes, the date above changes too.',
    'Questions: ${AppInfo.contactEmail}',
  ]),
];

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Lets people copy the address.
    return SelectionArea(
        child: CalcPage(title: 'Privacy Policy', ad: false, children: [
      Text('Last changed on $privacyUpdated', style: TextStyle(fontSize: 13, color: c.textLight)),
      for (final (title, lines) in privacyPolicy)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
            CardTitle(title),
            for (final l in lines) Text(l, style: TextStyle(fontSize: 14, height: 1.5, color: c.textMed)),
          ]),
        ),
    ]));
  }
}
