import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spending_challenge.dart';

final _challengeDateFormatter = DateFormat('MMM d');

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

Future<bool> _confirmDelete(BuildContext context, String title) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete challenge?'),
      content: Text('Remove "$title" from your list?'),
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

class _ChallengesScreenState extends State<ChallengesScreen> {
  Future<void> _openAddSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ChallengeSheet(),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Challenge added.')),
      );
    }
  }

  Future<void> _markComplete(SpendingChallenge challenge) async {
    final bootstrap = AppScope.of(context);
    final updated = challenge.copyWith(
      status: ChallengeStatus.completed,
      progressValue: challenge.targetValue,
    );
    await bootstrap.spendingChallengesRepository.updateChallenge(updated);
  }

  Future<void> _openEditSheet(SpendingChallenge challenge) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ChallengeSheet(challenge: challenge),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Challenge updated.')),
      );
    }
  }

  Future<void> _deleteChallenge(SpendingChallenge challenge) async {
    final confirmed = await _confirmDelete(context, challenge.title);
    if (!confirmed) return;
    final bootstrap = AppScope.of(context);
    await bootstrap.spendingChallengesRepository.deleteChallenge(challenge.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Challenges'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  size: 16,
                  color: theme.colorScheme.onTertiaryContainer,
                ),
                const SizedBox(width: 4),
                Text(
                  'Goals',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.tertiary.withOpacity(0.08),
                  theme.colorScheme.secondary.withOpacity(0.04),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.outline.withOpacity(0.15),
                width: 0.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: OutlinedButton.icon(
              onPressed: _openAddSheet,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create challenge'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(
                  color: theme.colorScheme.tertiary,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<SpendingChallenge>>(
              stream: bootstrap.spendingChallengesRepository
                  .watchChallenges(bootstrap.userId),
              builder: (context, snapshot) {
                final challenges = snapshot.data ?? [];
                if (challenges.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.emoji_events_outlined,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No challenges yet.',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Create your first goal to get started!',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemBuilder: (context, index) {
                    final challenge = challenges[index];
                    final category = challenge.categoryId == null
                        ? null
                        : categories.byId(challenge.categoryId!);
                    final progress = challenge.targetValue <= 0
                        ? 0.0
                        : (challenge.progressValue / challenge.targetValue)
                            .clamp(0, 1)
                            .toDouble();
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.outline.withOpacity(0.15),
                          width: 0.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.shadow.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    challenge.title,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _StatusChip(status: challenge.status),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              challenge.description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.8),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.flag_rounded,
                                    size: 16,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _challengeTargetLabel(challenge, category),
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              height: 10,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 10,
                                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    challenge.status == ChallengeStatus.completed
                                        ? theme.colorScheme.secondary
                                        : theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_challengeDateFormatter.format(challenge.startDate)} – ${_challengeDateFormatter.format(challenge.endDate)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              ],
                            ),
                            if (challenge.status == ChallengeStatus.active) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _openEditSheet(challenge),
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      label: const Text('Edit'),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        side: BorderSide(
                                          color: theme.colorScheme.outline,
                                          width: 1,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _markComplete(challenge),
                                      icon: const Icon(Icons.check_rounded, size: 18),
                                      label: const Text('Complete'),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        backgroundColor: theme.colorScheme.secondary,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    tooltip: 'Delete',
                                    onPressed: () => _deleteChallenge(challenge),
                                    style: IconButton.styleFrom(
                                      backgroundColor: theme.colorScheme.errorContainer,
                                      foregroundColor: theme.colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemCount: challenges.length,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _challengeTargetLabel(
    SpendingChallenge challenge,
    SpendCategory? category,
  ) {
    switch (challenge.type) {
      case ChallengeType.noSpendDays:
        return 'Target: ${challenge.targetValue.toInt()} no-spend days';
      case ChallengeType.categoryCap:
        return 'Cap ${category?.label ?? 'category'} at ${formatCurrency(challenge.targetValue)}';
      case ChallengeType.weeklyLimit:
        return 'Weekly limit ${formatCurrency(challenge.targetValue)}';
      case ChallengeType.mindfulPause:
        return 'Pause before ${challenge.targetValue.toInt()} payments';
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ChallengeStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = status == ChallengeStatus.completed ? 'Completed' : 'Active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status == ChallengeStatus.completed
            ? theme.colorScheme.secondaryContainer
            : theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: status == ChallengeStatus.completed
              ? theme.colorScheme.secondary.withOpacity(0.3)
              : theme.colorScheme.primary.withOpacity(0.3),
          width: 0.5,
        ),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: status == ChallengeStatus.completed
              ? theme.colorScheme.onSecondaryContainer
              : theme.colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _ChallengeSheet extends StatefulWidget {
  const _ChallengeSheet({this.challenge});

  final SpendingChallenge? challenge;

  @override
  State<_ChallengeSheet> createState() => _ChallengeSheetState();
}

class _ChallengeSheetState extends State<_ChallengeSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _targetController;
  late final TextEditingController _durationController;
  late ChallengeType _type;
  SpendCategory? _category;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final challenge = widget.challenge;
    _titleController = TextEditingController(text: challenge?.title ?? '');
    _descriptionController =
        TextEditingController(text: challenge?.description ?? '');
    _targetController =
        TextEditingController(text: challenge?.targetValue.toString() ?? '');
    final duration = challenge == null
        ? 7
        : challenge.endDate.difference(challenge.startDate).inDays;
    _durationController = TextEditingController(text: duration.toString());
    _type = challenge?.type ?? ChallengeType.noSpendDays;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = AppScope.of(context).categoriesRepository.categories;
    final showCategory = _type == ChallengeType.categoryCap;
    if (widget.challenge != null && _category == null) {
      final existing = widget.challenge!.categoryId;
      if (existing != null) {
        _category = categories.firstWhere(
          (category) => category.id == existing,
          orElse: () => categories.last,
        );
      }
    }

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
          Text(widget.challenge == null ? 'Create a challenge' : 'Edit challenge',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ChallengeType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Challenge type'),
            items: ChallengeType.values
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: Text(_typeLabel(type)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _type = value);
            },
          ),
          const SizedBox(height: 12),
          if (showCategory)
            DropdownButtonFormField<SpendCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _category = value),
            ),
          if (showCategory) const SizedBox(height: 12),
          TextField(
            controller: _targetController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Target value'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _durationController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Duration (days)'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _saveChallenge,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.challenge == null
                      ? 'Save challenge'
                      : 'Update challenge'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveChallenge() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final target = double.tryParse(_targetController.text.trim());
    final duration = int.tryParse(_durationController.text.trim()) ?? 7;

    if (title.isEmpty || description.isEmpty || target == null || target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill in title, description, target.')),
      );
      return;
    }

    if (_type == ChallengeType.categoryCap && _category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a category for this challenge.')),
      );
      return;
    }

    setState(() => _saving = true);
    final bootstrap = AppScope.of(context);
    final now = DateTime.now();
    final base = widget.challenge;
    final challenge = SpendingChallenge(
      id: base?.id ?? '',
      userId: bootstrap.userId,
      title: title,
      description: description,
      type: _type,
      status: base?.status ?? ChallengeStatus.active,
      targetValue: target,
      progressValue: base?.progressValue ?? 0,
      startDate: base?.startDate ?? now,
      endDate: (base?.startDate ?? now).add(Duration(days: duration)),
      createdAt: base?.createdAt ?? now,
      categoryId: _category?.id,
    );
    if (base == null) {
      await bootstrap.spendingChallengesRepository.addChallenge(challenge);
    } else {
      await bootstrap.spendingChallengesRepository.updateChallenge(challenge);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop(true);
  }

  String _typeLabel(ChallengeType type) {
    switch (type) {
      case ChallengeType.noSpendDays:
        return 'No-spend days';
      case ChallengeType.categoryCap:
        return 'Category cap';
      case ChallengeType.weeklyLimit:
        return 'Weekly limit';
      case ChallengeType.mindfulPause:
        return 'Mindful pause';
    }
  }
}
