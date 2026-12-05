class Profile {
  const Profile({
    this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.middleName,
    this.suffix,
    this.birthDate,
    this.phone,
    this.location,
  });

  final String? id;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String? suffix;
  final String email;
  final String? phone;
  final DateTime? birthDate;
  final String? location;

  Profile copyWith({
    String? id,
    String? firstName,
    String? middleName,
    String? lastName,
    String? suffix,
    String? email,
    String? phone,
    DateTime? birthDate,
    String? location,
  }) {
    return Profile(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      suffix: suffix ?? this.suffix,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      birthDate: birthDate ?? this.birthDate,
      location: location ?? this.location,
    );
  }
}
