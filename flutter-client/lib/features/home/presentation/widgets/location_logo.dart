import 'package:material_ui/material_ui.dart';

class LocationLogo extends StatelessWidget {
  // Constants
  final String? logoUrl;
  final double size;
  final double borderRadius;

  const LocationLogo({
    super.key,
    required this.logoUrl,
    this.size = 40,
    this.borderRadius = 8,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final iconSize = size * 0.6;
    final url = logoUrl?.trim() ?? '';
    final parsed = Uri.tryParse(url);
    final canLoad =
        url.isNotEmpty &&
        parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        parsed.host.isNotEmpty;

    if (!canLoad) {
      return SizedBox.square(
        dimension: size,
        child: Center(child: Icon(Icons.place_outlined, size: iconSize)),
      );
    }

    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: ColoredBox(
          color: colors.surfaceContainerHighest,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            excludeFromSemantics: true,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : Center(child: Icon(Icons.place_outlined, size: iconSize)),
            errorBuilder: (context, error, stackTrace) =>
                Center(child: Icon(Icons.place_outlined, size: iconSize)),
          ),
        ),
      ),
    );
  }
}
