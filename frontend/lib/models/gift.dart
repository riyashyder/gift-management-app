class Gift {
  final String id;
  final String eventId;
  final String guestId;
  final String qrToken;
  final String status; // locked, unlocked, redeemed
  final String? unlockedAt;
  final String? redeemedAt;
  final String? redeemedBy;
  final String? createdAt;

  Gift({
    required this.id,
    required this.eventId,
    required this.guestId,
    required this.qrToken,
    required this.status,
    this.unlockedAt,
    this.redeemedAt,
    this.redeemedBy,
    this.createdAt,
  });

  factory Gift.fromJson(Map<String, dynamic> json) {
    return Gift(
      id: json['id'] ?? '',
      eventId: json['event_id'] ?? '',
      guestId: json['guest_id'] ?? '',
      qrToken: json['qr_token'] ?? '',
      status: json['status'] ?? 'locked',
      unlockedAt: json['unlocked_at'],
      redeemedAt: json['redeemed_at'],
      redeemedBy: json['redeemed_by'],
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event_id': eventId,
      'guest_id': guestId,
      'qr_token': qrToken,
      'status': status,
      'unlocked_at': unlockedAt,
      'redeemed_at': redeemedAt,
      'redeemed_by': redeemedBy,
      'created_at': createdAt,
    };
  }

  bool get isLocked => status == 'locked';
  bool get isUnlocked => status == 'unlocked';
  bool get isRedeemed => status == 'redeemed';
}
