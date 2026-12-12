import "dart:io";

import 'package:material_ui/material_ui.dart';

import '../data/item_art_catalog.dart';

class ItemArtworkImage extends StatelessWidget {
  const ItemArtworkImage({
    super.key,
    required this.url,
    this.placeholder = const SizedBox.shrink(),
  });
  final String url;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    if (url.startsWith('client:')) {
      return ClientImage(asset: url.substring(7), placeholder: placeholder);
    }
    if (url.startsWith('symbol:')) {
      final base = Uri.parse(url).path.toLowerCase();
      final icon = switch (base) {
        'ruby' ||
        'emerald' ||
        'diamond' ||
        'sapphire' => Icons.diamond_outlined,
        _ when base.contains('ring') => Icons.radio_button_unchecked,
        _ when base.contains('wand') => Icons.auto_fix_high_outlined,
        _ => Icons.category_outlined,
      };
      return FittedBox(
        child: Icon(icon, color: Theme.of(context).colorScheme.primary),
      );
    }
    return Image.file(
      File(url),
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, synchronouslyLoaded) =>
          frame == null ? placeholder : child,
      errorBuilder: (context, error, stack) => placeholder,
    );
  }
}

class ClientImage extends StatelessWidget {
  const ClientImage({
    super.key,
    required this.asset,
    this.placeholder = const SizedBox.shrink(),
  });
  final String asset;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) => FutureBuilder<ItemArtCatalog>(
    future: ItemArtCatalog.shared,
    builder: (context, snapshot) {
      final bytes = snapshot.data?.bytes(asset);
      if (bytes == null) return placeholder;
      return Image.memory(
        bytes,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) => placeholder,
      );
    },
  );
}
