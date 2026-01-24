import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/device_id.dart';
import '../core/preferences_service.dart';
import '../data/models/budget_config.dart';
import '../data/repositories/categories_repository.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/firestore/firestore_budget_repository.dart';
import '../data/repositories/firestore/firestore_manual_expenses_repository.dart';
import '../data/repositories/firestore/firestore_merchant_mapping_repository.dart';
import '../data/repositories/firestore/firestore_nudge_logs_repository.dart';
import '../data/repositories/firestore/firestore_spending_reports_repository.dart';
import '../data/repositories/firestore/firestore_spending_challenges_repository.dart';
import '../data/repositories/firestore/firestore_spending_wrapped_repository.dart';
import '../data/repositories/firestore/firestore_transactions_repository.dart';
import '../data/repositories/in_memory/in_memory_budget_repository.dart';
import '../data/repositories/in_memory/in_memory_manual_expenses_repository.dart';
import '../data/repositories/in_memory/in_memory_merchant_mapping_repository.dart';
import '../data/repositories/in_memory/in_memory_nudge_logs_repository.dart';
import '../data/repositories/in_memory/in_memory_spending_reports_repository.dart';
import '../data/repositories/in_memory/in_memory_spending_challenges_repository.dart';
import '../data/repositories/in_memory/in_memory_spending_wrapped_repository.dart';
import '../data/repositories/in_memory/in_memory_transactions_repository.dart';
import '../data/repositories/manual_expenses_repository.dart';
import '../data/repositories/merchant_mapping_repository.dart';
import '../data/repositories/nudge_logs_repository.dart';
import '../data/repositories/spending_reports_repository.dart';
import '../data/repositories/spending_challenges_repository.dart';
import '../data/repositories/spending_wrapped_repository.dart';
import '../data/repositories/transactions_repository.dart';
import '../data/seeds/sample_seed.dart';
import '../firebase_options.dart';

class AppBootstrap {
  const AppBootstrap({
    required String userId,
    required this.preferences,
    required this.transactionsRepository,
    required this.merchantMappingRepository,
    required this.manualExpensesRepository,
    required this.nudgeLogsRepository,
    required this.spendingReportsRepository,
    required this.spendingChallengesRepository,
    required this.spendingWrappedRepository,
    required this.budgetsRepository,
    required this.categoriesRepository,
    required this.firebaseReady,
  }) : _deviceId = userId;

  final String _deviceId;
  String get userId =>
      firebaseReady ? (FirebaseAuth.instance.currentUser?.uid ?? _deviceId) : _deviceId;
  final PreferencesService preferences;
  final TransactionsRepository transactionsRepository;
  final MerchantMappingRepository merchantMappingRepository;
  final ManualExpensesRepository manualExpensesRepository;
  final NudgeLogsRepository nudgeLogsRepository;
  final SpendingReportsRepository spendingReportsRepository;
  final SpendingChallengesRepository spendingChallengesRepository;
  final SpendingWrappedRepository spendingWrappedRepository;
  final BudgetRepository budgetsRepository;
  final CategoriesRepository categoriesRepository;
  final bool firebaseReady;
}

Future<AppBootstrap> bootstrapApp() async {
  final deviceId = await DeviceIdService.getOrCreateUserId();
  final preferences = await PreferencesService.load();

  bool firebaseReady = false;
  FirebaseFirestore? firestore;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
    firestore = FirebaseFirestore.instance;
  } catch (e, st) {
    debugPrint('Firebase.initializeApp failed: $e');
    debugPrintStack(stackTrace: st);
    firebaseReady = false;
  }

  final categoriesRepository = CategoriesRepository();

  final TransactionsRepository transactionsRepository = firebaseReady && firestore != null
      ? FirestoreTransactionsRepository(firestore)
      : InMemoryTransactionsRepository(
          seed: SampleSeed.transactions(deviceId),
        );

  final MerchantMappingRepository merchantMappingRepository = firebaseReady && firestore != null
      ? FirestoreMerchantMappingRepository(firestore)
      : InMemoryMerchantMappingRepository(
          seed: SampleSeed.merchantMappings(deviceId),
        );

  final ManualExpensesRepository manualExpensesRepository = firebaseReady && firestore != null
      ? FirestoreManualExpensesRepository(firestore)
      : InMemoryManualExpensesRepository(
          seed: SampleSeed.manualExpenses(deviceId),
        );

  final NudgeLogsRepository nudgeLogsRepository = firebaseReady && firestore != null
      ? FirestoreNudgeLogsRepository(firestore)
      : InMemoryNudgeLogsRepository(
          seed: SampleSeed.nudgeLogs(deviceId),
        );

  final SpendingReportsRepository spendingReportsRepository =
      firebaseReady && firestore != null
          ? FirestoreSpendingReportsRepository(firestore)
          : InMemorySpendingReportsRepository(
              seed: SampleSeed.spendingReports(deviceId),
            );

  final SpendingChallengesRepository spendingChallengesRepository =
      firebaseReady && firestore != null
          ? FirestoreSpendingChallengesRepository(firestore)
          : InMemorySpendingChallengesRepository(
              seed: SampleSeed.spendingChallenges(deviceId),
            );

  final SpendingWrappedRepository spendingWrappedRepository =
      firebaseReady && firestore != null
          ? FirestoreSpendingWrappedRepository(firestore)
          : InMemorySpendingWrappedRepository(
              seed: SampleSeed.spendingWrapped(deviceId),
            );

  final BudgetRepository budgetsRepository = firebaseReady && firestore != null
      ? FirestoreBudgetRepository(firestore)
      : InMemoryBudgetRepository(
          seed: BudgetConfig.defaults(deviceId),
        );

  return AppBootstrap(
    userId: deviceId,
    preferences: preferences,
    transactionsRepository: transactionsRepository,
    merchantMappingRepository: merchantMappingRepository,
    manualExpensesRepository: manualExpensesRepository,
    nudgeLogsRepository: nudgeLogsRepository,
    spendingReportsRepository: spendingReportsRepository,
    spendingChallengesRepository: spendingChallengesRepository,
    spendingWrappedRepository: spendingWrappedRepository,
    budgetsRepository: budgetsRepository,
    categoriesRepository: categoriesRepository,
    firebaseReady: firebaseReady,
  );
}
