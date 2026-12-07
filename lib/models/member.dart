class Member {
  final int? id;
  final String name;
  final String memberNumber;
  final String? whatsapp;
  final String? ktmPhotoPath;
  final DateTime createdAt;

  const Member({
    this.id,
    required this.name,
    required this.memberNumber,
    this.whatsapp,
    this.ktmPhotoPath,
    required this.createdAt,
  });

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      id: map['id'] as int?,
      name: map['name'] as String,
      memberNumber: map['member_number'] as String,
      whatsapp: map['whatsapp'] as String?,
      ktmPhotoPath: map['ktm_photo_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'member_number': memberNumber,
      'whatsapp': whatsapp,
      'ktm_photo_path': ktmPhotoPath,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Member copyWith({
    int? id,
    String? name,
    String? memberNumber,
    String? whatsapp,
    String? ktmPhotoPath,
    bool clearKtmPhoto = false,
    DateTime? createdAt,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      memberNumber: memberNumber ?? this.memberNumber,
      whatsapp: whatsapp ?? this.whatsapp,
      ktmPhotoPath: clearKtmPhoto ? null : (ktmPhotoPath ?? this.ktmPhotoPath),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MemberSummary {
  final Member member;
  final int activeLoansCount;
  final int unpaidFine;

  const MemberSummary({
    required this.member,
    required this.activeLoansCount,
    required this.unpaidFine,
  });

  bool get hasUnpaidFine => unpaidFine > 0;
}
