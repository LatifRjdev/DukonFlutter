import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

import '../../l10n/plural_ru.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../blocs/category/category_bloc.dart';
import '../../blocs/category/category_event.dart';
import '../../blocs/category/category_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_loading.dart';
import '../../widgets/common/app_error_widget.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  String _getStoreId(BuildContext context) {
    final storeState = context.read<StoreBloc>().state;
    return storeState is StoreLoaded ? storeState.selectedStore?.id ?? '' : '';
  }


  void _showCategoryDialog(BuildContext context, {String? id, String? currentName}) {
    final controller = TextEditingController(text: currentName);
    final isEditing = id != null;

    // Dispose the controller once the dialog route is actually gone so the
    // widget tree never holds a detached controller (FE-P1-004).
    showDialog(
      context: context,
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx)!;
        return AlertDialog(
          title: Text(
              isEditing ? l10n.categoriesEditTitle : l10n.categoriesNewTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.itemName,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  final storeId = _getStoreId(context);
                  if (isEditing) {
                    context.read<CategoryBloc>().add(CategoryUpdateRequested(
                      storeId: storeId,
                      id: id,
                      name: name,
                    ));
                  } else {
                    context.read<CategoryBloc>().add(CategoryCreateRequested(
                      storeId: storeId,
                      name: name,
                    ));
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(isEditing ? l10n.save : l10n.create),
            ),
          ],
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _confirmDelete(BuildContext context, String categoryId, String name) {
    showDialog(
      context: context,
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx)!;
        return AlertDialog(
          title: Text(l10n.categoriesDeleteTitle),
          content: Text(l10n.deleteConfirmBody(name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () {
                final storeId = _getStoreId(context);
                context.read<CategoryBloc>().add(CategoryDeleteRequested(
                  storeId: storeId,
                  id: categoryId,
                ));
                Navigator.pop(ctx);
              },
              child: Text(l10n.delete,
                  style: const TextStyle(color: AppColors.error)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.categories),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocBuilder<CategoryBloc, CategoryState>(
        builder: (context, state) {
          if (state is CategoryLoading) {
            return const AppLoading();
          }
          if (state is CategoryError) {
            return AppErrorWidget(
              message: state.message.resolve(l10n),
              onRetry: () {
                final storeId = _getStoreId(context);
                context.read<CategoryBloc>().add(CategoryLoadRequested(storeId));
              },
            );
          }
          if (state is CategoryLoaded) {
            if (state.categories.isEmpty) {
              return AppEmptyState(
                icon: Icons.category_outlined,
                title: l10n.categoriesEmptyTitle,
                subtitle: l10n.categoriesEmptySubtitle,
                buttonText: l10n.categoriesEmptyButton,
                onButtonPressed: () => _showCategoryDialog(context),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              itemCount: state.categories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final category = state.categories[index];
                return AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusMd),
                        ),
                        child: const Icon(Icons.category,
                            color: AppColors.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(category.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('${category.productCount} ${pluralFormRu(
                                  category.productCount,
                                  one: l10n.productCountOne,
                                  few: l10n.productCountFew,
                                  many: l10n.productCountMany,
                                )}',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: context.textSecondary)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.a11yEditCategory,
                        icon: Icon(Icons.edit_outlined,
                            size: 20, color: context.textSecondary),
                        onPressed: () => _showCategoryDialog(
                          context,
                          id: category.id,
                          currentName: category.name,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.a11yDeleteCategory,
                        icon: const Icon(Icons.delete_outline,
                            size: 20, color: AppColors.error),
                        onPressed: () =>
                            _confirmDelete(context, category.id, category.name),
                      ),
                    ],
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _showCategoryDialog(context),
        child: Icon(Icons.add, color: context.onPrimary),
      ),
    );
  }
}
