import 'post_model.dart'; // Reuse PostAuthor

class CommentModel {
  final int id;
  final int postId;
  final String content;
  final String createdAt;
  final PostAuthor? author;

  // Getter alias untuk memudahkan integrasi sesuai spesifikasi
  int get idPostingan => postId;
  String get username => author?.username ?? '';
  String get isiKomentar => content;
  String get waktuDibuat => createdAt;

  CommentModel({
    required this.id,
    this.postId = 0,
    required this.content,
    required this.createdAt,
    this.author,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      postId: (json['post_id'] is int)
          ? json['post_id'] as int
          : int.tryParse(json['post_id']?.toString() ?? '') ?? 0,
      content: json['content']?.toString() ?? json['text']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? json['create_date']?.toString() ?? '',
      author: (json['author'] is Map)
          ? PostAuthor.fromJson(Map<String, dynamic>.from(json['author'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'content': content,
      'created_at': createdAt,
      'author': author?.toJson(),
    };
  }

  /// Format waktu ramah pengguna
  String get formattedTime {
    if (createdAt.isEmpty) return '';
    final dt = DateTime.tryParse(createdAt);
    if (dt == null) return createdAt;
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    return '$day/$month/$year';
  }
}
