import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/report.dart';
import 'cycle_service.dart';
import 'payment_service.dart';

class ReportService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CycleService _cycleService = CycleService();
  final PaymentService _paymentService = PaymentService();

  CollectionReference<Map<String, dynamic>> get _reportsCollection =>
      _db.collection('reports');

  Future<String> generateReport({
    required String cycleId,
    required String generatedBy,
  }) async {
    print('📋 Generating report for cycle: $cycleId by $generatedBy');
    
    final payments = await _paymentService.getPaymentsByCycle(cycleId).first;
    final cycle = await _cycleService.getCycle(cycleId);

    if (cycle == null) throw Exception('Cycle not found');

    int totalContributions = 0;
    int pendingPayments = 0;
    int approvedPayments = 0;

    for (var payment in payments) {
      if (payment.status == 'pending') {
        pendingPayments++;
      } else if (['approved', 'paid', 'verified'].contains(payment.status)) {
        // اعتبر الدفعات المعتمدة والمدفوعة والمحققة كلها مساهمة صالحة
        approvedPayments++;
        totalContributions += payment.amount;
      }
    }

    final completionPercentage = cycle.numberOfMembers > 0
        ? (approvedPayments / cycle.numberOfMembers) * 100
        : 0.0;

    print('  💰 Total: $totalContributions MRU, Approved: $approvedPayments/$approvedPayments, Pending: $pendingPayments');

    final newReport = Report(
      id: '',
      cycleId: cycleId,
      totalContributions: totalContributions,
      totalMembers: cycle.numberOfMembers,
      pendingPayments: pendingPayments,
      approvedPayments: approvedPayments,
      completionPercentage: completionPercentage,
      generatedAt: DateTime.now(),
      generatedBy: generatedBy,
    );

    final docRef = await _reportsCollection.add(newReport.toFirestore());
    print('✅ Report created with id: ${docRef.id}');
    return docRef.id;
  }

  Future<Report?> getReport(String id) async {
    final doc = await _reportsCollection.doc(id).get();
    if (doc.exists) {
      return Report.fromFirestore(doc);
    }
    return null;
  }

  Stream<List<Report>> getReportsByCycle(String cycleId) {
    print('🔍 getReportsByCycle called with cycleId: $cycleId');
    return _reportsCollection
        .where('cycleId', isEqualTo: cycleId)
        .snapshots()
        .map((snapshot) {
          print('📦 Report snapshot received: ${snapshot.docs.length} reports');
          for (var doc in snapshot.docs) {
            print('  - Report doc: id=${doc.id}, cycleId=${doc['cycleId']}, generated=${doc['generatedAt']}');
          }
          final reports = snapshot.docs
              .map((doc) => Report.fromFirestore(doc))
              .toList();
          reports.sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
          print('✅ Returning ${reports.length} reports (sorted locally)');
          return reports;
        });
  }

  Future<Report?> getLatestReport(String cycleId) async {
    print('🔍 getLatestReport called with cycleId: $cycleId');
    final snapshot = await _reportsCollection
        .where('cycleId', isEqualTo: cycleId)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final reports = snapshot.docs
          .map((doc) => Report.fromFirestore(doc))
          .toList();
      reports.sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
      return reports.first;
    }
    print('  ❌ No reports found for cycle $cycleId');
    return null;
  }

  Future<void> deleteReport(String reportId) async {
    await _reportsCollection.doc(reportId).delete();
  }
}
