import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../shared/widgets/auth_required_card.dart';

class RoommateFinderScreen extends StatefulWidget {
  const RoommateFinderScreen({super.key});

  @override
  State<RoommateFinderScreen> createState() => _RoommateFinderScreenState();
}

class _RoommateFinderScreenState extends State<RoommateFinderScreen> {
  final _budgetController = TextEditingController();
  JsonMap _prefs = <String, dynamic>{};
  List<RoommateMatch> _matches = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  final Map<String, String> _insights = <String, String>{};

  static const _questions = <_PreferenceQuestion>[
    _PreferenceQuestion(
      key: 'smoking',
      label: 'Smoking',
      options: ['no', 'occasionally', 'yes', 'no_preference'],
    ),
    _PreferenceQuestion(
      key: 'drinking',
      label: 'Alcohol',
      options: ['no', 'occasionally', 'yes', 'no_preference'],
    ),
    _PreferenceQuestion(
      key: 'sleepSchedule',
      label: 'Sleep schedule',
      options: ['early_bird', 'flexible', 'night_owl'],
    ),
    _PreferenceQuestion(
      key: 'cleaniness',
      label: 'Cleanliness',
      options: ['very_clean', 'moderate', 'relaxed'],
    ),
    _PreferenceQuestion(
      key: 'noise',
      label: 'Noise',
      options: ['quiet', 'moderate', 'lively'],
    ),
    _PreferenceQuestion(
      key: 'guests',
      label: 'Guests',
      options: ['never', 'rarely', 'sometimes', 'often'],
    ),
    _PreferenceQuestion(
      key: 'studying',
      label: 'Study style',
      options: ['at_home', 'library', 'both'],
    ),
    _PreferenceQuestion(
      key: 'diet',
      label: 'Diet',
      options: ['veg', 'non_veg', 'vegan', 'no_preference'],
    ),
    _PreferenceQuestion(
      key: 'pets',
      label: 'Pets',
      options: ['love', 'okay', 'allergic', 'no_preference'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repository = context.read<AppController>().repository;
      final (matches, prefs) = await repository.fetchRoommateMatches();
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _prefs = prefs;
        _budgetController.text = prefs['budget']?.toString() ?? '';
      });
    } catch (_) {
      try {
        final prefs = await context.read<AppController>().repository.fetchRoommatePrefs();
        if (!mounted) return;
        setState(() {
          _prefs = prefs;
          _budgetController.text = prefs['budget']?.toString() ?? '';
        });
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _error = error.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _savePrefsAndRefresh() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final repository = context.read<AppController>().repository;
      await repository.updateRoommatePrefs(_prefs);
      final (matches, prefs) = await repository.fetchRoommateMatches();
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _prefs = prefs;
        _budgetController.text = prefs['budget']?.toString() ?? '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _loadInsight(RoommateMatch match) async {
    if (_insights.containsKey(match.id)) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final insight = await context.read<AppController>().repository.fetchRoommateCompatibility(
            myPrefs: _prefs,
            candidatePrefs: match.prefs,
            candidateName: match.name,
            score: match.score,
          );
      if (!mounted) return;
      setState(() {
        _insights[match.id] = insight;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final theme = Theme.of(context);

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Roommate finder')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to find compatible roommates',
              body: 'Roommate matching is based on your saved lifestyle preferences and your CampusConnect account.',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AuthScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roommate finder'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your lifestyle profile',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Update a few preferences and CampusConnect will fetch compatibility-based roommate matches from the shared backend.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final question in _questions) ...[
                            DropdownButtonFormField<String>(
                              value: _prefs[question.key]?.toString(),
                              items: question.options
                                  .map(
                                    (option) => DropdownMenuItem<String>(
                                      value: option,
                                      child: Text(_labelize(option)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  if (value == null || value.isEmpty) {
                                    _prefs.remove(question.key);
                                  } else {
                                    _prefs[question.key] = value;
                                  }
                                });
                              },
                              decoration: InputDecoration(
                                labelText: question.label,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            keyboardType: TextInputType.number,
                            controller: _budgetController,
                            onChanged: (value) {
                              if (value.trim().isEmpty) {
                                _prefs.remove('budget');
                              } else {
                                _prefs['budget'] = int.tryParse(value);
                              }
                            },
                            decoration: const InputDecoration(
                              labelText: 'Budget (Rs)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _busy ? null : _savePrefsAndRefresh,
                            icon: const Icon(Icons.people_alt_rounded),
                            label: Text(_busy ? 'Refreshing...' : 'Find matches'),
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
                  const SizedBox(height: 18),
                  Text(
                    'Matches',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_matches.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No matches yet. Save your preferences and try again.'),
                      ),
                    )
                  else
                    for (final match in _matches) ...[
                      _MatchCard(
                        match: match,
                        insight: _insights[match.id],
                        busy: _busy,
                        onInsight: () => _loadInsight(match),
                      ),
                      if (match != _matches.last) const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.insight,
    required this.busy,
    required this.onInsight,
  });

  final RoommateMatch match;
  final String? insight;
  final bool busy;
  final VoidCallback onInsight;

  Color _scoreColor() {
    if (match.score >= 85) return const Color(0xFF15803D);
    if (match.score >= 70) return const Color(0xFF16A34A);
    if (match.score >= 55) return const Color(0xFF2563EB);
    if (match.score >= 40) return const Color(0xFFD97706);
    return const Color(0xFFDC2626);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _scoreColor();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  child: Text(match.name.isEmpty ? '?' : match.name.substring(0, 1)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        match.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if ((match.collegeName ?? '').isNotEmpty)
                        Text(
                          match.collegeName!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      '${match.score}%',
                      style: TextStyle(color: color, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(match.label)),
                if ((match.prefs['sleepSchedule'] ?? '').toString().isNotEmpty)
                  Chip(label: Text('Sleep: ${_labelize(match.prefs['sleepSchedule'].toString())}')),
                if ((match.prefs['diet'] ?? '').toString().isNotEmpty)
                  Chip(label: Text('Diet: ${_labelize(match.prefs['diet'].toString())}')),
                if ((match.prefs['noise'] ?? '').toString().isNotEmpty)
                  Chip(label: Text('Noise: ${_labelize(match.prefs['noise'].toString())}')),
              ],
            ),
            if ((match.prefs['bio'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                match.prefs['bio'].toString(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 14),
            if ((insight ?? '').isEmpty)
              OutlinedButton.icon(
                onPressed: busy ? null : onInsight,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('Get AI compatibility insight'),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  insight!,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceQuestion {
  const _PreferenceQuestion({
    required this.key,
    required this.label,
    required this.options,
  });

  final String key;
  final String label;
  final List<String> options;
}

String _labelize(String raw) {
  return raw
      .replaceAll('_', ' ')
      .split(' ')
      .map((part) => part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
