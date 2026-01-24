import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../core/nudge_service.dart';
import '../../data/models/spend_transaction.dart';
import '../../widgets/nudge_popup.dart';
import '../pay/pay_intent_screen.dart';
import '../transactions/transaction_detail_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<NudgeMessage> _activeNudges = [];
  String? _lastComputedNudgesKey;
  bool _nudgeUpdateScheduled = false;

  @override
  void initState() {
    super.initState();
    _showInitialNudges();
  }

  void _showInitialNudges() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final encouragement = NudgeService.getRandomEncouragement();
      setState(() {
        _activeNudges.add(encouragement);
      });
    });
  }

  void _clearNudge(NudgeMessage nudge) {
    setState(() {
      _activeNudges.remove(nudge);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;
    final theme = Theme.of(context);

    return NudgeOverlay(
      nudges: _activeNudges,
      onNudgeAction: (nudge) => _clearNudge(nudge),
      onNudgeDismiss: (nudge) => _clearNudge(nudge),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Spendception',
                style: GoogleFonts.spaceGrotesk(
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                ),
              ),
            ],
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                onPressed: () {},
              ),
            ),
          ],
        ),
        body: StreamBuilder<List<SpendTransaction>>(
          stream: bootstrap.transactionsRepository.watchTransactions(
            bootstrap.userId,
          ),
          builder: (context, snapshot) {
            final transactions = snapshot.data ?? [];
            final todaySpend = _sumForDay(transactions, DateTime.now());
            final recent = transactions.take(3).toList();
            final repeatLine = _repeatLine(transactions);

            final nudges = _computeSpendingNudges(transactions, todaySpend);
            _scheduleNudgesUpdate(nudges);

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _HeroCard(
                  todaySpend: todaySpend,
                  repeatLine: repeatLine,
                  onPay: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PayIntentScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                _buildQuickStats(transactions, theme),
                const SizedBox(height: 24),
                _buildSectionHeader('Recent Activity', Icons.receipt_long_rounded, theme),
                const SizedBox(height: 12),
                if (recent.isEmpty)
                  const _EmptyCard(
                    title: 'No activity yet',
                    subtitle: 'Your recent payments will appear here.',
                  )
                else
                  ...recent.map(
                    (transaction) => _buildTransactionCard(transaction, categories, theme),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<NudgeMessage> _computeSpendingNudges(
    List<SpendTransaction> transactions,
    double todaySpend,
  ) {
    if (transactions.isEmpty) return const [];

    final nudges = <NudgeMessage>[];

    // Big payment nudge
    if (todaySpend > 5000) {
      nudges.addAll(NudgeService.generateNudges(
        amount: todaySpend,
        limit: 5000,
        monthlyBudget: 20000,
      ));
    }

    // Micro-spending nudge
    final now = DateTime.now();
    final todayTransactions = transactions
        .where((t) =>
            t.createdAt.year == now.year &&
            t.createdAt.month == now.month &&
            t.createdAt.day == now.day)
        .toList();

    if (todayTransactions.length > 5) {
      nudges.addAll(NudgeService.generateNudges(
        microSpendCount: todayTransactions.length,
        microSpendRange: 'today',
      ));
    }

    // Unusual time nudge
    final hour = now.hour;
    if (hour > 22 || hour < 6) {
      nudges.addAll(NudgeService.generateNudges(
        isUnusualTime: true,
      ));
    }

    return nudges;
  }

  void _scheduleNudgesUpdate(List<NudgeMessage> computed) {
    final computedKey = computed.map((n) => n.message).join('|');
    if (_lastComputedNudgesKey == computedKey) return;
    _lastComputedNudgesKey = computedKey;

    if (_nudgeUpdateScheduled) return;
    _nudgeUpdateScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nudgeUpdateScheduled = false;
      if (!mounted) return;

      if (computed.isEmpty) return;

      final newOnes = computed
          .where((n) => !_activeNudges.any((a) => a.message == n.message))
          .toList();
      if (newOnes.isEmpty) return;

      setState(() {
        _activeNudges.addAll(newOnes);
      });
    });
  }

  Widget _buildQuickStats(List<SpendTransaction> transactions, ThemeData theme) {
    final weekSpend = _sumForWeek(transactions);
    final monthSpend = _sumForMonth(transactions);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withOpacity(0.05),
            theme.colorScheme.secondary.withOpacity(0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Stats',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'This Week',
                  formatCurrency(weekSpend),
                  Icons.trending_up_rounded,
                  theme.colorScheme.primary,
                  theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'This Month',
                  formatCurrency(monthSpend),
                  Icons.calendar_month_rounded,
                  theme.colorScheme.secondary,
                  theme,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: theme.colorScheme.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionCard(SpendTransaction transaction, categories, ThemeData theme) {
    final category = categories.byId(transaction.categoryId);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        onTap: () => showTransactionDetailSheet(
          context,
          transaction: transaction,
          category: category,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.receipt_long_rounded,
            size: 20,
            color: Colors.white,
          ),
        ),
        title: Text(
          transaction.merchantName,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              category.label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatTimestamp(transaction.createdAt),
              style: GoogleFonts.inter(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatCurrency(transaction.amount),
              style: GoogleFonts.spaceGrotesk(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(transaction.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                transaction.status.name.toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _getStatusColor(transaction.status),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.success:
        return const Color(0xFF00B894);
      case TransactionStatus.pending:
        return const Color(0xFFFDCB6E);
      case TransactionStatus.failed:
        return const Color(0xFFE17055);
      case TransactionStatus.saved:
        return const Color(0xFF6C5CE7);
    }
  }

  double _sumForDay(List<SpendTransaction> transactions, DateTime day) {
    return transactions
        .where((transaction) =>
            transaction.createdAt.year == day.year &&
            transaction.createdAt.month == day.month &&
            transaction.createdAt.day == day.day &&
            transaction.status != TransactionStatus.saved)
        .fold(0, (sum, item) => sum + item.amount);
  }

  double _sumForWeek(List<SpendTransaction> transactions) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return transactions
        .where((transaction) =>
            transaction.createdAt.isAfter(weekStart) &&
            transaction.status != TransactionStatus.saved)
        .fold(0, (sum, item) => sum + item.amount);
  }

  double _sumForMonth(List<SpendTransaction> transactions) {
    final now = DateTime.now();
    return transactions
        .where((transaction) =>
            transaction.createdAt.year == now.year &&
            transaction.createdAt.month == now.month &&
            transaction.status != TransactionStatus.saved)
        .fold(0, (sum, item) => sum + item.amount);
  }

  String? _repeatLine(List<SpendTransaction> transactions) {
    if (transactions.isEmpty) return null;
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final recent = transactions.where((t) => t.createdAt.isAfter(cutoff));
    final counts = <String, int>{};
    for (final txn in recent) {
      counts[txn.merchantName] = (counts[txn.merchantName] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    final top = counts.entries.reduce((a, b) => a.value > b.value ? a : b);
    if (top.value < 2) return null;
    return 'Most repeated: ${top.key} (${top.value}× this week)';
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.todaySpend, required this.repeatLine, required this.onPay});

  final double todaySpend;
  final String? repeatLine;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withOpacity(0.08),
            theme.colorScheme.secondary.withOpacity(0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.today_rounded,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Today so far',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              formatCurrency(todaySpend),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            if (repeatLine != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      repeatLine!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onPay,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.payments_rounded, size: 18),
                    const SizedBox(width: 8),
                    const Text('Pay with awareness'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.15),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: theme.colorScheme.tertiary,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}
