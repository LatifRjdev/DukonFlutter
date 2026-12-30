import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/repositories/product_repository.dart';
import 'product_form_event.dart';
import 'product_form_state.dart';

class ProductFormBloc extends Bloc<ProductFormEvent, ProductFormState> {
  final ProductRepository _productRepository;

  ProductFormBloc({required ProductRepository productRepository})
      : _productRepository = productRepository,
        super(const ProductFormState()) {
    on<ProductFormUpdateStep>(_onUpdateStep);
    on<ProductFormSaveStep>(_onSaveStep);
    on<ProductFormPhotoPicked>(
        (event, emit) => emit(state.copyWith(photoPath: event.path)));
    on<ProductFormSubmit>(_onSubmit);
    on<ProductFormLoadProduct>(_onLoadProduct);
    on<ProductFormStartEditing>(_onStartEditing);
    on<ProductFormReset>(_onReset);
  }

  void _onUpdateStep(ProductFormUpdateStep event, Emitter<ProductFormState> emit) {
    emit(state.copyWith(currentStep: event.step, error: null));
  }

  void _onSaveStep(ProductFormSaveStep event, Emitter<ProductFormState> emit) {
    final updatedData = Map<String, dynamic>.from(state.productData)..addAll(event.data);
    final nextStep = event.step + 1;
    emit(state.copyWith(
      productData: updatedData,
      currentStep: nextStep < ProductFormState.totalSteps ? nextStep : state.currentStep,
      error: null,
    ));
  }

  Future<void> _onSubmit(ProductFormSubmit event, Emitter<ProductFormState> emit) async {
    emit(state.copyWith(isSubmitting: true, error: null));
    try {
      final Product saved;
      if (state.isEditing) {
        saved = await _productRepository.updateProduct(
          event.storeId,
          state.editingProductId!,
          // Sales may have gone through since the form was opened, so stock
          // nobody corrected must not be written back.
          Map.of(state.productData)
            ..removeWhere((key, value) =>
                key == 'quantity' && value == state.originalQuantity),
        );
      } else {
        saved = await _productRepository.createProduct(event.storeId, state.productData);
      }
      emit(state.copyWith(
        isSubmitting: false,
        isSuccess: true,
        isPending: saved.isPending,
        isPhotoMissing: !await _sendPhoto(event.storeId, saved),
      ));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: mapErrorToAppMessage(e)));
    }
  }

  /// Whether there is nothing left to send. The product itself is saved by now,
  /// so a failure here must not look as if it were not.
  Future<bool> _sendPhoto(String storeId, Product product) async {
    final path = state.photoPath;
    if (path == null) return true;
    if (product.isPending) return false;
    try {
      await _productRepository.uploadPhoto(storeId, product.id, path);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Whether another product has this barcode, so that it can be said before
  /// the rest is typed. When that is not known, saving will tell.
  Future<bool> isBarcodeTaken(String storeId, String? barcode) async {
    if (barcode == null) return false;
    try {
      final found = await _productRepository
          .getProductByBarcode(storeId, barcode)
          .timeout(const Duration(seconds: 3));
      return found.id != state.editingProductId;
    } catch (_) {
      return false;
    }
  }

  Future<void> _onLoadProduct(ProductFormLoadProduct event, Emitter<ProductFormState> emit) async {
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final product = await _productRepository.getProduct(event.storeId, event.productId);
      emit(state.copyWith(
        isLoading: false,
        productData: _productToFormData(product),
        editingProductId: product.id,
        originalQuantity: product.quantity,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: mapErrorToAppMessage(e)));
    }
  }

  /// Seeds the form from an already-in-hand [Product] (see
  /// [ProductFormStartEditing]) — no network round trip, unlike
  /// [_onLoadProduct].
  void _onStartEditing(ProductFormStartEditing event, Emitter<ProductFormState> emit) {
    final product = event.product;
    emit(state.copyWith(
      currentStep: 0,
      productData: _productToFormData(product),
      editingProductId: product.id,
      originalQuantity: product.quantity,
      error: null,
    ));
  }

  Map<String, dynamic> _productToFormData(Product product) => <String, dynamic>{
        'name': product.name,
        'sku': product.sku,
        'barcode': product.barcode,
        'categoryId': product.categoryId,
        'description': product.description,
        'costPrice': product.costPrice,
        'sellPrice': product.sellPrice,
        'wholesalePrice': product.wholesalePrice,
        'quantity': product.quantity,
        'minQuantity': product.minQuantity,
        'unit': product.unit,
        'supplierId': product.supplierId,
        'imageUrl': product.imageUrl,
      };

  void _onReset(ProductFormReset event, Emitter<ProductFormState> emit) {
    emit(const ProductFormState());
  }
}
