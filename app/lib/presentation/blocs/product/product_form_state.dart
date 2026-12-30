import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';

class ProductFormState extends Equatable {
  final int currentStep;
  final Map<String, dynamic> productData;
  final bool isLoading;
  final bool isSubmitting;
  final AppMessage? error;
  final String? editingProductId;

  /// The stock of the edited product when the form was opened.
  final double? originalQuantity;
  final bool isSuccess;

  /// The photo chosen on the phone, if any.
  final String? photoPath;

  /// Saved on the phone only, until there is a network.
  final bool isPending;

  /// The product is saved, but the chosen photo is not.
  final bool isPhotoMissing;

  const ProductFormState({
    this.currentStep = 0,
    this.productData = const {},
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
    this.editingProductId,
    this.originalQuantity,
    this.isSuccess = false,
    this.photoPath,
    this.isPending = false,
    this.isPhotoMissing = false,
  });

  /// Step 0: Basic info (name, sku, barcode, category, description)
  /// Step 1: Pricing (costPrice, sellPrice, wholesalePrice)
  /// Step 2: Details (quantity, minQuantity, unit, supplier, image)
  static const int stepBasicInfo = 0;
  static const int stepPricing = 1;
  static const int stepDetails = 2;
  static const int totalSteps = 3;

  bool get isEditing => editingProductId != null;

  ProductFormState copyWith({
    int? currentStep,
    Map<String, dynamic>? productData,
    bool? isLoading,
    bool? isSubmitting,
    AppMessage? error,
    String? editingProductId,
    double? originalQuantity,
    bool? isSuccess,
    String? photoPath,
    bool? isPending,
    bool? isPhotoMissing,
  }) {
    return ProductFormState(
      currentStep: currentStep ?? this.currentStep,
      productData: productData ?? this.productData,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
      editingProductId: editingProductId ?? this.editingProductId,
      originalQuantity: originalQuantity ?? this.originalQuantity,
      isSuccess: isSuccess ?? this.isSuccess,
      photoPath: photoPath ?? this.photoPath,
      isPending: isPending ?? this.isPending,
      isPhotoMissing: isPhotoMissing ?? this.isPhotoMissing,
    );
  }

  @override
  List<Object?> get props => [
        currentStep,
        productData,
        isLoading,
        isSubmitting,
        error,
        editingProductId,
        originalQuantity,
        isSuccess,
        photoPath,
        isPending,
        isPhotoMissing,
      ];
}
