// date_section_header.dart — Timeline date section header
// PRD.md §6.2: "large, generous, legible date headers on the timeline"
// REQUIREMENTS.md TML-02

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Large date section header for the timeline.
/// PRD.md §6.2: "Inter 600, 28–32sp, generous letter-spacing"
class DateSectionHeader extends StatelessWidget {
  final String label;

  const DateSectionHeader({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: SelfexTextStyles.dateHeader(context),
    );
  }
}
