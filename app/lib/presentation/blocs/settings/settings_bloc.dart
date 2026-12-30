import 'package:dio/dio.dart' show DioException, FormData, MultipartFile, Options;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../domain/entities/user.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final DioClient _dioClient;

  /// The profile kept on the phone. Without it Settings cannot open offline,
  /// and neither can the screen that shows what is waiting to be sent.
  final Future<User?> Function()? _savedUser;

  SettingsBloc({
    required DioClient dioClient,
    Future<User?> Function()? savedUser,
  })  : _dioClient = dioClient,
        _savedUser = savedUser,
        super(SettingsInitial()) {
    on<SettingsPhotoPicked>(_onPhotoPicked);
    on<SettingsProfileRequested>(_onProfileRequested);
    on<SettingsProfileUpdated>(_onProfileUpdated);
    on<SettingsPasswordChanged>(_onPasswordChanged);
    on<SettingsThemeChanged>((event, emit) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('theme_mode', event.themeMode.index);
      if (state is SettingsLoaded) {
        emit((state as SettingsLoaded).copyWith(themeMode: event.themeMode));
      }
    });
  }

  Future<void> _onProfileRequested(SettingsProfileRequested event, Emitter<SettingsState> emit) async {
    emit(SettingsLoading());
    try {
      final user = await _loadUser();
      emit(SettingsLoaded(user, themeMode: await _savedTheme()));
    } catch (e) {
      emit(SettingsError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onPhotoPicked(SettingsPhotoPicked event, Emitter<SettingsState> emit) async {
    final before = state;
    if (before is! SettingsLoaded) return;
    try {
      final response = await _dioClient.post(
        ApiEndpoints.userMePhoto,
        data: FormData.fromMap({'file': await MultipartFile.fromFile(event.path)}),
        options: Options(contentType: 'multipart/form-data'),
      );
      final avatar = (response.data as Map<String, dynamic>)['avatar'] as String?;
      emit(before.copyWith(user: before.user.withAvatar(avatar)));
    } catch (e) {
      emit(SettingsError(mapErrorToAppMessage(e)));
      emit(before);
    }
  }

  Future<ThemeMode> _savedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    return ThemeMode.values[prefs.getInt('theme_mode') ?? ThemeMode.system.index];
  }

  Future<User> _loadUser() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.userMe);
      return _mapUser(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final saved = e.response == null ? await _savedUser?.call() : null;
      if (saved == null) rethrow;
      return saved;
    }
  }

  Future<void> _onProfileUpdated(SettingsProfileUpdated event, Emitter<SettingsState> emit) async {
    emit(SettingsLoading());
    try {
      final response = await _dioClient.put(
        ApiEndpoints.userMe,
        data: {
          if (event.name != null) 'name': event.name,
        },
      );
      final data = response.data as Map<String, dynamic>;
      emit(const SettingsActionSuccess(AppMessage.profileUpdated));
      emit(SettingsLoaded(_mapUser(data), themeMode: await _savedTheme()));
    } catch (e) {
      emit(SettingsError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onPasswordChanged(SettingsPasswordChanged event, Emitter<SettingsState> emit) async {
    emit(SettingsLoading());
    try {
      await _dioClient.put(
        ApiEndpoints.changePassword,
        data: {
          'currentPassword': event.currentPassword,
          'newPassword': event.newPassword,
        },
      );
      emit(const SettingsActionSuccess(AppMessage.passwordChanged));
    } catch (e) {
      emit(SettingsError(mapErrorToAppMessage(e)));
    }
  }

  User _mapUser(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      phone: json['phone'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
      emailVerified: json['emailVerifiedAt'] != null,
      avatar: json['avatar'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String).toLocal()
          : DateTime.now(),
    );
  }
}
