import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/vote.dart';
import '../../models/cycle.dart';
import '../../services/vote_service.dart';
import '../../services/cycle_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class VoteManagementScreen extends StatefulWidget {
  const VoteManagementScreen({super.key});

  @override
  State<VoteManagementScreen> createState() => _VoteManagementScreenState();
}

class _VoteManagementScreenState extends State<VoteManagementScreen> {
  late VoteService _voteService;
  late CycleService _cycleService;
  final _topicController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _optionsController = TextEditingController();
  String? _selectedCycleId;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _voteService = VoteService();
    _cycleService = CycleService();
  }

  @override
  void dispose() {
    _topicController.dispose();
    _descriptionController.dispose();
    _optionsController.dispose();
    super.dispose();
  }

  Future<void> _createVote() async {
    if (_topicController.text.isEmpty ||
        _optionsController.text.isEmpty ||
        _selectedCycleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Veuillez remplir tous les champs requis')),
      );
      return;
    }

    final options = _optionsController.text.split(',')
        .map((o) => o.trim())
        .where((o) => o.isNotEmpty)
        .toList();

    if (options.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Veuillez entrer au moins 2 options')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final userId = context.read<AuthService>().currentUser?.uid ?? '';
      await _voteService.createVote(
        cycleId: _selectedCycleId!,
        topic: _topicController.text,
        description: _descriptionController.text,
        options: options,
        createdBy: userId,
      );

      _topicController.clear();
      _descriptionController.clear();
      _optionsController.clear();
      _selectedCycleId = null;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vote cree avec succes')),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    } finally {
      setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthService>().currentUser?.uid ?? '';
    print('👤 Vote screen built: userId=$userId');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Systeme de Vote'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Votes Actifs'),
              Tab(text: 'Creer Vote'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Votes Actifs Tab
            if (userId.isEmpty)
              const Center(child: CircularProgressIndicator())
            else
              StreamBuilder<List<Cycle>>(
                stream: _cycleService.getCyclesByUser(userId),
                builder: (context, cycleSnapshot) {
                  print('📊 Cycle snapshot: state=${cycleSnapshot.connectionState}, data=${cycleSnapshot.data?.length}');
                  
                  if (!cycleSnapshot.hasData || cycleSnapshot.data!.isEmpty) {
                    return const Center(
                      child: Text('Aucun cycle disponible'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: cycleSnapshot.data!.length,
                    itemBuilder: (context, cycleIndex) {
                      final cycle = cycleSnapshot.data![cycleIndex];
                      print('🔄 Rendering cycle: ${cycle.id} - ${cycle.name}');
                      return StreamBuilder<List<Vote>>(
                        stream: _voteService.getvotesByCycle(cycle.id),
                        builder: (context, voteSnapshot) {
                          print('  📋 Vote snapshot for ${cycle.id}: state=${voteSnapshot.connectionState}, votes=${voteSnapshot.data?.length}');
                          
                          if (voteSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }

                          if (!voteSnapshot.hasData ||
                              voteSnapshot.data!.isEmpty) {
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  '${cycle.name}: Aucun vote',
                                  style: const TextStyle(
                                      color: AppTheme.textSecondary),
                                ),
                              ),
                            );
                          }

                          return Column(
                            children: voteSnapshot.data!.map((vote) {
                            final totalVotes = vote.votes.values
                                .fold(0, (sum, count) => sum + count);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            vote.topic,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: vote.status == 'active'
                                                ? Colors.green.withAlpha(25)
                                                : Colors.grey.withAlpha(25),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            vote.status.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: vote.status == 'active'
                                                  ? Colors.green
                                                  : Colors.grey,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      vote.description,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ...vote.options.map((option) {
                                      final count = vote.votes[option] ?? 0;
                                      final percentage = totalVotes > 0
                                          ? (count / totalVotes * 100)
                                          : 0.0;
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 8),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(option),
                                                Text(
                                                  '$count (${percentage.toStringAsFixed(1)}%)',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme
                                                        .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: percentage / 100,
                                                minHeight: 8,
                                                backgroundColor: Colors.grey
                                                    .withAlpha(25),
                                                valueColor:
                                                    const AlwaysStoppedAnimation<
                                                        Color>(AppTheme
                                                        .primaryColor),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    if (vote.status == 'active' &&
                                        !vote.voters.contains(userId))
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(top: 16),
                                        child: Row(
                                          children: vote.options.map((option) {
                                            return Expanded(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 4),
                                                child: ElevatedButton(
                                                  onPressed: () async {
                                                    try {
                                                      await _voteService
                                                          .castVote(
                                                        vote.id,
                                                        option,
                                                        userId,
                                                      );
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          const SnackBar(
                                                            content: Text(
                                                                'Vote enregistre'),
                                                          ),
                                                        );
                                                      }
                                                    } catch (e) {
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                                'Erreur: $e'),
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  },
                                                  child: Text(
                                                    option.length > 10
                                                        ? '${option.substring(0, 10)}...'
                                                        : option,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    );
                  },
                );
              },
            ),

            // Creer Vote Tab
            StreamBuilder<List<Cycle>>(
              stream: _cycleService.getCyclesByUser(userId),
              builder: (context, cycleSnapshot) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (cycleSnapshot.hasData && cycleSnapshot.data!.isNotEmpty)
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCycleId,
                          hint: const Text('Selectionnez un cycle'),
                          items: cycleSnapshot.data!
                              .map((cycle) => DropdownMenuItem(
                                    value: cycle.id,
                                    child: Text(cycle.name),
                                  ))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedCycleId = value),
                          decoration: const InputDecoration(
                            labelText: 'Cycle',
                          ),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Aucun cycle disponible',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        labelText: 'Sujet du vote',
                        hintText: 'Ex: Qui devrait obtenir la subvention?',
                        controller: _topicController,
                        prefixIcon: Icons.how_to_vote,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        labelText: 'Description',
                        hintText: 'Details du vote',
                        controller: _descriptionController,
                        prefixIcon: Icons.description,
                        maxLines: 3,
                        minLines: 3,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        labelText: 'Options (separees par des virgules)',
                        hintText: 'Option 1, Option 2, Option 3',
                        controller: _optionsController,
                        prefixIcon: Icons.list,
                        helperText:
                            'Entrez chaque option separee par une virgule',
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _isCreating ? null : _createVote,
                        child: _isCreating
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text('Creer le vote'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
