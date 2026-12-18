enum SyncStatus { synced, pending, failed }

class Contact {
  const Contact({
    required this.id,
    this.remoteId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.image = '',
    this.status = SyncStatus.synced,
  });

  final String id;
  final int? remoteId;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String image;
  final SyncStatus status;

  String get fullName => '$firstName $lastName'.trim();

  Contact copyWith({String? firstName, String? lastName, String? email, String? phone, String? image, SyncStatus? status, int? remoteId}) => Contact(
    id: id, remoteId: remoteId ?? this.remoteId,
    firstName: firstName ?? this.firstName, lastName: lastName ?? this.lastName,
    email: email ?? this.email, phone: phone ?? this.phone,
    image: image ?? this.image, status: status ?? this.status,
  );

  Map<String, Object?> toMap() => {
    'id': id, 'remote_id': remoteId, 'first_name': firstName, 'last_name': lastName,
    'email': email, 'phone': phone, 'image': image, 'status': status.name,
  };

  factory Contact.fromMap(Map<String, Object?> map) => Contact(
    id: map['id'] as String,
    remoteId: map['remote_id'] as int?,
    firstName: map['first_name'] as String? ?? '',
    lastName: map['last_name'] as String? ?? '',
    email: map['email'] as String? ?? '',
    phone: map['phone'] as String? ?? '',
    image: map['image'] as String? ?? '',
    status: SyncStatus.values.firstWhere((e) => e.name == map['status'], orElse: () => SyncStatus.synced),
  );
}
