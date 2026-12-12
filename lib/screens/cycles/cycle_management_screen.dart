import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/cycle.dart';
import '../../services/cycle_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class CycleManagementScreen extends StatefulWidget {
  const CycleManagementScreen({super.key});

  @override
  State<CycleManagementScreen> createState() => _CycleManagementScreenState();
}

class _CycleManagementScreenState extends State<CycleManagementScreen>
    with SingleTickerProviderStateMixin {
  late CycleService _cycleService;
  late TabController _tabController;
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _contributionAmountController = TextEditingController();
  final _membersController = TextEditingController();
  bool _isCreating = false;
  bool _isPublic = true; // هل الدورة مرئية للآخرين (Disponibles)

  @override
  void initState() {
    super.initState();
    _cycleService = CycleService();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _targetAmountController.dispose();
    _contributionAmountController.dispose();
    _membersController.dispose();
    super.dispose();
  }

  Future<void> _createCycle() async {
    if (_nameController.text.isEmpty || _targetAmountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final userId = context.read<AuthService>().currentUser?.uid ?? '';
      print('👤 Creating cycle - userId: $userId');
      await _cycleService.createCycle(
        name: _nameController.text,
        description: _descriptionController.text,
        targetAmount: int.parse(_targetAmountController.text),
        contributionAmount: int.parse(_contributionAmountController.text),
        numberOfMembers: int.parse(_membersController.text),
        createdBy: userId,
        isPublic: _isPublic,
      );

      _nameController.clear();
      _descriptionController.clear();
      _targetAmountController.clear();
      _contributionAmountController.clear();
      _membersController.clear();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cycle cree avec succes')),
      );

      _tabController.animateTo(0);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  Future<void> _joinCycle(String cycleId) async {
    try {
      final userId = context.read<AuthService>().currentUser?.uid ?? '';
      print('👥 User $userId trying to join cycle $cycleId');
      
      await _cycleService.joinCycle(cycleId, userId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vous avez rejoint le cycle avec succes')),
      );

      // Switch to "Mes Cycles" tab to show the newly joined cycle
      _tabController.animateTo(0);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthService>().currentUser?.uid ?? '';
    print('🔐 CycleManagementScreen - userId: $userId, isEmpty: ${userId.isEmpty}');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Cycles'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Mes Cycles'),
            Tab(text: 'Nouveaux'),
            Tab(text: 'Disponibles'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Mes Cycles Tab
          StreamBuilder<List<Cycle>>(
            stream: _cycleService.getCyclesByUser(userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.group_outlined,
                          size: 64, color: AppTheme.textSecondary),
                      const SizedBox(height: 16),
                      const Text(
                        'Aucun cycle disponible',
                        style: TextStyle(
                          fontSize: 18,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final cycle = snapshot.data![index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () {
                        // Navigate to cycle details
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withAlpha(25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.repeat,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(cycle.name),
                                  const SizedBox(height: 6),
                                  Text(
                                    cycle.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: cycle.status == 'active'
                                    ? Colors.green.withAlpha(25)
                                    : Colors.grey.withAlpha(25),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${cycle.memberIds.length}/${cycle.numberOfMembers}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cycle.status == 'active' ? Colors.green : Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),

          // Nouveaux Cycles Tab (formulaire de création)
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CustomTextField(
                  labelText: 'Nom du cycle',
                  hintText: 'Ex: Cycle 2026',
                  controller: _nameController,
                  prefixIcon: Icons.title,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  labelText: 'Description',
                  hintText: 'Description du cycle',
                  controller: _descriptionController,
                  prefixIcon: Icons.description,
                  maxLines: 3,
                  minLines: 3,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  labelText: 'Montant cible',
                  hintText: '10000',
                  controller: _targetAmountController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.attach_money,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  labelText: 'Contribution par membre',
                  hintText: '1000',
                  controller: _contributionAmountController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.money,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  labelText: 'Nombre de membres',
                  hintText: '10',
                  controller: _membersController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.group,
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  value: _isPublic,
                  onChanged: (v) => setState(() => _isPublic = v),
                  title: const Text('Visible publiquement'),
                  subtitle: const Text('Autoriser les autres a voir et rejoindre'),
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _isCreating ? null : _createCycle,
                  child: _isCreating
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Creer le cycle'),
                ),
              ],
            ),
          ),

          // Cycles Disponibles Tab (للانضمام إلى cycles أخرى)
          StreamBuilder<List<Cycle>>(
            stream: _cycleService.getAvailableCycles(userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search_off_outlined,
                          size: 64, color: AppTheme.textSecondary),
                      const SizedBox(height: 16),
                      const Text(
                        'Aucun cycle disponible',
                        style: TextStyle(
                          fontSize: 18,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final cycle = snapshot.data![index];
                  final spotsAvailable = cycle.numberOfMembers - cycle.memberIds.length;
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _joinCycle(cycle.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.withAlpha(25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add_circle_outline,
                                color: Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(cycle.description.isNotEmpty ? cycle.name : cycle.name),
                                  const SizedBox(height: 6),
                                  Text(
                                    cycle.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppTheme.textSecondary),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Places disponibles: $spotsAvailable/${cycle.numberOfMembers}',
                                    style: const TextStyle(fontSize: 12, color: Colors.blue),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 88, maxWidth: 120),
                              child: ElevatedButton.icon(
                                onPressed: () => _joinCycle(cycle.id),
                                icon: const Icon(Icons.person_add, size: 16),
                                label: const Text('Rejoindre'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  backgroundColor: Colors.blue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
