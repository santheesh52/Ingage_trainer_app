class LoginResponse {
  final String refresh;
  final String access;
  final int id;
  final String username;
  final String? mobile;
  final String role;

  LoginResponse({
    required this.refresh,
    required this.access,
    required this.id,
    required this.username,
    this.mobile,
    required this.role,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      refresh: json['refresh'] ?? '',
      access: json['access'] ?? '',
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      mobile: json['mobile'],
      role: json['role'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'refresh': refresh,
      'access': access,
      'id': id,
      'username': username,
      'mobile': mobile,
      'role': role,
    };
  }
}
