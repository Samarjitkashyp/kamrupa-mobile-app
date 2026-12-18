import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/api_client.dart';

class UserAvatar extends StatelessWidget {
  final String? url;
  final String? name;
  final double radius;

  const UserAvatar({
    super.key,
    this.url,
    this.name,
    this.radius = 20,
  });

  String get _initials {
    final base = (name ?? 'U').trim();
    if (base.isEmpty) return 'U';
    final parts = base.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return base.substring(0, base.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiClient.instance.resolveMediaUrl(url);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: KamrupaTheme.brandGradient,
      ),
      clipBehavior: Clip.antiAlias,
      child: resolved.isNotEmpty
          ? Image.network(
              resolved,
              fit: BoxFit.cover,
              cacheWidth: (radius * 4).round(),
              errorBuilder: (_, _, _) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return Center(
      child: Text(
        _initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}
