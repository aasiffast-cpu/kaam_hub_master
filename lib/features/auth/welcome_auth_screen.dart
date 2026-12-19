import 'package:flutter/material.dart';

import '../../services/auth_notifier.dart';
import 'role_selection_screen.dart';

/// Welcome Auth Gateway delegating to the KaamHub Choose Role experience.
class WelcomeAuthScreen extends StatelessWidget {
  final AuthNotifier? authNotifier;

  const WelcomeAuthScreen({super.key, this.authNotifier});

  @override
  Widget build(BuildContext context) {
    return RoleSelectionScreen(authNotifier: authNotifier);
  }
}
