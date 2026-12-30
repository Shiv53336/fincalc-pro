import 'package:flutter/material.dart';

/// Lets a message show on whichever screen is open, even when the pop-up that
/// started the work has closed.
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

void showMessage(String text, {int seconds = 5}) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: Duration(seconds: seconds)));
}
