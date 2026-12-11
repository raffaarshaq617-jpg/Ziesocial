class BlockedAccount {
  final int id;
  final String name;
  final String username;
  final String avatarInitials;
  final int avatarColorValue;
  final DateTime blockedAt;

  const BlockedAccount({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarInitials,
    required this.avatarColorValue,
    required this.blockedAt,
  });
}
