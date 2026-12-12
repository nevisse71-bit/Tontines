import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/cycle.dart';
import '../../models/payment.dart';
import '../../models/vote.dart';
import '../../models/report.dart';
import '../../services/cycle_service.dart';
import '../../services/payment_service.dart';
import '../../services/vote_service.dart';
import '../../services/report_service.dart';
import '../../services/auth_service.dart';
import '../../services/logging_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late CycleService _cycleService;
  late PaymentService _paymentService;
  late VoteService _voteService;
  late ReportService _reportService;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _cycleService = CycleService();
    _paymentService = PaymentService();
    _voteService = VoteService();
    _reportService = ReportService();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Cycles'),
            Tab(text: 'Paiements'),
            Tab(text: 'Votes'),
            Tab(text: 'Rapports'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ============ CYCLES TAB ============
          _buildCyclesTab(),
          
          // ============ PAYMENTS TAB ============
          _buildPaymentsTab(),
          
          // ============ VOTES TAB ============
          _buildVotesTab(),
          
          // ============ REPORTS TAB ============
          _buildReportsTab(),
        ],
      ),
    );
  }

  // ============ CYCLES TAB ============
  Widget _buildCyclesTab() {
    return StreamBuilder<List<Cycle>>(
      stream: _cycleService.getActiveCycles(),
      builder: (context, snapshot) {
        LoggingService.d('Admin Cycles - connectionState: ${snapshot.connectionState}, hasData: ${snapshot.hasData}, data: ${snapshot.data?.length ?? 0}');
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(child: Text('Aucun cycle actif (${snapshot.data?.length ?? 0} cycles trouvés)'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final cycle = snapshot.data![index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                onExpansionChanged: (isExpanded) {
                  LoggingService.d('Cycle ${cycle.name} expanded: $isExpanded');
                },
                title: Text(cycle.name),
                subtitle: Text('${cycle.memberIds.length}/${cycle.numberOfMembers} membres'),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('Montant cible', '${cycle.targetAmount} MRU'),
                        const SizedBox(height: 8),
                        _buildInfoRow('Montant/Membre', '${cycle.contributionAmount} MRU'),
                        const SizedBox(height: 8),
                        _buildInfoRow('Statut', cycle.status.toUpperCase()),
                        const SizedBox(height: 8),
                        _buildInfoRow('Public', cycle.isPublic ? 'Oui' : 'Non'),
                        const SizedBox(height: 16),
                        const Text(
                          'Membres:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...cycle.memberIds.map((memberId) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(memberId),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 180),
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        try {
                                          await _cycleService.removeMemberFromCycle(cycle.id, memberId);
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Membre supprime')),
                                          );
                                        } catch (e) {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Erreur: $e')),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.delete),
                                      label: const Text('Retirer'),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ============ PAYMENTS TAB ============
  Widget _buildPaymentsTab() {
    return StreamBuilder<List<Cycle>>(
      stream: _cycleService.getActiveCycles(),
      builder: (context, cycleSnapshot) {
        LoggingService.d('Admin Payments - Cycles: ${cycleSnapshot.data?.length ?? 0}');
        
        if (cycleSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!cycleSnapshot.hasData || cycleSnapshot.data!.isEmpty) {
          return const Center(child: Text('Aucun cycle'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: cycleSnapshot.data!.length,
          itemBuilder: (context, cycleIndex) {
            final cycle = cycleSnapshot.data![cycleIndex];
            return StreamBuilder<List<Payment>>(
              stream: _paymentService.getPaymentsByCycle(cycle.id),
              builder: (context, paymentSnapshot) {
                LoggingService.d('Payments for ${cycle.name}: ${paymentSnapshot.data?.length ?? 0} (connectionState: ${paymentSnapshot.connectionState})');
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    onExpansionChanged: (isExpanded) {
                      LoggingService.d('Payments ${cycle.name} expanded: $isExpanded, data: ${paymentSnapshot.data?.length ?? 0}');
                    },
                    title: Text('${cycle.name} - Paiements'),
                    subtitle: Text('${paymentSnapshot.data?.length ?? 0} paiements'),
                    children: [
                      if (!paymentSnapshot.hasData || paymentSnapshot.data!.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          child: const Text('Aucun paiement'),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: paymentSnapshot.data!.map((payment) {
                              return Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${payment.amount} MRU - ${payment.memberId}',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            'Status: ${payment.status}',
                                            style: TextStyle(
                                              color: payment.status == 'approved'
                                                  ? Colors.green
                                                  : payment.status == 'pending'
                                                      ? Colors.orange
                                                      : Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton(
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          child: const Text('Approuver'),
                                          onTap: () async {
                                            try {
                                              await _paymentService.approvePayment(
                                                payment.id,
                                                'admin',
                                              );
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Paiement approuve')),
                                              );
                                            } catch (e) {
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Erreur: $e')),
                                              );
                                            }
                                          },
                                        ),
                                        PopupMenuItem(
                                          child: const Text('Rejeter'),
                                          onTap: () async {
                                            try {
                                              await _paymentService.rejectPayment(
                                                payment.id,
                                                'Rejected by admin',
                                              );
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Paiement rejete')),
                                              );
                                            } catch (e) {
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Erreur: $e')),
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ============ VOTES TAB ============
  Widget _buildVotesTab() {
    return StreamBuilder<List<Cycle>>(
      stream: _cycleService.getActiveCycles(),
      builder: (context, cycleSnapshot) {
        LoggingService.d('Admin Votes - Cycles: ${cycleSnapshot.data?.length ?? 0}');
        
        if (cycleSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!cycleSnapshot.hasData || cycleSnapshot.data!.isEmpty) {
          return const Center(child: Text('Aucun cycle'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: cycleSnapshot.data!.length,
          itemBuilder: (context, cycleIndex) {
            final cycle = cycleSnapshot.data![cycleIndex];
            return StreamBuilder<List<Vote>>(
              stream: _voteService.getvotesByCycle(cycle.id),
              builder: (context, voteSnapshot) {
                LoggingService.d('Votes for ${cycle.name}: ${voteSnapshot.data?.length ?? 0} (connectionState: ${voteSnapshot.connectionState})');
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    onExpansionChanged: (isExpanded) {
                      LoggingService.d('Votes ${cycle.name} expanded: $isExpanded, data: ${voteSnapshot.data?.length ?? 0}');
                    },
                    title: Text('${cycle.name} - Votes'),
                    subtitle: Text('${voteSnapshot.data?.length ?? 0} votes'),
                    children: [
                      if (!voteSnapshot.hasData || voteSnapshot.data!.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          child: const Text('Aucun vote'),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: voteSnapshot.data!.map((vote) {
                              return Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vote.topic,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      vote.description,
                                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                    ),
                                    const SizedBox(height: 8),
                                    ...vote.options.map((option) {
                                      final count = vote.votes[option] ?? 0;
                                      return Text('$option: $count votes');
                                    }),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Status: ${vote.status}'),
                                        if (vote.status == 'active')
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(maxWidth: 140),
                                            child: ElevatedButton(
                                              onPressed: () async {
                                                try {
                                                  await _voteService.closeVote(vote.id);
                                                  if (!mounted) return;
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(content: Text('Vote ferme')),
                                                  );
                                                } catch (e) {
                                                  if (!mounted) return;
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('Erreur: $e')),
                                                  );
                                                }
                                              },
                                              child: const Text('Fermer'),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ============ REPORTS TAB ============
  Widget _buildReportsTab() {
    return StreamBuilder<List<Cycle>>(
      stream: _cycleService.getActiveCycles(),
      builder: (context, cycleSnapshot) {
        LoggingService.d('Admin Reports - Cycles: ${cycleSnapshot.data?.length ?? 0}');
        
        if (cycleSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!cycleSnapshot.hasData || cycleSnapshot.data!.isEmpty) {
          return const Center(child: Text('Aucun cycle'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: cycleSnapshot.data!.length,
          itemBuilder: (context, cycleIndex) {
            final cycle = cycleSnapshot.data![cycleIndex];
            return StreamBuilder<List<Report>>(
              stream: _reportService.getReportsByCycle(cycle.id),
              builder: (context, reportSnapshot) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    title: Text('${cycle.name} - Rapports'),
                    subtitle: Text('${reportSnapshot.data?.length ?? 0} rapports'),
                    children: [
                      if (!reportSnapshot.hasData || reportSnapshot.data!.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          child: const Text('Aucun rapport'),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: reportSnapshot.data!.map((report) {
                              return Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${report.approvedPayments}/${report.totalMembers} membres',
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryColor.withAlpha(25),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            '${report.completionPercentage.toStringAsFixed(1)}%',
                                            style: const TextStyle(color: AppTheme.primaryColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text('Total: ${report.totalContributions} MRU'),
                                    Text('Genere par: ${report.generatedBy}'),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
