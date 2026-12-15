import 'package:flutter/material.dart';

import '../l10n_extensions.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

/// A thin ink bar shown above the app when a newer build is ready.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.version, required this.onTap});

  final String version;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            context.l10n.updateBanner(version),
            textAlign: TextAlign.center,
            style: AppText.sans(size: 13, color: AppColors.paper),
          ),
        ),
      ),
    );
  }
}
