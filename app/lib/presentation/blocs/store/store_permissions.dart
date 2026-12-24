import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'store_bloc.dart';
import 'store_state.dart';

/// What the signed-in person may do in the selected store.
///
/// Only decides what to *show*. The server refuses the request either way, so
/// "not known yet" counts as allowed: an owner should not see tabs appear one
/// by one while the store loads.
extension StorePermissions on BuildContext {
  /// Rebuilds the caller when the store changes, so use it in `build`.
  bool can(String permission) {
    final state = watch<StoreBloc>().state;
    return state is StoreLoaded
        ? state.selectedStore?.can(permission) ?? true
        : true;
  }

  /// Purchase prices: whoever sees profit, and whoever types them in.
  bool get canSeeCost => can('finances.view') || can('products.manage');
}
