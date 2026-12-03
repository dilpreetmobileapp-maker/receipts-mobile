import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../domain/usecases/accounting_usecases.dart';

enum ReceiptsDestination { inbox, chooseAccountingSoftware }

/// Decides where "Launch" lands, like the website's accounting gate:
/// connected (or a transient error) → inbox, never connected → onboarding.
class ReceiptsLaunchViewModel extends ChangeNotifier {
  ReceiptsLaunchViewModel({
    required CheckAccountingConnectionUseCase checkConnection,
  }) : _checkConnection = checkConnection;

  final CheckAccountingConnectionUseCase _checkConnection;

  Future<ReceiptsDestination> resolveDestination() async {
    final result = await _checkConnection();
    return switch (result) {
      Success(:final data) when data.needsOnboarding =>
        ReceiptsDestination.chooseAccountingSoftware,
      _ => ReceiptsDestination.inbox,
    };
  }
}
