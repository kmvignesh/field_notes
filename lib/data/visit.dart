class Visit {
  const Visit({
    required this.id,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.photoName,
    required this.createdAt,
    this.synced = false,
    this.attempts = 0,
    this.nextRetryAt,
  });

  final String id;
  final String shop;
  final String outcome;
  final String note;
  // Relative to app support storage: iOS container paths can change on launch.
  final String photoName;
  final DateTime createdAt;
  final bool synced;
  final int attempts;
  final DateTime? nextRetryAt;
}
