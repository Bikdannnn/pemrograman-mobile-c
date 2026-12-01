import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'foodview_star_rating.dart';

ImageProvider? _resolveAvatarProvider(String path) {
  final clean = path.trim();
  if (clean.isEmpty) return null;
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    return NetworkImage(clean);
  }
  return AssetImage(clean);
}

Widget _avatarChild(String avatarAsset) {
  return _resolveAvatarProvider(avatarAsset) == null
      ? const Icon(Icons.person_rounded, color: AppColors.textGray)
      : const SizedBox.shrink();
}

/// Item Ulasan/Komentar Pelanggan sesuai `Components.svg`, `USER.svg`, dan `PEMILIK RESTORAN.svg`:
/// Avatar bulat di kiri, nama pengguna abu-abu, teks komentar hitam, dan 5 bintang di bawahnya.
class FoodViewReviewCommentTile extends StatelessWidget {
  final String userName;
  final String comment;
  final String avatarAsset;
  final double rating;

  const FoodViewReviewCommentTile({
    super.key,
    required this.userName,
    required this.comment,
    required this.avatarAsset,
    this.rating = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.softSage,
                backgroundImage: _resolveAvatarProvider(avatarAsset),
                child: _avatarChild(avatarAsset),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (rating > 0) FoodViewStarRow(rating: rating, size: 13.5),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comment,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Item Daftar Chat (`Chat Toko` pada User & `Chat Pelanggan` pada Pemilik Restoran) sesuai `Components.svg`.
class FoodViewChatListTile extends StatelessWidget {
  final String name;
  final String lastMessage;
  final String time;
  final int unreadCount;
  final String avatarAsset;
  final VoidCallback onTap;

  const FoodViewChatListTile({
    super.key,
    required this.name,
    required this.lastMessage,
    required this.time,
    this.unreadCount = 0,
    required this.avatarAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundImage: _resolveAvatarProvider(avatarAsset),
              child: _avatarChild(avatarAsset),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lastMessage,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textGray,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                if (unreadCount > 0)
                  Container(
                    width: 17,
                    height: 17,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryOrange,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 17),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Gelembung pesan percakapan (`Chat Bubble`) sesuai layar Chat di `USER.svg` & `PEMILIK RESTORAN.svg`:
/// - Bubble hijau muda `#E1EEDD` untuk pesan yang disorot / dikirim
/// - Bubble putih ber-border abu tipis untuk balasan
class FoodViewChatBubble extends StatelessWidget {
  final String text;
  final bool isGreenBubble;
  final bool alignRight;

  const FoodViewChatBubble({
    super.key,
    required this.text,
    required this.isGreenBubble,
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 310),
        decoration: BoxDecoration(
          color: isGreenBubble ? AppColors.lightGreenPill : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: isGreenBubble
              ? null
              : Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textDark,
            height: 1.38,
          ),
        ),
      ),
    );
  }
}

/// Item Notifikasi pada layar `Notifikasi` Pemilik Restoran sesuai `Components.svg` & `PEMILIK RESTORAN.svg`:
/// Avatar bulat di kiri, nama menu berwarna oranye di atas, dan teks `"<user> memberi 5 bintang."` di bawahnya.
class FoodViewNotificationTile extends StatelessWidget {
  final String menuName;
  final String userName;
  final String comment;
  final int stars;
  final String avatarAsset;
  final bool isRead;
  final VoidCallback? onTap;

  const FoodViewNotificationTile({
    super.key,
    required this.menuName,
    required this.userName,
    this.comment = '',
    this.stars = 0,
    required this.avatarAsset,
    this.isRead = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color:
            isRead ? Colors.transparent : AppColors.primaryOrange.withAlpha(14),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundImage: _resolveAvatarProvider(avatarAsset),
              child: _avatarChild(avatarAsset),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          menuName,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$userName memberi $stars bintang.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (comment.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '"$comment"',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
