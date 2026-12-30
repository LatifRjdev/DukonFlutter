import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();
  @override
  List<Object?> get props => [];
}

class SettingsProfileRequested extends SettingsEvent {}

/// A photo of the person was chosen; [path] is the file on the phone.
class SettingsPhotoPicked extends SettingsEvent {
  final String path;
  const SettingsPhotoPicked(this.path);
  @override
  List<Object?> get props => [path];
}

class SettingsProfileUpdated extends SettingsEvent {
  final String? name;
  const SettingsProfileUpdated({this.name});
  @override
  List<Object?> get props => [name];
}

class SettingsPasswordChanged extends SettingsEvent {
  final String currentPassword;
  final String newPassword;
  const SettingsPasswordChanged({required this.currentPassword, required this.newPassword});
  @override
  List<Object?> get props => [currentPassword, newPassword];
}

class SettingsThemeChanged extends SettingsEvent {
  final ThemeMode themeMode;
  const SettingsThemeChanged(this.themeMode);

  @override
  List<Object?> get props => [themeMode];
}
