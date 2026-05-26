import 'dart:async';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';

class InMemorySettingsRepository implements SettingsRepository {
  AppSettings _settings = const AppSettings();
  final StreamController<AppSettings> _controller =
      StreamController<AppSettings>.broadcast();

  @override
  Stream<AppSettings> watch() async* {
    yield _settings;
    yield* _controller.stream;
  }

  @override
  Future<AppSettings> read() async => _settings;

  @override
  Future<void> update(AppSettings settings) async {
    _settings = settings;
    _controller.add(settings);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
