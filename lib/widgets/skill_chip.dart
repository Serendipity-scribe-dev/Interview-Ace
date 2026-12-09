import 'package:flutter/material.dart';

/// Green chip for a matched skill, orange chip for a missing one.
class SkillChip extends StatelessWidget {
  final String label;
  final bool matched;

  const SkillChip({super.key, required this.label, required this.matched});

  @override
  Widget build(BuildContext context) {
    final color = matched ? Colors.green : Colors.orange;
    return Chip(
      avatar: Icon(
        matched ? Icons.check_circle : Icons.warning_amber_rounded,
        size: 18,
        color: color,
      ),
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
    );
  }
}
