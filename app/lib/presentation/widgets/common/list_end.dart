import 'package:flutter/material.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

/// What follows the last row loaded: the next page on its way, a button when
/// it did not arrive, or nothing.
class ListEnd extends StatelessWidget {
  final bool hasMore;
  final bool loadMoreFailed;
  final int currentPage;
  final VoidCallback onLoadMore;

  const ListEnd({
    super.key,
    required this.hasMore,
    required this.loadMoreFailed,
    required this.currentPage,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasMore) return const SizedBox.shrink();
    if (loadMoreFailed) {
      return Center(
        child: TextButton(
          onPressed: onLoadMore,
          child: Text(AppLocalizations.of(context)!.loadMore),
        ),
      );
    }
    return _NextPageLoader(key: ValueKey(currentPage), onLoadMore: onLoadMore);
  }
}

/// Asks for the next page by coming into being. A list builds it only near the
/// end, and also when the rows do not fill the screen and there is nothing to
/// scroll. Keyed by page, so each page asks once.
class _NextPageLoader extends StatefulWidget {
  final VoidCallback onLoadMore;

  const _NextPageLoader({super.key, required this.onLoadMore});

  @override
  State<_NextPageLoader> createState() => _NextPageLoaderState();
}

class _NextPageLoaderState extends State<_NextPageLoader> {
  @override
  void initState() {
    super.initState();
    widget.onLoadMore();
  }

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
}
