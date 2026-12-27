/// Persisted app lock state containing only a random salt and SHA-256 digest.
/// Plaintext passcodes are never stored.
class SecurityConfig {
  const SecurityConfig({
    this.isEnabled = false,
    this.salt = '',
    this.pinHash = '',
  });

  final bool isEnabled;
  final String salt;
  final String pinHash;

  Map<String, dynamic> toJson() => {
        'isEnabled': isEnabled,
        'salt': salt,
        'pinHash': pinHash,
      };

  factory SecurityConfig.fromJson(Map<String, dynamic> json) {
    return SecurityConfig(
      isEnabled: json['isEnabled'] as bool? ?? false,
      salt: json['salt'] as String? ?? '',
      pinHash: json['pinHash'] as String? ?? '',
    );
  }
}
