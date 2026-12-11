import 'package:equatable/equatable.dart';

class SettingsState extends Equatable {
  const SettingsState({this.baseUrl = ''});

  final String baseUrl;

  bool get isConfigured => baseUrl.isNotEmpty;

  @override
  List<Object?> get props => [baseUrl];
}
