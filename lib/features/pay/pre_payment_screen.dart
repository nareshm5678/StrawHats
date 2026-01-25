import 'dart:async';

import 'package:flutter/material.dart';
import 'package:spendception/app/bootstrap.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../core/merchant_key.dart';
import '../../core/rich_nudge_service.dart';
import '../../data/models/budget_config.dart';
import '../../data/models/merchant_mapping.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spend_transaction.dart';
import '../../widgets/indian_cash_flyout.dart';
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
  bool _showCashFlyout = false;
  Timer? _cashFlyoutTimer;

  @override
  void initState() {
    super.initState();
    _cooldownController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward();
    _showCashFlyout = widget.intent.amount >= 500;
    if (_showCashFlyout) {
      _cashFlyoutTimer = Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) {
      _loadContext();
    }
  }

  @override
  void dispose() {
    _cashFlyoutTimer?.cancel();
    _cooldownController.dispose();
    super.dispose();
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
      body: Stack(
        children: [
          _loading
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
                        onPressed: _saving ? null : _proceed,
                        child: const Text('Enter PIN to Pay'),
                      ),
                    ),
                  ],
                ),
          if (_showCashFlyout)
            IndianCashFlyout(
              amount: widget.intent.amount,
              onTap: () {
                setState(() {
                  _showCashFlyout = false;
                });
              },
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

  Future<void> _proceed() async {
    if (_saving) return;
    setState(() => _saving = true);

    final bootstrap = AppScope.of(context);
    final merchantKey = normalizeMerchantKey(widget.intent.merchantName);

    final result = await RichNudgeService.checkAndShowNudges(
      context: context,
      amount: widget.intent.amount,
      receiver: widget.intent.merchantName,
      userId: bootstrap.userId,
      budgetConfig: _budgetConfig,
      recentTransactions: _recentTransactions,
      merchantKey: merchantKey,
      forceBigPayment: true,
      forceMonthlyBudget: true,
      forceDuplicate: true,
      forceMicroSpend: true,
    );

    if (!mounted) return;

    if (!result.proceed) {
      setState(() => _saving = false);
      return;
    }

    await _continueToGateway();
  }

  Future<void> _continueToGateway() async {
    if (!_saving) {
      setState(() => _saving = true);
    }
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

class _GhostMoneyCard extends StatefulWidget {
  const _GhostMoneyCard({required this.amount, required this.breakdown});

  final double amount;
  final List<_DenominationCount> breakdown;

  @override
  State<_GhostMoneyCard> createState() => _GhostMoneyCardState();
}

class _GhostMoneyCardState extends State<_GhostMoneyCard>
    with TickerProviderStateMixin {
  final List<_FlyingNote> _flyingNotes = [];
  bool _isDispensing = false;
  Timer? _timer;
  double _noteStageWidth = 300;
  double _noteStageHeight = 160;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 350), _dispense);
  }

  @override
  void didUpdateWidget(covariant _GhostMoneyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amount != widget.amount ||
        oldWidget.breakdown.length != widget.breakdown.length) {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 250), _dispense);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dispense() {
    if (!mounted) return;
    if (_isDispensing) return;

    final values = <int>[];
    for (final item in widget.breakdown) {
      for (var i = 0; i < item.count; i++) {
        values.add(item.denomination);
      }
    }

    values.sort((a, b) => b.compareTo(a));
    final capped = values.take(14).toList(growable: false);
    if (capped.isEmpty) return;

    setState(() {
      _isDispensing = true;
      _flyingNotes.clear();
    });

    var idx = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 170), (_) {
      if (!mounted) return;
      if (idx >= capped.length) {
        _timer?.cancel();
        setState(() => _isDispensing = false);
        return;
      }

      final offset = ((idx % 3) - 1) * 18.0;
      setState(() {
        _flyingNotes.add(
          _FlyingNote(
            value: capped[idx],
            key: UniqueKey(),
            offset: offset,
          ),
        );
      });

      idx++;
    });
  }

  Color _noteColor(int value) {
    switch (value) {
      case 2000:
        return const Color(0xFFD32F2F);
      case 500:
        return const Color(0xFF5D4037);
      case 200:
        return const Color(0xFF1976D2);
      case 100:
        return const Color(0xFF388E3C);
      case 50:
        return const Color(0xFF7B1FA2);
      case 20:
        return const Color(0xFFF57C00);
      case 10:
        return const Color(0xFF455A64);
      case 5:
        return const Color(0xFF00695C);
      case 2:
        return const Color(0xFF616161);
      default:
        return const Color(0xFF37474F);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = widget.breakdown
        .map((item) => '${item.count}×₹${item.denomination}')
        .join(' + ');
    final totalNotes = widget.breakdown.fold<int>(
      0,
      (sum, item) => sum + item.count,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Ghost money', style: theme.textTheme.labelLarge),
                const Spacer(),
                IconButton(
                  onPressed: _isDispensing ? null : _dispense,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatCurrency(widget.amount)} in notes looks like:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    summary,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$totalNotes notes',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: widget.breakdown
                  .map(
                    (item) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _noteColor(item.denomination).withOpacity(0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _noteColor(item.denomination).withOpacity(0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _noteColor(item.denomination),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '₹${item.denomination} × ${item.count}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final h = (c.maxWidth * 0.55).clamp(140.0, 200.0);
                _noteStageWidth = c.maxWidth;
                _noteStageHeight = h;
                return SizedBox(
                  height: h,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withOpacity(0.55),
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 12,
                            child: Center(
                              child: Container(
                                width: c.maxWidth.clamp(220.0, 320.0) * 0.6,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF263238),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _isDispensing
                                        ? const Color(0xFF1B5E20)
                                        : const Color(0xFF455A64),
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _isDispensing ? 'DISPENSING' : 'CASH SLOT',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ..._flyingNotes.map(
                            (note) => _FlyingNoteWidget(
                              note: note,
                              color: _noteColor(note.value),
                              stageWidth: _noteStageWidth,
                              stageHeight: _noteStageHeight,
                              onComplete: () {
                                if (!mounted) return;
                                setState(() => _flyingNotes.remove(note));
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              _isDispensing
                  ? 'Dispensing notes...'
                  : 'Seeing the notes can make the spend feel real. Tap refresh to replay.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _FlyingNote {
  final int value;
  final Key key;
  final double offset;

  _FlyingNote({
    required this.value,
    required this.key,
    this.offset = 0.0,
  });
}

class _FlyingNoteWidget extends StatefulWidget {
  final _FlyingNote note;
  final Color color;
  final double stageWidth;
  final double stageHeight;
  final VoidCallback onComplete;

  const _FlyingNoteWidget({
    required this.note,
    required this.color,
    required this.stageWidth,
    required this.stageHeight,
    required this.onComplete,
  });

  @override
  State<_FlyingNoteWidget> createState() => _FlyingNoteWidgetState();
}

class _FlyingNoteWidgetState extends State<_FlyingNoteWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _slide;
  late final Animation<double> _fade;
  late final Animation<double> _rotation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _slide = Tween<double>(begin: 0, end: -140).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _fade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.65, 1),
      ),
    );

    _rotation = Tween<double>(begin: 0, end: 0.10).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.forward().then((_) => widget.onComplete());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final left = (widget.stageWidth / 2) - 60 + widget.note.offset;
        final bottom = 18 + _slide.value;
        return Positioned(
          left: left.isFinite ? left : 0,
          bottom: bottom,
          child: Opacity(
            opacity: _fade.value,
            child: Transform.rotate(
              angle: _rotation.value,
              child: Container(
                width: 120,
                height: 58,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.55),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '₹${widget.note.value}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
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
