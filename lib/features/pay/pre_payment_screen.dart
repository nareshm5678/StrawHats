import 'package:flutter/material.dart';
import 'package:spendception/app/bootstrap.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../core/merchant_key.dart';
import '../../data/models/budget_config.dart';
import '../../data/models/merchant_mapping.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spend_transaction.dart';
import 'models/payment_intent.dart';
import 'pin_payment_screen.dart';
import 'payment_complete_screen.dart';

class PrePaymentScreen extends StatefulWidget {
  const PrePaymentScreen({super.key, required this.intent});

  final PaymentIntent intent;

  @override
  State<PrePaymentScreen> createState() => _PrePaymentScreenState();
}

class _PrePaymentScreenState extends State<PrePaymentScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cooldownController;
  bool _loading = true;
  bool _rememberMapping = true;
  bool _saving = false;
  int _coolingSeconds = 3;
  SpendCategory? _selectedCategory;
  MerchantMapping? _existingMapping;
  List<SpendTransaction> _recentTransactions = [];
  BudgetConfig? _budgetConfig;

  @override
  void initState() {
    super.initState();
    _cooldownController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) {
      _loadContext();
    }
  }

  Future<void> _loadContext() async {
    final bootstrap = AppScope.of(context);
    MerchantMapping? mapping;
    List<SpendTransaction> recent = [];
    BudgetConfig? budgetConfig;
    SpendCategory category = bootstrap.categoriesRepository.byId('other');
    var coolingSeconds = _coolingSeconds;

    try {
      final merchantKey = normalizeMerchantKey(widget.intent.merchantName);
      mapping = await bootstrap.merchantMappingRepository.fetchMapping(
        userId: bootstrap.userId,
        merchantKey: merchantKey,
      );
      recent = await bootstrap.transactionsRepository.fetchRecentByMerchant(
        userId: bootstrap.userId,
        merchantKey: merchantKey,
        limit: 20,
      );
      budgetConfig = await bootstrap.budgetsRepository
          .watchBudget(bootstrap.userId)
          .first
          .timeout(
            const Duration(seconds: 4),
            onTimeout: () => BudgetConfig.defaults(bootstrap.userId),
          );
      category = mapping != null
          ? bootstrap.categoriesRepository.byId(mapping.categoryId)
          : bootstrap.categoriesRepository.byId('other');
      coolingSeconds = budgetConfig.coolingTimerSeconds;
    } catch (_) {
      budgetConfig = BudgetConfig.defaults(bootstrap.userId);
      coolingSeconds = budgetConfig.coolingTimerSeconds;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load context. Continuing with defaults.'),
          ),
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _existingMapping = mapping;
      _recentTransactions = recent;
      _selectedCategory = category;
      _coolingSeconds = coolingSeconds;
      _budgetConfig = budgetConfig;
      _loading = false;
    });
    if (_coolingSeconds > 0) {
      _cooldownController.duration = Duration(seconds: _coolingSeconds);
      _cooldownController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _cooldownController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository.categories;
    final selectedCategory = _selectedCategory ??
        bootstrap.categoriesRepository.byId('other');
    final insightLines = _buildInsightLines(selectedCategory.id);
    final showCooldown = !_essentialCategories.contains(selectedCategory.id) &&
        _coolingSeconds > 0;
    final ghostMoneyBreakdown = _ghostMoneyBreakdown(widget.intent.amount);
    final showGhostMoney =
        _budgetConfig?.enableGhostMoney == true && ghostMoneyBreakdown.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pause & reflect'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(widget.intent.merchantName,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Text(
                  formatCurrency(widget.intent.amount),
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories
                      .map(
                        (category) => ChoiceChip(
                          label: Text(category.label),
                          selected: category.id == selectedCategory.id,
                          onSelected: (_) {
                            setState(() => _selectedCategory = category);
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                if (insightLines.isNotEmpty)
                  _InsightCard(lines: insightLines)
                else
                  const _InsightCard(lines: ['Quiet moment before the tap.']),
                if (showGhostMoney) ...[
                  const SizedBox(height: 12),
                  _GhostMoneyCard(
                    amount: widget.intent.amount,
                    breakdown: ghostMoneyBreakdown,
                  ),
                ],
                const SizedBox(height: 12),
                _TimeCostLine(amount: widget.intent.amount),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Switch(
                      value: _rememberMapping,
                      onChanged: (value) {
                        setState(() => _rememberMapping = value);
                      },
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Remember this category for next time'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (showCooldown) _SoftCooldown(controller: _cooldownController),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextButton(
                        onPressed: _saving ? null : _saveForLater,
                        child: const Text('Save for later'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _continueToGateway,
                    child: const Text('Enter PIN to Pay'),
                  ),
                ),
              ],
            ),
    );
  }

  List<String> _buildInsightLines(String categoryId) {
    final lines = <String>[];
    final now = DateTime.now();
    final monthCutoff = DateTime(now.year, now.month - 1, now.day);
    final recent = _recentTransactions;
    final monthCount = recent.where((t) => t.createdAt.isAfter(monthCutoff)).length;
    if (monthCount > 1) {
      lines.add('Paid here $monthCount times this month.');
    }
    if (recent.isNotEmpty) {
      final last = recent.first;
      lines.add(
          'Last time: ${formatCurrency(last.amount)} · ${_relativeTime(last.createdAt)}.');
    }
    if (recent.length >= 3) {
      final avg = recent.fold<double>(
            0,
            (sum, item) => sum + item.amount,
          ) /
          recent.length;
      if (widget.intent.amount > avg * 1.3) {
        lines.add('Higher than your usual here (avg ${formatCurrency(avg)}).');
      }
    }
    if (!_essentialCategories.contains(categoryId)) {
      lines.add('Slow is allowed. You stay in control.');
    }
    return lines.take(2).toList();
  }

  List<_DenominationCount> _ghostMoneyBreakdown(double amount) {
    final rupees = amount.floor();
    if (rupees <= 0) return [];
    final denominations = [500, 100, 50, 20, 10, 5, 2, 1];
    var remaining = rupees;
    final breakdown = <_DenominationCount>[];
    for (final denom in denominations) {
      final count = remaining ~/ denom;
      if (count > 0) {
        breakdown.add(_DenominationCount(denom, count));
        remaining -= count * denom;
      }
      if (remaining == 0) break;
    }
    return breakdown;
  }

  String _relativeTime(DateTime value) {
    final diff = DateTime.now().difference(value);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hrs ago';
    if (diff.inDays == 1) return 'yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${(diff.inDays / 7).floor()} weeks ago';
  }

  Future<void> _saveForLater() async {
    setState(() => _saving = true);
    final bootstrap = AppScope.of(context);
    await _persistMappingIfNeeded(bootstrap);
    final transaction = _baseTransaction(
      status: TransactionStatus.saved,
      warning: 'saved',
    );
    await bootstrap.transactionsRepository.addTransaction(transaction);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved for later.')),
    );
    Navigator.pop(context);
  }

  Future<void> _continueToGateway() async {
    setState(() => _saving = true);
    final bootstrap = AppScope.of(context);
    await _persistMappingIfNeeded(bootstrap);

    final pending = _baseTransaction(status: TransactionStatus.pending);
    final id = await bootstrap.transactionsRepository.addTransaction(pending);

    if (!mounted) return;
    setState(() => _saving = false);

    final category =
        _selectedCategory ?? bootstrap.categoriesRepository.byId('other');

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PinPaymentScreen(
          intent: widget.intent,
          category: category,
          pendingTransaction: pending.copyWith(id: id),
        ),
      ),
    );
  }

  Future<void> _persistMappingIfNeeded(AppBootstrap bootstrap) async {
    if (!_rememberMapping || _selectedCategory == null) return;
    final merchantKey = normalizeMerchantKey(widget.intent.merchantName);
    final mapping = MerchantMapping(
      id: _existingMapping?.id ?? '',
      userId: bootstrap.userId,
      merchantKey: merchantKey,
      displayName: widget.intent.merchantName,
      categoryId: _selectedCategory!.id,
      updatedAt: DateTime.now(),
    );
    await bootstrap.merchantMappingRepository.upsertMapping(mapping);
  }

  SpendTransaction _baseTransaction({
    required TransactionStatus status,
    String? warning,
  }) {
    final bootstrap = AppScope.of(context);
    return SpendTransaction(
      id: '',
      userId: bootstrap.userId,
      merchantName: widget.intent.merchantName,
      merchantKey: normalizeMerchantKey(widget.intent.merchantName),
      categoryId: _selectedCategory?.id ?? 'other',
      amount: widget.intent.amount,
      currency: 'INR',
      status: status,
      createdAt: DateTime.now(),
      note: widget.intent.note,
      warning: warning,
    );
  }
}

class _DenominationCount {
  const _DenominationCount(this.denomination, this.count);

  final int denomination;
  final int count;
}

class _GhostMoneyCard extends StatelessWidget {
  const _GhostMoneyCard({required this.amount, required this.breakdown});

  final double amount;
  final List<_DenominationCount> breakdown;

  @override
  Widget build(BuildContext context) {
    final summary = breakdown
        .map((item) => '${item.count}×₹${item.denomination}')
        .join(' + ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ghost money',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Text(
              '${formatCurrency(amount)} in notes looks like:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(summary, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              'Seeing the notes can make the spend feel real.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

const _essentialCategories = {
  'essentials',
  'groceries',
  'health',
  'transport',
};

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: lines
              .map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(line),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _SoftCooldown extends StatelessWidget {
  const _SoftCooldown({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Take a breath. You are free to continue.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: controller.value,
                minHeight: 6,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TimeCostLine extends StatelessWidget {
  const _TimeCostLine({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).preferences;
    final hourlyRate = prefs.hourlyRate;
    if (hourlyRate == null || hourlyRate <= 0) {
      return TextButton(
        onPressed: () => _showHourlyRateDialog(context),
        child: const Text('Add an hourly rate to see time cost'),
      );
    }
    final hours = amount / hourlyRate;
    return Text('This payment costs ${formatHours(hours)} of your time.');
  }

  Future<void> _showHourlyRateDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set hourly value'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g. 250'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Not now'),
          ),
          ElevatedButton(
            onPressed: () async {
              final value = double.tryParse(controller.text.trim());
              if (value == null || value <= 0) {
                return;
              }
              await AppScope.of(context).preferences.setHourlyRate(value);
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
