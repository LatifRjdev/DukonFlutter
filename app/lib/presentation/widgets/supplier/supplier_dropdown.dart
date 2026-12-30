import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/supplier.dart';
import '../../../l10n/app_localizations.dart';
import '../../blocs/supplier/supplier_list_bloc.dart';
import '../../blocs/supplier/supplier_list_event.dart';
import '../../blocs/supplier/supplier_list_state.dart';

/// Chooses one of the shop's suppliers, or none.
class SupplierDropdown extends StatefulWidget {
  final String storeId;
  final String? selectedId;

  /// The chosen supplier, when known before the list has arrived.
  final Supplier? selected;
  final ValueChanged<Supplier?> onChanged;

  const SupplierDropdown({
    super.key,
    required this.storeId,
    required this.selectedId,
    this.selected,
    required this.onChanged,
  });

  @override
  State<SupplierDropdown> createState() => _SupplierDropdownState();
}

class _SupplierDropdownState extends State<SupplierDropdown> {
  @override
  void initState() {
    super.initState();
    context
        .read<SupplierListBloc>()
        .add(SupplierListLoadRequested(storeId: widget.storeId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<SupplierListBloc, SupplierListState>(
      // A dropdown has no end to scroll to, so every page is fetched at once.
      listener: (context, state) {
        if (state is SupplierListLoaded &&
            state.hasMore &&
            !state.isLoadingMore &&
            !state.loadMoreFailed) {
          context.read<SupplierListBloc>().add(SupplierListLoadMore());
        }
      },
      builder: (context, state) {
        final listed =
            state is SupplierListLoaded ? state.suppliers : const <Supplier>[];
        final selected = widget.selected;
        final suppliers = [
          if (selected != null && !listed.any((s) => s.id == selected.id))
            selected,
          ...listed,
        ];
        final value = suppliers.any((s) => s.id == widget.selectedId)
            ? widget.selectedId
            : null;
        return DropdownButtonFormField<String>(
          // Takes its value once, when first built, and refuses one that is
          // not among the items yet.
          key: ValueKey((suppliers.length, value)),
          initialValue: value,
          decoration: InputDecoration(
            labelText: l10n.supplier,
            prefixIcon: const Icon(Icons.local_shipping_outlined),
            suffixIcon: value == null
                ? null
                : IconButton(
                    tooltip: l10n.reset,
                    icon: const Icon(Icons.close),
                    onPressed: () => widget.onChanged(null),
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
          ),
          items: [
            for (final supplier in suppliers)
              DropdownMenuItem(value: supplier.id, child: Text(supplier.name)),
          ],
          onChanged: (id) => widget
              .onChanged(suppliers.where((s) => s.id == id).firstOrNull),
        );
      },
    );
  }
}
