import 'package:flutter/material.dart';
import '../l10n/l10n_extension.dart';
import '../utils/password_policy.dart';

class PasswordRequirements extends StatelessWidget {
  final String password;
  const PasswordRequirements({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final rules = <(String, bool)>[
      (context.l10n.passwordRuleLength, PasswordPolicy.isLongEnough(password)),
      (context.l10n.passwordRuleUppercase, PasswordPolicy.hasUppercase(password)),
      (context.l10n.passwordRuleLowercase, PasswordPolicy.hasLowercase(password)),
      (context.l10n.passwordRuleNumber, PasswordPolicy.hasNumber(password)),
      (context.l10n.passwordRuleSymbol, PasswordPolicy.hasSymbol(password)),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: rules.map((rule) {
          final valid = rule.$2;
          final color = password.isEmpty
              ? Theme.of(context).colorScheme.onSurfaceVariant
              : valid ? Colors.green : Colors.redAccent;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(valid ? Icons.check_circle : Icons.cancel, size: 14, color: color),
              const SizedBox(width: 4),
              Text(rule.$1, style: TextStyle(fontSize: 11, color: color)),
            ],
          );
        }).toList(),
      ),
    );
  }
}
