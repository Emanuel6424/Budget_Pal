import 'package:flutter/material.dart';
import '../models/income_source.dart';
import '../util/https_methods.dart';

class IncomeSourceProvider extends ChangeNotifier {
  final HttpsMethods _http;

  IncomeSourceProvider({HttpsMethods? http}) : _http = http ?? HttpsMethods();

  List<IncomeSource> _sources = [];
  bool _isLoading = false;
  String? _loadError;
  String? _actionError;

  List<IncomeSource> get sources => _sources;
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  String? get actionError => _actionError;

  String? nameFor(int? id) {
    if (id == null) return null;
    for (final source in _sources) {
      if (source.id == id) return source.name;
    }
    return null;
  }

  Future<void> load(int userId) async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      _sources = await _http.getIncomeSources(userId);
    } catch (e) {
      _loadError = 'Could not load income sources.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Returns the created source, or null on failure ([actionError] is set).
  Future<IncomeSource?> add(int userId, String name) async {
    _actionError = null;
    try {
      final created = await _http.createIncomeSource(userId, name.trim());
      _sources = _sorted([..._sources, created]);
      notifyListeners();
      return created;
    } catch (e) {
      _actionError = _messageFor(e);
      notifyListeners();
      return null;
    }
  }

  /// Returns true on success.
  Future<bool> rename(int userId, int id, String name) async {
    _actionError = null;
    try {
      final updated = await _http.renameIncomeSource(userId, id, name.trim());
      _sources = _sorted([
        for (final s in _sources) s.id == id ? updated : s,
      ]);
      notifyListeners();
      return true;
    } catch (e) {
      _actionError = _messageFor(e);
      notifyListeners();
      return false;
    }
  }

  /// Returns true on success.
  Future<bool> remove(int userId, int id) async {
    _actionError = null;
    try {
      await _http.deleteIncomeSource(userId, id);
      _sources = _sources.where((s) => s.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _actionError = _messageFor(e);
      notifyListeners();
      return false;
    }
  }

  void clearActionError() {
    _actionError = null;
  }

  void clear() {
    _sources = [];
    _loadError = null;
    _actionError = null;
    notifyListeners();
  }

  List<IncomeSource> _sorted(List<IncomeSource> list) {
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  String _messageFor(Object e) {
    if (e is HttpStatusException) {
      switch (e.statusCode) {
        case 400:
          return "Name can't be blank or over 255 characters.";
        case 404:
          return 'That source no longer exists. Pull to refresh.';
        case 409:
          return 'You already have a source with that name.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
