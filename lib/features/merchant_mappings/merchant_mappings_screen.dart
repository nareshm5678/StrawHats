import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../data/models/merchant_mapping.dart';
import '../../data/models/spend_category.dart';

class MerchantMappingsScreen extends StatefulWidget {
  const MerchantMappingsScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<MerchantMappingsScreen> createState() => _MerchantMappingsScreenState();
}

class _MerchantMappingsScreenState extends State<MerchantMappingsScreen> {
  String _query = '';
  String _categoryFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository.categories;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            'Adjust how merchants are categorized for future payments.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search merchants',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value.trim()),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _categoryFilter == 'all',
                onSelected: (_) => setState(() => _categoryFilter = 'all'),
              ),
              const SizedBox(width: 8),
              ...categories.map(
                (category) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category.label),
                    selected: _categoryFilter == category.id,
                    onSelected: (_) =>
                        setState(() => _categoryFilter = category.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _MappingsList(
            query: _query,
            categoryFilter: _categoryFilter,
          ),
        ),
      ],
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Merchant mappings')),
      body: body,
    );
  }
}

class _MappingsList extends StatelessWidget {
  const _MappingsList({required this.query, required this.categoryFilter});

  final String query;
  final String categoryFilter;

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return StreamBuilder<List<MerchantMapping>>(
      stream: bootstrap.merchantMappingRepository.watchMappings(bootstrap.userId),
      builder: (context, snapshot) {
        final mappings = _filterMappings(
          snapshot.data ?? [],
        );
        if (mappings.isEmpty) {
          return const Center(child: Text('No merchants match the filter.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemBuilder: (context, index) {
            final mapping = mappings[index];
            final category = categories.byId(mapping.categoryId);
            return Card(
              child: ListTile(
                onTap: () => _openEditor(context, mapping),
                title: Text(mapping.displayName),
                subtitle: Text(category.label),
                trailing: const Icon(Icons.edit_outlined),
              ),
            );
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemCount: mappings.length,
        );
      },
    );
  }

  Future<void> _openEditor(BuildContext context, MerchantMapping mapping) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MappingEditorSheet(mapping: mapping),
    );
  }

  List<MerchantMapping> _filterMappings(
    List<MerchantMapping> source,
  ) {
    final normalizedQuery = query.toLowerCase();
    final filtered = source.where((mapping) {
      final matchesQuery = normalizedQuery.isEmpty ||
          mapping.displayName.toLowerCase().contains(normalizedQuery);
      final matchesCategory = categoryFilter == 'all' ||
          mapping.categoryId == categoryFilter;
      return matchesQuery && matchesCategory;
    }).toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    return filtered;
  }
}

class _MappingEditorSheet extends StatefulWidget {
  const _MappingEditorSheet({required this.mapping});

  final MerchantMapping mapping;

  @override
  State<_MappingEditorSheet> createState() => _MappingEditorSheetState();
}

class _MappingEditorSheetState extends State<_MappingEditorSheet> {
  late final TextEditingController _nameController;
  SpendCategory? _selectedCategory;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.mapping.displayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = AppScope.of(context).categoriesRepository.categories;
    final selectedCategory = _selectedCategory ??
        categories.firstWhere(
          (category) => category.id == widget.mapping.categoryId,
          orElse: () => categories.last,
        );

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
          Text('Update merchant',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Display name'),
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
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : () => _save(selectedCategory),
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save mapping'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(SpendCategory selectedCategory) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a merchant name.')),
      );
      return;
    }

    setState(() => _saving = true);
    final bootstrap = AppScope.of(context);
    final updated = widget.mapping.copyWith(
      displayName: name,
      categoryId: selectedCategory.id,
      updatedAt: DateTime.now(),
    );
    await bootstrap.merchantMappingRepository.upsertMapping(updated);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
  }
}
