import 'package:flutter/material.dart';

import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../../core/theme/brand_tokens.dart';

class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.listing,
    required this.saved,
    required this.onTap,
    required this.onToggleSaved,
  });

  final Listing listing;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RepaintBoundary(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ListingImage(imageUrl: listing.image),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.02),
                            Colors.black.withValues(alpha: 0.42),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _GlassTag(
                                  label: CategoryCatalog.labelOf(listing.category),
                                ),
                                if (listing.verified)
                                  const _GlassTag(
                                    label: 'Verified',
                                    icon: Icons.verified_rounded,
                                  ),
                                if (listing.isFeatured)
                                  const _GlassTag(
                                    label: 'Featured',
                                    icon: Icons.bolt_rounded,
                                  ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: onToggleSaved,
                            color: saved
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                            icon: Icon(
                              saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      listing.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listing.priceRange,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const Icon(Icons.near_me_rounded, size: 16),
                        const SizedBox(width: 4),
                        Text('${listing.distance.toStringAsFixed(1)} km'),
                        const SizedBox(width: 12),
                        const Icon(Icons.star_rounded, size: 16, color: Color(0xFFEAB308)),
                        const SizedBox(width: 4),
                        Text(listing.rating.toStringAsFixed(1)),
                      ],
                    ),
                    if (listing.amenities.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final amenity in listing.amenities.take(4))
                            Chip(
                              label: Text(amenity),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ListingImage extends StatelessWidget {
  const ListingImage({
    super.key,
    required this.imageUrl,
    this.borderRadius,
  });

  final String imageUrl;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final cacheWidth = (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round();
    final placeholder = Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: BrandTokens.heroGradient,
      ),
      child: const Center(
        child: Icon(
          Icons.apartment_rounded,
          color: Colors.white,
          size: 42,
        ),
      ),
    );

    if (imageUrl.trim().isEmpty) {
      return placeholder;
    }

    final image = Image(
      image: ResizeImage.resizeIfNeeded(
        cacheWidth,
        null,
        NetworkImage(imageUrl),
      ),
      fit: BoxFit.cover,
      filterQuality: FilterQuality.low,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => placeholder,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return placeholder;
      },
    );

    if (borderRadius == null) return image;
    return ClipRRect(
      borderRadius: borderRadius!,
      child: image,
    );
  }
}

class _GlassTag extends StatelessWidget {
  const _GlassTag({
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
