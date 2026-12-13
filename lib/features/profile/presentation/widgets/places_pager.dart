import 'package:material_ui/material_ui.dart';

/// Numbered page selector. Renders nothing while the list owns a single page.
class PlacesPager extends StatelessWidget {
  const PlacesPager({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onPageSelected,
  });

  final int page;
  final int pageCount;
  final ValueChanged<int> onPageSelected;

  @override
  Widget build(BuildContext context) {
    if (pageCount <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: page > 0 ? () => onPageSelected(page - 1) : null,
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous page',
          visualDensity: VisualDensity.compact,
        ),
        for (final index in _windowPages())
          if (index == null)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('…'),
            )
          else
            _PageButton(
              index: index,
              isSelected: index == page,
              onPressed: () => onPageSelected(index),
            ),
        IconButton(
          onPressed: page < pageCount - 1
              ? () => onPageSelected(page + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Next page',
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  List<int?> _windowPages() {
    final pages = <int>{
      0,
      pageCount - 1,
      page - 1,
      page,
      page + 1,
    }.where((index) => index >= 0 && index < pageCount).toList()..sort();

    final result = <int?>[];
    for (var index = 0; index < pages.length; index++) {
      if (index > 0 && pages[index] - pages[index - 1] > 1) {
        result.add(null);
      }
      result.add(pages[index]);
    }
    return result;
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.index,
    required this.isSelected,
    required this.onPressed,
  });

  final int index;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton(
        onPressed: isSelected ? null : onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(36, 36),
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
          backgroundColor: isSelected ? colors.primaryContainer : null,
          foregroundColor: isSelected ? colors.onPrimaryContainer : null,
          disabledBackgroundColor: colors.primaryContainer,
          disabledForegroundColor: colors.onPrimaryContainer,
        ),
        child: Text('${index + 1}'),
      ),
    );
  }
}
