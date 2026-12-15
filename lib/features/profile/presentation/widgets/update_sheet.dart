import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n_extensions.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../application/update_controller.dart';

/// Runs a check, then tells the reader the result: a sheet when there is a
/// newer build, a short message when there is not.
Future<void> checkForUpdate(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final controller = ref.read(updateControllerProvider.notifier);

  // A build that is already found, or half downloaded, goes straight to the
  // sheet instead of asking GitHub again.
  var state = ref.read(updateControllerProvider);
  if (state is! UpdateAvailable &&
      state is! UpdateDownloading &&
      !(state is UpdateFailed && state.release != null)) {
    await controller.check();
    state = ref.read(updateControllerProvider);
  }
  if (!context.mounted) return;

  switch (state) {
    case UpdateUpToDate():
      AppToast.show(context, l10n.updateUpToDate);
    case UpdateFailed(release: null):
      AppToast.show(context, l10n.updateFailed, success: false);
    case UpdateAvailable() || UpdateDownloading() || UpdateFailed():
      await showAppSheet<void>(context, builder: (_) => const UpdateSheet());
    default:
      break;
  }
}

/// Shows the new version, its notes, and the Update button with progress.
class UpdateSheet extends ConsumerWidget {
  const UpdateSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(updateControllerProvider);
    final release = switch (state) {
      UpdateAvailable(:final release) => release,
      UpdateDownloading(:final release) => release,
      UpdateFailed(:final release) => release,
      _ => null,
    };
    if (release == null) return const SizedBox.shrink();

    final downloading = state is UpdateDownloading;
    final notes = release.notes.trim();

    return AppSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.updateAvailable(release.versionName),
            style: AppText.sheetTitle,
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              l10n.updateNotes,
              style: AppText.sans(size: 12, color: AppColors.faintest),
            ),
            const SizedBox(height: 6),
            Text(
              notes,
              style: AppText.sans(
                size: 14,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (state is UpdateFailed) ...[
            Text(
              l10n.updateFailed,
              style: AppText.sans(
                size: 13,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (downloading) ...[
            LinearProgressIndicator(
              value: state.progress,
              color: AppColors.ink,
              backgroundColor: AppColors.starEmpty,
              minHeight: 4,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.updateDownloading,
              textAlign: TextAlign.center,
              style: AppText.sans(size: 13, color: AppColors.muted),
            ),
          ] else
            PrimaryButton(
              label: state is UpdateFailed
                  ? l10n.updateRetry
                  : l10n.updateButton,
              onPressed: () => ref
                  .read(updateControllerProvider.notifier)
                  .downloadAndInstall(),
            ),
        ],
      ),
    );
  }
}
