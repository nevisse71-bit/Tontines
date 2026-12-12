import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/cycle.dart';
import '../../models/payment.dart';
import '../../services/auth_service.dart';
import '../../services/cycle_service.dart';
import '../../services/payment_service.dart';

/// Screen to record and follow the payments of the signed-in member.
class PaymentManagementScreen extends StatefulWidget {
  const PaymentManagementScreen({super.key});

  @override
  State<PaymentManagementScreen> createState() =>
      _PaymentManagementScreenState();
}

class _PaymentManagementScreenState extends State<PaymentManagementScreen> {
  final PaymentService _paymentService = PaymentService();
  final CycleService _cycleService = CycleService();

  Future<void> _openPaymentForm(String userId) async {
    List<Cycle> cycles;
    try {
      cycles = await _cycleService.getCyclesByUser(userId).first;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement des cycles: $e')),
      );
      return;
    }

    if (!mounted) return;

    if (cycles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rejoignez un cycle avant d\'enregistrer un paiement'),
        ),
      );
      return;
    }

    final result = await showDialog<_PaymentFormResult>(
      context: context,
      builder: (context) => _PaymentFormDialog(cycles: cycles),
    );

    if (result == null || !mounted) return;

    try {
      await _paymentService.recordPayment(
        cycleId: result.cycleId,
        memberId: userId,
        amount: result.amount,
        receiptUrl: null,
        notes: result.notes,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paiement enregistre avec succes')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthService>().currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des Paiements')),
      body: StreamBuilder<List<Payment>>(
        stream: _paymentService.getPaymentsByMember(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: AppTheme.errorColor),
                    const SizedBox(height: 16),
                    Text(
                      'Erreur: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }

          final payments = snapshot.data ?? const <Payment>[];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(payments: payments),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Historique',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${payments.length} paiement(s)',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (payments.isEmpty)
                const _EmptyPayments()
              else
                ...payments.map((payment) => _PaymentCard(payment: payment)),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openPaymentForm(userId),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau paiement'),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final List<Payment> payments;

  const _SummaryCard({required this.payments});

  @override
  Widget build(BuildContext context) {
    final approved = payments.where((p) => p.status == 'approved' || p.status == 'paid');
    final totalPaid = approved.fold<int>(0, (sum, p) => sum + p.amount);
    final pending = payments.where((p) => p.status == 'pending').length;
    final late = payments.where((p) => p.status == 'late').length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Total verse',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _formatAmount(totalPaid),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'En attente',
                    value: '$pending',
                    color: Colors.orange,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'En retard',
                    value: '$late',
                    color: AppTheme.errorColor,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Payes',
                    value: '${approved.length}',
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final Payment payment;

  const _PaymentCard({required this.payment});

  @override
  Widget build(BuildContext context) {
    final status = _statusStyle(payment.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: status.color.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.receipt_long, color: status.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatAmount(payment.amount),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tour ${payment.roundNumber} - ${_formatDate(payment.createdAt)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  if (payment.notes != null && payment.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      payment.notes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: status.color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                status.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: status.color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPayments extends StatelessWidget {
  const _EmptyPayments();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucun paiement enregistre',
            style: TextStyle(fontSize: 18, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Appuyez sur "Nouveau paiement" pour commencer',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PaymentFormResult {
  final String cycleId;
  final int amount;
  final String? notes;

  const _PaymentFormResult({
    required this.cycleId,
    required this.amount,
    required this.notes,
  });
}

class _PaymentFormDialog extends StatefulWidget {
  final List<Cycle> cycles;

  const _PaymentFormDialog({required this.cycles});

  @override
  State<_PaymentFormDialog> createState() => _PaymentFormDialogState();
}

class _PaymentFormDialogState extends State<_PaymentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String? _cycleId;

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      _PaymentFormResult(
        cycleId: _cycleId!,
        amount: int.parse(_amountController.text.trim()),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouveau paiement'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _cycleId,
                decoration: const InputDecoration(
                  labelText: 'Cycle',
                  prefixIcon: Icon(Icons.repeat),
                ),
                items: widget.cycles
                    .map(
                      (cycle) => DropdownMenuItem(
                        value: cycle.id,
                        child: Text(
                          cycle.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _cycleId = value),
                validator: (value) =>
                    value == null ? 'Veuillez choisir un cycle' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Montant',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final amount = int.tryParse(value?.trim() ?? '');
                  if (amount == null || amount <= 0) {
                    return 'Montant invalide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (optionnel)',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class _StatusStyle {
  final String label;
  final Color color;

  const _StatusStyle(this.label, this.color);
}

_StatusStyle _statusStyle(String status) {
  switch (status) {
    case 'paid':
    case 'approved':
      return const _StatusStyle('Paye', Colors.green);
    case 'verified':
      return const _StatusStyle('Verifie', Colors.blue);
    case 'late':
      return _StatusStyle('En retard', AppTheme.errorColor);
    case 'failed':
      return _StatusStyle('Echoue', AppTheme.errorColor);
    case 'pending':
    default:
      return const _StatusStyle('En attente', Colors.orange);
  }
}

String _formatAmount(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(' ');
    }
    buffer.write(digits[i]);
  }
  final sign = amount < 0 ? '-' : '';
  return '$sign$buffer MRU';
}

String _formatDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}
