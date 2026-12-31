import 'dart:math';

import 'package:azure_peak/models/game_state.dart';
import 'package:azure_peak/services/storage_service.dart';
import 'package:azure_peak/systems/game_engine.dart';
import 'package:azure_peak/theme/app_theme.dart';
import 'package:azure_peak/ui/screens/game_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryStorage extends StorageService {
  final Map<String, GameState> _slots = {};

  @override
  Future<GameState> saveSlot(String slotId, GameState state) async {
    final stamped = state.copyWith(
      lastSavedIso: DateTime.now().toIso8601String(),
    );
    _slots[slotId] = stamped;
    return stamped;
  }

  @override
  Future<GameState?> loadSlot(String slotId) async => _slots[slotId];

  @override
  Future<void> deleteSlot(String slotId) async => _slots.remove(slotId);

  @override
  Future<GameState?> loadMostRecent() async => _slots['autosave'];

  @override
  Future<List<SaveSlotSummary>> listSlots() async => [
        for (final id in StorageService.allSlotIds)
          SaveSlotSummary(
            slotId: id,
            label: labelForSlot(id),
            exists: _slots.containsKey(id),
            name: _slots[id]?.name,
            realmTitle: _slots[id]?.realmStage.displayName,
            dateLabel: _slots[id]?.calendarDate,
            spiritStones: _slots[id]?.spiritStones,
            lastSavedIso: _slots[id]?.lastSavedIso,
          ),
      ];
}

void main() {
  testWidgets('Desktop 1280x800 layout starts cleanly and renders all core tabs',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: AzurePeakApp(
          storageService: _InMemoryStorage(),
          engine: GameEngine(rng: Random(5)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AZURE PEAK'), findsOneWidget);
    await tester.tap(find.text('Begin New Dao'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Begin Journey'));
    await tester.pumpAndSettle();

    // Persistent desktop log sidebar visible
    expect(find.text('Chronicle & Combat Log'), findsOneWidget);

    // Meditate and switch across tabs
    await tester.tap(find.text('Meditate 1d'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Meridians').first);
    await tester.pumpAndSettle();
    expect(find.text('Eight Extraordinary Vessels'), findsOneWidget);

    await tester.tap(find.text('Alchemy').first);
    await tester.pumpAndSettle();
    expect(find.text('Pill Formulas'), findsOneWidget);

    await tester.tap(find.text('Explore').first);
    await tester.pumpAndSettle();
    expect(find.text('Cultivation Regions'), findsOneWidget);

    await tester.tap(find.text('Saves').first);
    await tester.pumpAndSettle();
    expect(find.text('Jade Slips (Save / Load)'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Samsung Galaxy A17 portrait layout (1080x2340 @ 2.8x) renders without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.8;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: AzurePeakApp(
          storageService: _InMemoryStorage(),
          engine: GameEngine(rng: Random(11)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Begin New Dao'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Begin Journey'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Begin Journey'));
    await tester.pumpAndSettle();

    // Bottom NavigationBar tabs on A17 portrait
    await tester.tap(find.text('Meridians'));
    await tester.pumpAndSettle();
    expect(find.text('Eight Extraordinary Vessels'), findsOneWidget);

    await tester.tap(find.text('Alchemy'));
    await tester.pumpAndSettle();
    expect(find.text('Pill Formulas'), findsOneWidget);

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Seek Battle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seek Battle'));
    await tester.pumpAndSettle();
    expect(find.text('Spirit Strike (+Qi)'), findsOneWidget);

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.text('Chronicle & Combat Log'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
