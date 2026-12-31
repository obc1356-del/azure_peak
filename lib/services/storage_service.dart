/// Dependency-free atomic JSON save/load storage for Linux desktop & Android (Samsung A17).
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../models/game_state.dart';

class SaveSlotSummary {
  const SaveSlotSummary({
    required this.slotId,
    required this.label,
    required this.exists,
    this.name,
    this.realmTitle,
    this.dateLabel,
    this.spiritStones,
    this.lastSavedIso,
    this.isCorrupted = false,
  });

  final String slotId;
  final String label;
  final bool exists;
  final String? name;
  final String? realmTitle;
  final String? dateLabel;
  final int? spiritStones;
  final String? lastSavedIso;
  final bool isCorrupted;
}

class StorageService {
  StorageService({this.overrideDirectoryPath});

  static const _channel = MethodChannel('com.azurepeak.cultivation/storage');
  static const List<String> allSlotIds = ['autosave', 'slot_1', 'slot_2', 'slot_3'];

  final String? overrideDirectoryPath;
  Directory? _resolvedDir;

  Future<Directory> _getSavesDirectory() async {
    if (_resolvedDir != null) return _resolvedDir!;
    if (overrideDirectoryPath != null) {
      final dir = Directory(overrideDirectoryPath!);
      if (!await dir.exists()) await dir.create(recursive: true);
      _resolvedDir = dir;
      return dir;
    }

    String basePath;
    if (Platform.isAndroid) {
      try {
        final path = await _channel.invokeMethod<String>('getFilesDir');
        basePath = (path != null && path.isNotEmpty)
            ? '$path/saves'
            : '${Directory.systemTemp.path}/azure_peak_saves';
      } catch (_) {
        basePath = '${Directory.systemTemp.path}/azure_peak_saves';
      }
    } else if (Platform.isLinux) {
      final xdg = Platform.environment['XDG_DATA_HOME'];
      final home = Platform.environment['HOME'];
      if (xdg != null && xdg.isNotEmpty) {
        basePath = '$xdg/azure_peak_cultivation/saves';
      } else if (home != null && home.isNotEmpty) {
        basePath = '$home/.local/share/azure_peak_cultivation/saves';
      } else {
        basePath = '${Directory.systemTemp.path}/azure_peak_saves';
      }
    } else {
      basePath = '${Directory.systemTemp.path}/azure_peak_saves';
    }

    final dir = Directory(basePath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _resolvedDir = dir;
    return dir;
  }

  Future<File> _slotFile(String slotId) async {
    final dir = await _getSavesDirectory();
    return File('${dir.path}/$slotId.json');
  }

  String labelForSlot(String slotId) => switch (slotId) {
        'autosave' => 'Autosave',
        'slot_1' => 'Jade Slip I',
        'slot_2' => 'Jade Slip II',
        'slot_3' => 'Jade Slip III',
        _ => slotId,
      };

  /// Atomically writes JSON save file (write `.tmp`, then rename).
  Future<GameState> saveSlot(String slotId, GameState state) async {
    final stamped = state.copyWith(
      lastSavedIso: DateTime.now().toIso8601String(),
    );
    final file = await _slotFile(slotId);
    final tmp = File('${file.path}.tmp');
    final encoded = const JsonEncoder.withIndent('  ').convert(stamped.toJson());
    await tmp.writeAsString(encoded, flush: true);
    if (await file.exists()) {
      await file.delete();
    }
    await tmp.rename(file.path);
    return stamped;
  }

  Future<GameState?> loadSlot(String slotId) async {
    final file = await _slotFile(slotId);
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
    return decodeSaveJson(raw);
  }

  Future<void> deleteSlot(String slotId) async {
    final file = await _slotFile(slotId);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<List<SaveSlotSummary>> listSlots() async {
    final summaries = <SaveSlotSummary>[];
    for (final slotId in allSlotIds) {
      final file = await _slotFile(slotId);
      if (!await file.exists()) {
        summaries.add(
          SaveSlotSummary(
            slotId: slotId,
            label: labelForSlot(slotId),
            exists: false,
          ),
        );
        continue;
      }
      try {
        final raw = await file.readAsString();
        final parsed = decodeSaveJson(raw);
        if (parsed == null) {
          summaries.add(
            SaveSlotSummary(
              slotId: slotId,
              label: labelForSlot(slotId),
              exists: true,
              isCorrupted: true,
            ),
          );
        } else {
          summaries.add(
            SaveSlotSummary(
              slotId: slotId,
              label: labelForSlot(slotId),
              exists: true,
              name: parsed.name,
              realmTitle: parsed.realmStage.displayName,
              dateLabel: parsed.calendarDate,
              spiritStones: parsed.spiritStones,
              lastSavedIso: parsed.lastSavedIso,
            ),
          );
        }
      } catch (_) {
        summaries.add(
          SaveSlotSummary(
            slotId: slotId,
            label: labelForSlot(slotId),
            exists: true,
            isCorrupted: true,
          ),
        );
      }
    }
    return summaries;
  }

  Future<GameState?> loadMostRecent() async {
    GameState? latest;
    for (final slotId in allSlotIds) {
      try {
        final loaded = await loadSlot(slotId);
        if (loaded == null) continue;
        if (latest == null) {
          latest = loaded;
        } else if (loaded.lastSavedIso.compareTo(latest.lastSavedIso) > 0) {
          latest = loaded;
        }
      } catch (_) {
        // Skip corrupt slots silently so app always boots cleanly.
      }
    }
    return latest;
  }

  String encodeSaveJson(GameState state) =>
      jsonEncode(state.copyWith(lastSavedIso: DateTime.now().toIso8601String()).toJson());

  GameState? decodeSaveJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    if (!decoded.containsKey('realmIndex') && !decoded.containsKey('name')) {
      return null;
    }
    return GameState.fromJson(decoded);
  }
}
