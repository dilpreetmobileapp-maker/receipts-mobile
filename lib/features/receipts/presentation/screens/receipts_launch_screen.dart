import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../shared/brand/brand_mark.dart';
import '../../../../shared/loaders/loading_indicator.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/app_text.dart';
import '../viewmodels/receipts_launch_view_model.dart';
import '../viewmodels/workspace_controller.dart';

/// Short gate after "Launch": connected → receipts, never connected → setup.
class ReceiptsLaunchScreen extends StatefulWidget {
  const ReceiptsLaunchScreen({super.key});

  @override
  State<ReceiptsLaunchScreen> createState() => _ReceiptsLaunchScreenState();
}

class _ReceiptsLaunchScreenState extends State<ReceiptsLaunchScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolve());
  }

  Future<void> _resolve() async {
    if (!mounted) return;
    // Multi-company receipts need `X-Workspace-Id` on connection checks too.
    final workspace = context.read<WorkspaceController>();
    await workspace.load();
    if (!mounted) return;
    if (workspace.needsSelection ||
        workspace.phase == WorkspacePhase.empty ||
        workspace.phase == WorkspacePhase.error) {
      context.go(AppRoutes.receipts);
      return;
    }

    final destination =
        await context.read<ReceiptsLaunchViewModel>().resolveDestination();
    if (!mounted) return;
    context.go(
      switch (destination) {
        ReceiptsDestination.inbox => AppRoutes.receipts,
        ReceiptsDestination.chooseAccountingSoftware =>
          AppRoutes.chooseAccountingSoftware,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final logoWidth =
        (MediaQuery.sizeOf(context).width * 0.62).clamp(200.0, 320.0);

    return AppScaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLockup(maxWidth: logoWidth),
            const VGap.lg(),
            const LoadingIndicator(size: 22, color: AppColors.accent),
            const VGap.md(),
            const AppText(
              'Opening Receipts…',
              variant: AppTextVariant.bodySecondary,
            ),
          ],
        ),
      ),
    );
  }
}
