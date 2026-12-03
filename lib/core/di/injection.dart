import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../features/authentication/data/datasources/auth_remote_datasource.dart';
import '../../features/authentication/data/repositories/auth_repository_impl.dart';
import '../../features/authentication/data/services/oauth_browser.dart';
import '../../features/authentication/domain/repositories/auth_repository.dart';
import '../../features/authentication/domain/usecases/session_usecases.dart';
import '../../features/authentication/domain/usecases/sign_in_usecase.dart';
import '../../features/authentication/domain/usecases/sign_up_usecase.dart';
import '../../features/authentication/presentation/session/session_controller.dart';
import '../../features/authentication/presentation/viewmodels/sign_in_view_model.dart';
import '../../features/authentication/presentation/viewmodels/sign_up_view_model.dart';
import '../../features/authentication/presentation/viewmodels/social_sign_in_view_model.dart';
import '../../features/authentication/presentation/viewmodels/two_step_view_model.dart';
import '../../features/receipts/data/datasources/accounting_remote_datasource.dart';
import '../../features/receipts/data/datasources/receipts_remote_datasource.dart';
import '../../features/receipts/data/repositories/accounting_repository_impl.dart';
import '../../features/receipts/data/repositories/receipts_repository_impl.dart';
import '../../features/receipts/domain/repositories/accounting_repository.dart';
import '../../features/receipts/domain/repositories/receipts_repository.dart';
import '../../features/receipts/domain/usecases/accounting_usecases.dart';
import '../../features/receipts/domain/usecases/receipt_usecases.dart';
import '../../features/receipts/presentation/services/receipt_file_picker.dart';
import '../../features/receipts/presentation/services/receipts_sync.dart';
import '../../features/receipts/presentation/viewmodels/accounting_connect_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipt_detail_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipt_inbox_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipt_upload_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipts_launch_view_model.dart';
import '../../features/receipts/presentation/viewmodels/workspace_controller.dart';
import '../config/app_environment.dart';
import '../network/dio_factory.dart';
import '../network/token_refresher.dart';
import '../network/workspace_store.dart';
import '../routes/app_router.dart';
import '../storage/token_storage.dart';

/// Composition root. Build once at startup; pass overrides in tests.
class AppDependencies {
  AppDependencies._({
    required this.environment,
    required this.session,
    required List<SingleChildWidget> providers,
  }) : _providers = providers;

  factory AppDependencies.create({
    AppEnvironment? environment,
    TokenStorage? tokenStorage,
    WorkspaceIdStorage? workspaceIdStorage,
    HttpClientAdapter? httpClientAdapter,
    ReceiptFilePicker? filePicker,
    FileHeaderReader? fileHeaderReader,
    OAuthBrowser? oauthBrowser,
  }) {
    final env = environment ?? AppEnvironment.fromDefines();
    final tokenStore = TokenStore(tokenStorage ?? SecureTokenStorage());
    final workspaceStore = WorkspaceStore(workspaceIdStorage);

    // Both the refresher and the session are referenced lazily from
    // callbacks, so they can be wired after the clients exist.
    late final AuthRemoteDataSource authRemote;
    late final SessionController session;

    final refresher = TokenRefresher(
      tokenStore: tokenStore,
      refresh: (token) => authRemote.refresh(token),
      onSessionExpired: () => session.expire(),
    );

    Dio client(String baseUrl, {WorkspaceStore? workspaces}) =>
        DioFactory.create(
          baseUrl: baseUrl,
          environment: env,
          tokenStore: tokenStore,
          refresher: refresher,
          httpClientAdapter: httpClientAdapter,
          workspaceStore: workspaces,
        );

    authRemote = AuthRemoteDataSourceImpl(client(env.ssoBaseUrl));
    final AuthRepository authRepository = AuthRepositoryImpl(
      remote: authRemote,
      tokenStore: tokenStore,
      oauthBrowser: oauthBrowser ?? const SystemOAuthBrowser(),
      oauthCallbackUrl: env.oauthCallbackUrl,
    );

    // One shared receipts Dio so every call (upload, inbox, accounting)
    // carries the same `X-Workspace-Id` when a company is selected.
    final receiptsDio = client(env.receiptsBaseUrl, workspaces: workspaceStore);

    final ReceiptsRepository receiptsRepository = ReceiptsRepositoryImpl(
      remote: ReceiptsRemoteDataSourceImpl(
        receiptsDio,
        uploadTimeout: env.uploadTimeout,
      ),
      readHeader: fileHeaderReader,
    );

    final AccountingRepository accountingRepository = AccountingRepositoryImpl(
      AccountingRemoteDataSourceImpl(receiptsDio),
    );

    final listWorkspaces = ListWorkspacesUseCase(receiptsRepository);
    late final WorkspaceController workspaceController;
    workspaceController = WorkspaceController(
      listWorkspaces: listWorkspaces,
      store: workspaceStore,
    );

    session = SessionController(
      restoreSession: RestoreSessionUseCase(authRepository),
      getCurrentUser: GetCurrentUserUseCase(authRepository),
      signOut: SignOutUseCase(authRepository),
      clearSession: ClearSessionUseCase(authRepository),
      workspaceStore: workspaceStore,
      onSessionEnded: workspaceController.clear,
    );
    final signIn = SignInUseCase(authRepository);
    final signUp = SignUpUseCase(authRepository);
    final resendActivation = ResendActivationUseCase(authRepository);
    final socialSignIn = SocialSignInUseCase(authRepository);
    final verifyMfa = VerifyMfaUseCase(authRepository);
    final getProfile = GetReceiptsProfileUseCase(receiptsRepository);
    final uploadReceipt = UploadReceiptUseCase(receiptsRepository);
    final getStatuses = GetReceiptStatusesUseCase(receiptsRepository);
    final listReceipts = ListReceiptsUseCase(receiptsRepository);
    final getStats = GetReceiptStatsUseCase(receiptsRepository);
    final getReceipt = GetReceiptDetailUseCase(receiptsRepository);
    final getReceiptFile = GetReceiptFileUseCase(receiptsRepository);
    final deleteReceipt = DeleteReceiptUseCase(receiptsRepository);
    final reExtract = ReExtractReceiptUseCase(receiptsRepository);
    final checkConnection = CheckAccountingConnectionUseCase(accountingRepository);
    final loadOnboarding = LoadAccountingOnboardingUseCase(accountingRepository);
    final getAccountingStatus = GetAccountingStatusUseCase(accountingRepository);
    final connectAccounting = ConnectAccountingUseCase(accountingRepository);
    final linkOrganisation = LinkOrganisationUseCase(accountingRepository);
    final picker = filePicker ?? DeviceReceiptFilePicker();
    final receiptsSync = ReceiptsSync();

    return AppDependencies._(
      environment: env,
      session: session,
      providers: [
        Provider<AppEnvironment>.value(value: env),
        ChangeNotifierProvider<SessionController>.value(value: session),
        ChangeNotifierProvider<WorkspaceController>.value(
          value: workspaceController,
        ),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ReceiptsRepository>.value(value: receiptsRepository),
        Provider<AccountingRepository>.value(value: accountingRepository),
        Provider<ReceiptsSync>.value(value: receiptsSync),
        Provider<SignInViewModelFactory>.value(
          value: () => SignInViewModel(
            signInUseCase: signIn,
            resendActivation: resendActivation,
            session: session,
          ),
        ),
        Provider<SignUpViewModelFactory>.value(
          value: () => SignUpViewModel(signUpUseCase: signUp),
        ),
        Provider<SocialSignInViewModelFactory>.value(
          value: () => SocialSignInViewModel(
            socialSignIn: socialSignIn,
            session: session,
          ),
        ),
        Provider<TwoStepViewModelFactory>.value(
          value: (challenge) => TwoStepViewModel(
            challenge: challenge,
            verifyMfa: verifyMfa,
            session: session,
          ),
        ),
        Provider<ReceiptUploadViewModelFactory>.value(
          value: () => ReceiptUploadViewModel(
            getProfile: getProfile,
            uploadReceipt: uploadReceipt,
            getStatuses: getStatuses,
            filePicker: picker,
            sync: receiptsSync,
          ),
        ),
        Provider<ReceiptsLaunchViewModelFactory>.value(
          value: () => ReceiptsLaunchViewModel(checkConnection: checkConnection),
        ),
        Provider<AccountingConnectViewModelFactory>.value(
          value: () => AccountingConnectViewModel(
            loadOnboarding: loadOnboarding,
            connect: connectAccounting,
            linkOrganisation: linkOrganisation,
            checkConnection: checkConnection,
          ),
        ),
        Provider<ReceiptInboxViewModelFactory>.value(
          value: () => ReceiptInboxViewModel(
            listReceipts: listReceipts,
            getStats: getStats,
            checkConnection: checkConnection,
            getAccountingStatus: getAccountingStatus,
            sync: receiptsSync,
          ),
        ),
        Provider<ReceiptDetailViewModelFactory>.value(
          value: (id) => ReceiptDetailViewModel(
            receiptId: id,
            getReceipt: getReceipt,
            getFile: getReceiptFile,
            deleteReceipt: deleteReceipt,
            reExtract: reExtract,
            sync: receiptsSync,
          ),
        ),
      ],
    );
  }

  final AppEnvironment environment;
  final SessionController session;
  final List<SingleChildWidget> _providers;

  List<SingleChildWidget> get providers => List.unmodifiable(_providers);
}
