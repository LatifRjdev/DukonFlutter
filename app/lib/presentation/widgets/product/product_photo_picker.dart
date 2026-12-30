import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/photo_url.dart';
import '../../../l10n/app_localizations.dart';
import '../../blocs/product/product_form_bloc.dart';
import '../../blocs/product/product_form_event.dart';
import '../../blocs/product/product_form_state.dart';

/// The photo of the product being added or edited: the one just chosen, or the
/// one it already has. Tapping it chooses another.
class ProductPhotoPicker extends StatelessWidget {
  final double height;
  final Color color;

  /// Shown while there is no photo.
  final Widget placeholder;

  const ProductPhotoPicker({
    super.key,
    required this.height,
    required this.color,
    required this.placeholder,
  });

  Future<void> _pick(BuildContext context) async {
    final form = context.read<ProductFormBloc>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked != null) form.add(ProductFormPhotoPicked(picked.path));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context)!.a11yUploadPhoto,
      button: true,
      child: GestureDetector(
        onTap: () => _pick(context),
        child: BlocBuilder<ProductFormBloc, ProductFormState>(
          buildWhen: (prev, curr) =>
              prev.photoPath != curr.photoPath ||
              prev.productData['imageUrl'] != curr.productData['imageUrl'],
          builder: (context, state) {
            final chosen = state.photoPath;
            final saved = state.productData['imageUrl'] as String?;
            final photo = chosen != null
                ? Image.file(File(chosen), fit: BoxFit.cover)
                : saved != null
                    ? Image.network(
                        photoUrl(saved),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => placeholder,
                      )
                    : null;
            return Container(
              width: double.infinity,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(
                  color: photo != null ? context.primary : context.border,
                  width: photo != null ? 2 : 1,
                ),
              ),
              child: photo == null
                  ? placeholder
                  : ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusLg - 1),
                      child: photo,
                    ),
            );
          },
        ),
      ),
    );
  }
}
