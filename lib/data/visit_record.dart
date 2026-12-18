import 'package:objectbox/objectbox.dart';

import 'visit.dart';

/// Storage entity kept separate so screens and sync use immutable Visit values.
@Entity()
class VisitRecord {
  VisitRecord({
    this.objectboxId = 0,
    required this.visitId,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.photoName,
    required this.createdAt,
    this.synced = false,
    this.attempts = 0,
    this.nextRetryAt,
  });

  @Id()
  int objectboxId;

  // ObjectBox's numeric ID is local. Keep the UUID stable for upload retries.
  @Unique()
  String visitId;
  String shop;
  String outcome;
  String note;
  String photoName;
  @Property(type: PropertyType.date)
  DateTime createdAt;
  bool synced;
  int attempts;
  @Property(type: PropertyType.date)
  DateTime? nextRetryAt;

  factory VisitRecord.fromVisit(Visit visit) => VisitRecord(
    visitId: visit.id,
    shop: visit.shop,
    outcome: visit.outcome,
    note: visit.note,
    photoName: visit.photoName,
    createdAt: visit.createdAt,
    synced: visit.synced,
    attempts: visit.attempts,
    nextRetryAt: visit.nextRetryAt,
  );

  Visit toVisit() => Visit(
    id: visitId,
    shop: shop,
    outcome: outcome,
    note: note,
    photoName: photoName,
    createdAt: createdAt,
    synced: synced,
    attempts: attempts,
    nextRetryAt: nextRetryAt,
  );
}
