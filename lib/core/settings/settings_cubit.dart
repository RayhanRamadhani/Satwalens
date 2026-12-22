import 'package:flutter_bloc/flutter_bloc.dart';

import '../network/api_client.dart';
import 'settings_repository.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(
    this._repository,
    this._api, {
    this.onChanged,
  }) : super(SettingsState(baseUrl: _repository.baseUrl));

  final SettingsRepository _repository;
  final ApiClient _api;

  /// Dipanggil setelah pengaturan berubah (mis. untuk membersihkan cache).
  final Future<void> Function()? onChanged;

  Future<void> save(String rawDomain) async {
    final domain = SettingsRepository.normalizeDomain(rawDomain);
    await _repository.save(baseUrl: domain);
    emit(SettingsState(baseUrl: domain));
    await onChanged?.call();
  }

  Future<void> reset() async {
    await _repository.clear();
    emit(SettingsState(baseUrl: _repository.baseUrl));
    await onChanged?.call();
  }

  Future<ConnectionTestResult> testConnection(String rawDomain) async {
    final domain = SettingsRepository.normalizeDomain(rawDomain);
    return _api.testConnection(baseUrl: domain);
  }
}
