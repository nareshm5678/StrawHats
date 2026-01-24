import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../core/payment_gateway.dart';
import '../../core/nudge_service.dart';
import '../../data/models/manual_expense.dart';
import '../../data/models/spend_category.dart';
import '../../widgets/payment_sheet.dart';
import '../../widgets/nudge_popup.dart';

class ManualExpensesScreen extends StatefulWidget {
  const ManualExpensesScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<ManualExpensesScreen> createState() => _ManualExpensesScreenState();
}

class _ManualExpensesScreenState extends State<ManualExpensesScreen> {
  final List<NudgeMessage> _activeNudges = [];

  Future<void> _openAddSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ManualExpenseSheet(),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Manual spend added successfully!'),
            ],
          ),
          backgroundColor: const Color(0xFF0F3D3E),
        ),
      );
    }
  }

  void _showNudges(List<NudgeMessage> nudges) {
    if (nudges.isEmpty) return;
    
    setState(() {
      _activeNudges.addAll(nudges);
    });
  }

  void _clearNudge(NudgeMessage nudge) {
    setState(() {
      _activeNudges.remove(nudge);
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = NudgeOverlay(
      nudges: _activeNudges,
      onNudgeAction: (nudge) {
        // Handle nudge action
        _clearNudge(nudge);
      },
      onNudgeDismiss: (nudge) => _clearNudge(nudge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color(0xFF0F3D3E), const Color(0xFF1B5E5F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F3D3E).withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _openAddSheet,
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text('Add Manual Spend'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ),
          const Expanded(
            child: ManualExpensesList(),
          ),
        ],
      ),
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Manual spend')),
      body: content,
    );
  }
}

class ManualExpensesList extends StatelessWidget {
  const ManualExpensesList({super.key, this.padding = const EdgeInsets.all(16)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return StreamBuilder<List<ManualExpense>>(
      stream: bootstrap.manualExpensesRepository.watchExpenses(bootstrap.userId),
      builder: (context, snapshot) {
        final expenses = snapshot.data ?? [];
        if (expenses.isEmpty) {
          return const Center(child: Text('No manual spends yet.'));
        }
        return ListView.separated(
          padding: padding,
          itemBuilder: (context, index) {
            final expense = expenses[index];
            final category = categories.byId(expense.categoryId);
            return Card(
              child: ListTile(
                title: Text(expense.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${category.label} · ${formatTimestamp(expense.createdAt)}'),
                    if (expense.note != null && expense.note!.trim().isNotEmpty)
                      Text(
                        expense.note!.trim(),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                trailing: _DeleteAmountColumn(expense: expense),
              ),
            );
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemCount: expenses.length,
        );
      },
    );
  }
}

class _DeleteAmountColumn extends StatelessWidget {
  const _DeleteAmountColumn({required this.expense});

  final ManualExpense expense;

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(formatCurrency(expense.amount)),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 18),
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          tooltip: 'Delete',
          onPressed: () async {
            final confirmed = await _confirmDelete(context, expense.title);
            if (confirmed && context.mounted) {
              await bootstrap.manualExpensesRepository.deleteExpense(expense.id);
            }
          },
        ),
      ],
    );
  }

  Future<bool> _confirmDelete(BuildContext context, String title) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove manual spend?'),
        content: Text('Delete "$title" from your log?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

class _ManualExpenseSheet extends StatefulWidget {
  const _ManualExpenseSheet();

  @override
  State<_ManualExpenseSheet> createState() => _ManualExpenseSheetState();
}

class _ManualExpenseSheetState extends State<_ManualExpenseSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  SpendCategory? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = AppScope.of(context).categoriesRepository.categories;
    final selectedCategory = _selectedCategory ?? categories.last;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Log a manual spend',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          Text('Category', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Date', style: Theme.of(context).textTheme.labelLarge),
              const Spacer(),
              TextButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(formatTimestamp(_selectedDate)),
              ),
            ],
          ),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : () => _saveExpense(selectedCategory),
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save spend'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveExpense(SpendCategory selectedCategory) async {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Enter a title and valid amount.'),
            ],
          ),
          backgroundColor: const Color(0xFFE5484D),
        ),
      );
      return;
    }

    // Generate nudges based on the expense
    final nudges = NudgeService.generateNudges(
      amount: amount,
      limit: 5000, // Example limit
      monthlyBudget: 20000, // Example budget
      isDuplicate: false,
      microSpendCount: 3,
      isUnusualTime: DateTime.now().hour > 22 || DateTime.now().hour < 6,
    );

    // Show payment confirmation sheet
    final paymentResult = await showModalBottomSheet<PaymentResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentSheet(
        amount: amount,
        merchantName: title,
        userVpa: 'user@spendception', // Example VPA
        note: _noteController.text.trim().isEmpty 
            ? null 
            : _noteController.text.trim(),
        onComplete: (result) => result,
      ),
    );

    if (paymentResult == null || paymentResult.status != PaymentStatus.success) {
      return;
    }

    setState(() => _saving = true);
    final bootstrap = AppScope.of(context);
    final expense = ManualExpense(
      id: '',
      userId: bootstrap.userId,
      title: title,
      categoryId: selectedCategory.id,
      amount: amount,
      currency: 'INR',
      createdAt: _selectedDate,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );
    await bootstrap.manualExpensesRepository.addExpense(expense);
    if (!mounted) return;
    setState(() => _saving = false);
    
    // Show nudges after successful save
    if (nudges.isNotEmpty) {
      // Find parent widget and show nudges
      final parentState = context.findAncestorStateOfType<_ManualExpensesScreenState>();
      parentState?._showNudges(nudges);
    }
    
    Navigator.of(context).pop(true);
  }
}
