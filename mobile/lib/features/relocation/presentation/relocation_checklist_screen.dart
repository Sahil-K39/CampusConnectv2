import 'package:flutter/material.dart';

import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../../data/campus_repository.dart';

class RelocationChecklistScreen extends StatefulWidget {
  const RelocationChecklistScreen({
    super.key,
    required this.repository,
  });

  final CampusRepository repository;

  @override
  State<RelocationChecklistScreen> createState() => _RelocationChecklistScreenState();
}

class _RelocationChecklistScreenState extends State<RelocationChecklistScreen> {
  final _cityController = TextEditingController();
  final _collegeController = TextEditingController();
  final _moveDateController = TextEditingController();

  bool _loading = false;
  String? _error;
  String? _selectedCategory;
  RelocationChecklistResult? _result;
  final Set<int> _checked = <int>{};

  @override
  void dispose() {
    _cityController.dispose();
    _collegeController.dispose();
    _moveDateController.dispose();
    super.dispose();
  }

  Future<void> _pickMoveDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    setState(() {
      _moveDateController.text = '${picked.year}-${picked.month.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _generate() async {
    if (_cityController.text.trim().isEmpty && _collegeController.text.trim().isEmpty) {
      setState(() {
        _error = 'Enter a destination city or college.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.repository.generateRelocationChecklist(
        city: _cityController.text,
        college: _collegeController.text,
        moveDate: _moveDateController.text,
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _checked.clear();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final progress = result == null || result.items.isEmpty
        ? 0.0
        : _checked.length / result.items.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relocation checklist'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plan your move with AI',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Generate a personalized checklist using the same CampusConnect AI backend available on the web app.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'Destination city',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _collegeController,
                    decoration: const InputDecoration(
                      labelText: 'College or institution',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _moveDateController,
                    readOnly: true,
                    onTap: _pickMoveDate,
                    decoration: const InputDecoration(
                      labelText: 'Move date (optional)',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_month_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Not sure yet'),
                      ),
                      ...CategoryCatalog.categories.map(
                        (category) => DropdownMenuItem<String>(
                          value: category.id,
                          child: Text(category.label),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value;
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: 'Looking for',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _loading ? null : _generate,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(_loading ? 'Generating...' : 'Generate checklist'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Moving to ${result.city}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 8),
                    Text(
                      '${_checked.length} of ${result.items.length} tasks done',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < result.items.length; i++) ...[
              _ChecklistTile(
                item: result.items[i],
                checked: _checked.contains(i),
                onTap: () {
                  setState(() {
                    if (_checked.contains(i)) {
                      _checked.remove(i);
                    } else {
                      _checked.add(i);
                    }
                  });
                },
              ),
              if (i != result.items.length - 1) const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.item,
    required this.checked,
    required this.onTap,
  });

  final ChecklistItem item;
  final bool checked;
  final VoidCallback onTap;

  Color _priorityColor(BuildContext context) {
    switch (item.priority) {
      case 'high':
        return Theme.of(context).colorScheme.error;
      case 'medium':
        return const Color(0xFFD97706);
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _priorityColor(context);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                checked ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                color: checked ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          item.task,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            decoration: checked ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        Chip(
                          backgroundColor: color.withValues(alpha: 0.1),
                          label: Text(
                            item.priority,
                            style: TextStyle(color: color, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (item.availableOnPlatform)
                          Chip(
                            label: Text(
                              'On CampusConnect',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.tip,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
