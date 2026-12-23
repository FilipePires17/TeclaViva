import '../../../core/database/app_database.dart';

abstract interface class GamificationStorage {
  Future<Map<String, dynamic>?> loadSnapshot();
  Future<void> saveSnapshot(Map<String, dynamic> data);
  Future<void> clearSnapshot();
}

class InMemoryGamificationStorage implements GamificationStorage {
  Map<String, dynamic>? _snapshot;

  @override
  Future<Map<String, dynamic>?> loadSnapshot() async {
    return _snapshot == null ? null : Map<String, dynamic>.from(_snapshot!);
  }

  @override
  Future<void> saveSnapshot(Map<String, dynamic> data) async {
    _snapshot = Map<String, dynamic>.from(data);
  }

  @override
  Future<void> clearSnapshot() async {
    _snapshot = null;
  }
}

class DriftGamificationStorage implements GamificationStorage {
  DriftGamificationStorage(this._database, {this.storageKey = _defaultKey});

  static const String _defaultKey = 'gamification_v1';

  final AppDatabase _database;
  final String storageKey;

  @override
  Future<Map<String, dynamic>?> loadSnapshot() {
    return _database.readStateJson(storageKey);
  }

  @override
  Future<void> saveSnapshot(Map<String, dynamic> data) {
    return _database.writeStateJson(storageKey, data);
  }

  @override
  Future<void> clearSnapshot() {
    return _database.deleteState(storageKey);
  }
}
