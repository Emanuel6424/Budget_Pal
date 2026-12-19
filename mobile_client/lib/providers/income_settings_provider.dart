import 'package:flutter/material.dart';
import '../models/income_settings.dart';
import '../util/https_methods.dart';

class IncomeSettingsProvider extends ChangeNotifier {
  final HttpsMethods _http;

  IncomeSettingsProvider({HttpsMethods? http}) : _http = http ?? HttpsMethods();

  IncomeSettings? _settings;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadError;
  String? _saveError;

  // null settings with no loadError and not loading == not set yet (404)
  IncomeSettings? get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get loadError => _loadError;
  String? get saveError => _saveError;

  Future<void> load(int userId) async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      _settings = await _http.getIncomeSettings(userId);
    } catch (e) {
      _loadError = 'Could not load income settings.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Returns true on success. On failure, [saveError] is set and old settings kept.
  Future<bool> save(
    int userId,
    double annualGross,
    double monthlyTakeHome,
  ) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();
    var ok = false;
    try {
      _settings = await _http.saveIncomeSettings(
        userId,
        annualGross,
        monthlyTakeHome,
      );
      ok = true;
    } catch (e) {
      _saveError = 'Could not save income settings.';
    }
    _isSaving = false;
    notifyListeners();
    return ok;
  }

  void clear() {
    _settings = null;
    _loadError = null;
    _saveError = null;
    notifyListeners();
  }
}
