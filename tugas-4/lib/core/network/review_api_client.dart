import 'dart:convert';
import 'package:http/http.dart' as http;

/// Model untuk ulasan dan profil reviewer otentik dari RandomUser.me & DummyJSON API
class RealUserReviewItem {
  final String reviewerName;
  final String avatarUrl;
  final String comment;
  final double rating;

  const RealUserReviewItem({
    required this.reviewerName,
    required this.avatarUrl,
    required this.comment,
    this.rating = 0,
  });
}

/// Client HTTP untuk RandomUser.me API (nama & foto) dan DummyJSON Comments (isi komentar).
class ReviewApiClient {
  final http.Client _client;

  ReviewApiClient({http.Client? client}) : _client = client ?? http.Client();

  /// Mengambil data reviewer dengan foto profil asli HD dan komentar dari API.
  /// Jika salah satu API gagal, client mengembalikan daftar kosong.
  Future<List<RealUserReviewItem>> fetchCustomerReviews({int count = 6}) async {
    try {
      final userUri = Uri.parse(
        'https://randomuser.me/api/?results=$count&inc=name,picture&nat=id,us',
      );
      final commentUri = Uri.parse(
        'https://dummyjson.com/comments?limit=$count',
      );

      final responses = await Future.wait([
        _client.get(userUri).timeout(const Duration(seconds: 7)),
        _client.get(commentUri).timeout(const Duration(seconds: 7)),
      ]);

      final userResponse = responses[0];
      final commentResponse = responses[1];
      if (userResponse.statusCode != 200 ||
          commentResponse.statusCode != 200) {
        return const [];
      }

      final userDecoded =
          json.decode(userResponse.body) as Map<String, dynamic>;
      final userResults = (userDecoded['results'] as List<dynamic>?) ?? [];

      final commentDecoded =
          json.decode(commentResponse.body) as Map<String, dynamic>;
      final commentResults =
          (commentDecoded['comments'] as List<dynamic>?) ?? [];

      final comments = commentResults
          .whereType<Map<String, dynamic>>()
          .map((c) => (c['body'] as String?) ?? '')
          .where((body) => body.isNotEmpty)
          .toList();

      if (userResults.isEmpty || comments.isEmpty) return const [];

      final reviews = <RealUserReviewItem>[];
      for (var i = 0; i < userResults.length; i++) {
        final userMap = userResults[i] as Map<String, dynamic>;
        final nameMap = (userMap['name'] as Map<String, dynamic>?) ?? {};
        final pictureMap = (userMap['picture'] as Map<String, dynamic>?) ?? {};

        final first = (nameMap['first'] as String?) ?? '';
        final last = (nameMap['last'] as String?) ?? '';
        final fullName = '$first $last'.trim();
        final avatar =
            (pictureMap['medium'] as String?) ??
            (pictureMap['thumbnail'] as String?) ??
            '';

        reviews.add(
          RealUserReviewItem(
            reviewerName: fullName,
            avatarUrl: avatar,
            comment: comments[i % comments.length],
          ),
        );
      }

      return reviews;
    } catch (_) {
      return const [];
    }
  }
}
