import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

class UserAvatarCircle extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final BoxFit boxFit;
  final Color? borderColor;
  final double borderWidth;

  const new({
    super.key,
    required this.imageUrl,
    required this.size,
    this.boxFit = BoxFit.cover,
    this.borderColor,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    final effectiveBorderColor =
        borderColor ?? Theme.of(context).colorScheme.outline;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: effectiveBorderColor, width: borderWidth),
      ),
      child: ClipOval(
        child: url.isEmpty
            ? Icon(Icons.person_rounded, size: size * 0.6)
            : CachedNetworkImage(
                imageUrl: url,
                fit: boxFit,
                placeholder: (context, url) =>
                    Icon(Icons.person_rounded, size: size * 0.6),
                errorWidget: (context, url, error) =>
                    Icon(Icons.person_rounded, size: size * 0.6),
              ),
      ),
    );
  }
}
