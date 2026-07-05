import 'package:flutter_test/flutter_test.dart';
import 'package:laporin_aja/core/constants/app_constants.dart';
import 'package:laporin_aja/data/models/review_model.dart';
import 'package:laporin_aja/data/services/ai_service.dart';
import 'package:laporin_aja/data/services/demo/demo_database.dart';
import 'package:laporin_aja/data/services/demo/demo_repositories.dart';
import 'package:laporin_aja/data/services/repositories.dart';

TaskReview _review(String role, ReviewDecision decision) => TaskReview(
  id: 'r-$role-${decision.name}',
  taskId: 't1',
  reviewerId: 'u-$role',
  reviewerRole: role,
  decision: decision,
  createdAt: DateTime.now(),
);

void main() {
  group('Workflow.isDoneSatisfied (doneRequiresBothApprovals = true)', () {
    test('tanpa review -> belum bisa ditutup', () {
      expect(Workflow.isDoneSatisfied(const []), isFalse);
    });

    test('hanya admin approve -> belum bisa ditutup', () {
      expect(
        Workflow.isDoneSatisfied([_review('admin', ReviewDecision.approved)]),
        isFalse,
      );
    });

    test('hanya warga approve -> belum bisa ditutup', () {
      expect(
        Workflow.isDoneSatisfied([_review('warga', ReviewDecision.approved)]),
        isFalse,
      );
    });

    test('admin + warga approve -> laporan ditutup', () {
      expect(
        Workflow.isDoneSatisfied([
          _review('warga', ReviewDecision.approved),
          _review('admin', ReviewDecision.approved),
        ]),
        isTrue,
      );
    });

    test('revisi tidak dihitung sebagai persetujuan', () {
      expect(
        Workflow.isDoneSatisfied([
          _review('warga', ReviewDecision.revisionRequested),
          _review('admin', ReviewDecision.approved),
        ]),
        isFalse,
      );
    });
  });

  group('Workflow.slaDeadlineFor', () {
    test('deadline mengikuti jam SLA per urgensi', () {
      final from = DateTime(2026, 7, 5, 8);
      final expectedHours = AppConstants.slaHoursByUrgency[Urgency.high]!;
      expect(
        Workflow.slaDeadlineFor(Urgency.high, from),
        from.add(Duration(hours: expectedHours)),
      );
    });
  });

  group('AiService.mapLabelToCategory (fallback ML Kit)', () {
    final ai = AiService();

    test('label spesifik lampu menang atas kata "street"', () {
      expect(ai.mapLabelToCategory('Street light'), ReportCategory.lamp);
    });

    test('"Daylight" tidak boleh terdeteksi sebagai lampu', () {
      expect(ai.mapLabelToCategory('Daylight'), isNull);
    });

    test('label umum terpetakan ke kategori yang benar', () {
      expect(ai.mapLabelToCategory('Asphalt'), ReportCategory.road);
      expect(ai.mapLabelToCategory('Garbage'), ReportCategory.trash);
      expect(ai.mapLabelToCategory('Water'), ReportCategory.drain);
      expect(ai.mapLabelToCategory('Tree'), ReportCategory.park);
    });

    test('label tak relevan -> null (user pilih manual)', () {
      expect(ai.mapLabelToCategory('Sky'), isNull);
      expect(ai.mapLabelToCategory('Food'), isNull);
    });
  });

  group('Urutan verifikasi: warga dulu, admin menutup', () {
    final db = DemoDatabase.instance;
    final repo = DemoTaskRepository();

    test('admin approve sebelum warga -> ditolak', () async {
      final task = db.hydrate(db.taskById('demo-task-2')!);
      final admin = db.userById('demo-admin-1')!;
      await expectLater(
        repo.submitReview(
          task: task,
          reviewer: admin,
          decision: ReviewDecision.approved,
        ),
        throwsException,
      );
    });

    test('warga konfirmasi lalu admin approve -> laporan done', () async {
      final task = db.hydrate(db.taskById('demo-task-2')!);
      final warga = db.userById('demo-warga-1')!; // pemilik demo-report-3
      final admin = db.userById('demo-admin-1')!;

      await repo.submitReview(
        task: task,
        reviewer: warga,
        decision: ReviewDecision.approved,
      );
      await repo.submitReview(
        task: db.hydrate(db.taskById('demo-task-2')!),
        reviewer: admin,
        decision: ReviewDecision.approved,
      );

      expect(db.taskById('demo-task-2')!.status, TaskStatus.done);
      expect(db.reportById('demo-report-3')!.status, ReportStatus.done);
    });
  });
}
