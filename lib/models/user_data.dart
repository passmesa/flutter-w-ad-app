class UserData {
  final String name;
  final String email;
  final String title;
  final String mobile;
  final String? website;

  UserData({
    required this.name,
    required this.email,
    required this.title,
    required this.mobile,
    this.website,
  });

  factory UserData.fromMap(Map<String, dynamic> map) {
    return UserData(
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      title: map['title'] ?? '',
      mobile: map['mobile'] ?? '',
      website: map['website'] ?? "www.passme.sa",
    );
  }
}
