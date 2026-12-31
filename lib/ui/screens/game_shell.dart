/// Main adaptive application shell managing state, autosave, navigation, and modals.
library;

import 'package:material_ui/material_ui.dart';

import '../../models/game_state.dart';
import '../../models/log_entry.dart';
import '../../services/storage_service.dart';
import '../../systems/game_engine.dart';
import '../../theme/app_theme.dart';
import '../widgets/alchemy_panel.dart';
import '../widgets/breakthrough_dialog.dart';
import '../widgets/combat_arena.dart';
import '../widgets/hud_header.dart';
import '../widgets/log_panel.dart';
import '../widgets/sandbox_dialog.dart';
import '../widgets/save_load_sheet.dart';
import 'character_view.dart';
import 'cultivate_view.dart';
import 'explore_view.dart';
import 'meridians_view.dart';
import 'title_screen.dart';

enum _GameTab { cultivate, meridians, alchemy, explore, character, log, saves }

class AzurePeakApp extends StatefulWidget {
  const AzurePeakApp({
    super.key,
    this.storageService,
    this.engine,
  });

  final StorageService? storageService;
  final GameEngine? engine;

  @override
  State<AzurePeakApp> createState() => _AzurePeakAppState();
}

class _AzurePeakAppState extends State<AzurePeakApp> {
  late final StorageService _storage = widget.storageService ?? StorageService();
  late final GameEngine _engine = widget.engine ?? GameEngine();

  GameState? _latestSave;
  GameState? _state;
  bool _booting = true;
  bool _showTitleSaves = false;
  _GameTab _tab = _GameTab.cultivate;
  int _actionsSinceAutosave = 0;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final latest = await _storage.loadMostRecent();
    if (!mounted) return;
    setState(() {
      _latestSave = latest;
      _booting = false;
    });
  }

  void _apply(GameState next, {bool forceAutosave = false}) {
    setState(() => _state = next);
    _actionsSinceAutosave++;
    if (forceAutosave || _actionsSinceAutosave >= 3 || next.ending != GameEnding.none) {
      _actionsSinceAutosave = 0;
      _storage.saveSlot('autosave', next).then((saved) {
        if (mounted) _latestSave = saved;
      }).catchError((_) {});
    }
  }

  Future<void> _quickSave() async {
    final s = _state;
    if (s == null) return;
    final saved = await _storage.saveSlot('slot_1', s);
    final updated = saved.addLog(
      LogCategory.system,
      'Saved to Jade Slip I',
      'Progress safely inscribed locally.',
      severity: LogSeverity.info,
    );
    await _storage.saveSlot('slot_1', updated);
    if (!mounted) return;
    setState(() {
      _state = updated;
      _latestSave = updated;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Saved to Jade Slip I.'),
        duration: Duration(milliseconds: 1400),
      ),
    );
  }

  void _startNew(String name, OriginBackground origin) {
    final created = _engine.newGame(name: name, origin: origin);
    setState(() {
      _state = created;
      _showTitleSaves = false;
      _tab = _GameTab.cultivate;
      _actionsSinceAutosave = 0;
    });
    _storage.saveSlot('autosave', created).then((saved) {
      if (mounted) _latestSave = saved;
    }).catchError((_) {});
  }

  void _continueLatest() {
    if (_latestSave == null) return;
    setState(() {
      _state = _latestSave;
      _showTitleSaves = false;
      _tab = _GameTab.cultivate;
    });
  }

  Future<void> _openBreakthroughDialog() async {
    final current = _state;
    if (current == null) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BreakthroughDialog(
        state: current,
        onAttempt: (pillId, grade) {
          final outcome = _engine.attemptBreakthrough(
            current,
            pillId: pillId,
            pillGrade: grade,
          );
          _apply(outcome.state, forceAutosave: true);
          return outcome;
        },
      ),
    );
  }

  Future<void> _openSandboxDialog() async {
    if (_state == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final current = _state!;
          void run(GameState Function(GameState s) action) {
            final updated = action(current);
            _apply(updated, forceAutosave: true);
            setDialogState(() {});
          }

          return SandboxDialog(
            state: current,
            onToggleSandbox: () => run(_engine.toggleSandboxMode),
            onAddStones: (n) => run((s) => _engine.sandboxAddStones(s, n)),
            onRestoreVitals: () => run(_engine.sandboxRestoreVitals),
            onFillCultivation: () => run(_engine.sandboxFillCultivation),
            onPurgeDebuffs: () => run(_engine.sandboxPurgeDebuffs),
            onInstantBreakthrough: () => run(_engine.sandboxInstantBreakthrough),
            onSetRealm: (idx) =>
                run((s) => _engine.sandboxSetRealmStage(s, idx)),
            onHarmonizeMeridians: () => run(_engine.sandboxHarmonizeMeridians),
            onGrantItems: () => run(_engine.sandboxGrantAllItems),
            onUnlockTechniques: () => run(_engine.sandboxUnlockAllTechniques),
            onWinBattle: () => run(_engine.sandboxWinBattle),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_booting) {
      return const Scaffold(
        backgroundColor: AppColors.bgDeep,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.jade),
        ),
      );
    }

    if (_state == null) {
      if (_showTitleSaves) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Load Jade Slip'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() => _showTitleSaves = false),
            ),
          ),
          body: SafeArea(
            child: SaveLoadView(
              storage: _storage,
              currentState: null,
              onLoadState: (loaded, _) {
                setState(() {
                  _state = loaded;
                  _latestSave = loaded;
                  _showTitleSaves = false;
                  _tab = _GameTab.cultivate;
                });
              },
              onSaved: (_, _) {},
            ),
          ),
        );
      }
      return TitleScreen(
        latestSave: _latestSave,
        onContinue: _continueLatest,
        onStartNew: _startNew,
        onOpenLoad: () => setState(() => _showTitleSaves = true),
      );
    }

    final state = _state!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final isDesktop = w >= 960;
        final isMedium = w >= 680 && w < 960;

        if (isDesktop) {
          return _buildDesktopShell(state);
        }
        if (isMedium) {
          return _buildMediumShell(state);
        }
        return _buildMobileShell(state);
      },
    );
  }

  Widget _buildDesktopShell(GameState state) {
    final railTabs = const [
      _GameTab.cultivate,
      _GameTab.meridians,
      _GameTab.alchemy,
      _GameTab.explore,
      _GameTab.character,
      _GameTab.saves,
    ];
    final currentIdx = railTabs.indexOf(_tab);
    final selectedIdx = currentIdx < 0 ? 0 : currentIdx;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            HudHeader(
              state: state,
              compact: false,
              onQuickSave: _quickSave,
            ),
            Expanded(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: selectedIdx,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (i) =>
                        setState(() => _tab = railTabs[i]),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.self_improvement_outlined),
                        selectedIcon: Icon(Icons.self_improvement),
                        label: Text('Dao'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.hub_outlined),
                        selectedIcon: Icon(Icons.hub),
                        label: Text('Meridians'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.local_fire_department_outlined),
                        selectedIcon: Icon(Icons.local_fire_department),
                        label: Text('Alchemy'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.explore_outlined),
                        selectedIcon: Icon(Icons.explore),
                        label: Text('Explore'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: Text('Profile'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.bookmark_border),
                        selectedIcon: Icon(Icons.bookmark),
                        label: Text('Saves'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: _buildMainContent(state)),
                  SizedBox(
                    width: 330,
                    child: LogPanel(entries: state.logs, isSidebar: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediumShell(GameState state) {
    final railTabs = _GameTab.values;
    final idx = railTabs.indexOf(_tab);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            HudHeader(
              state: state,
              compact: false,
              onQuickSave: _quickSave,
            ),
            Expanded(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: idx < 0 ? 0 : idx,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (i) =>
                        setState(() => _tab = railTabs[i]),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.self_improvement_outlined),
                        label: Text('Dao'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.hub_outlined),
                        label: Text('Merid.'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.local_fire_department_outlined),
                        label: Text('Alch.'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.explore_outlined),
                        label: Text('Explore'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.person_outline),
                        label: Text('Profile'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        label: Text('Log'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.bookmark_border),
                        label: Text('Saves'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: _buildMainContent(state)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Portrait-first layout tuned for Samsung Galaxy A17 (6.7" 1080×2340 FHD+ 20:9).
  Widget _buildMobileShell(GameState state) {
    final bottomTabs = const [
      _GameTab.cultivate,
      _GameTab.meridians,
      _GameTab.alchemy,
      _GameTab.explore,
      _GameTab.log,
    ];
    final navIdx = bottomTabs.indexOf(_tab);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            HudHeader(
              state: state,
              compact: true,
              onQuickSave: _quickSave,
            ),
            // Compact Profile / Saves utility strip for easy one-handed thumb access
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: const BoxDecoration(
                color: AppColors.bgSurface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      state.activeCombat != null
                          ? '⚔ Battle · Turn ${state.activeCombat!.turn}'
                          : 'Power ${state.combatPower} · Vessels ${state.openMeridianCount}/8',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: state.activeCombat != null
                            ? AppColors.cinnabar
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _miniTopAction(
                    'Profile',
                    Icons.person_outline,
                    _tab == _GameTab.character,
                    () => setState(() => _tab = _GameTab.character),
                  ),
                  const SizedBox(width: 8),
                  _miniTopAction(
                    'Saves',
                    Icons.bookmark_border,
                    _tab == _GameTab.saves,
                    () => setState(() => _tab = _GameTab.saves),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildMainContent(state)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navIdx < 0 ? 0 : navIdx,
        onDestinationSelected: (i) => setState(() => _tab = bottomTabs[i]),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.self_improvement_outlined),
            selectedIcon: Icon(Icons.self_improvement),
            label: 'Dao',
          ),
          const NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub),
            label: 'Meridians',
          ),
          const NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department),
            label: 'Alchemy',
          ),
          NavigationDestination(
            icon: Icon(
              state.activeCombat != null
                  ? Icons.sports_kabaddi
                  : Icons.explore_outlined,
              color: state.activeCombat != null ? AppColors.cinnabar : null,
            ),
            label: state.activeCombat != null ? 'Battle' : 'Explore',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Log',
          ),
        ],
      ),
    );
  }

  Widget _miniTopAction(
    String label,
    IconData icon,
    bool active,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.jadeSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? AppColors.jade : AppColors.textSecondary,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.jade : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(GameState state) {
    // Allow viewing Log/Saves even during combat; otherwise keep CombatArena front & center!
    if (state.activeCombat != null &&
        _tab != _GameTab.log &&
        _tab != _GameTab.saves) {
      return CombatArena(
        state: state,
        onSetStance: (s) => _apply(_engine.setCombatStance(state, s)),
        onBasicStrike: () => _apply(_engine.basicStrike(state)),
        onUseTechnique: (id) => _apply(_engine.useTechnique(state, id)),
        onDefend: () => _apply(_engine.defendAndBreathe(state)),
        onUsePill: (id, grade) =>
            _apply(_engine.useCombatPill(state, id, preferredGrade: grade)),
        onFlee: () => _apply(_engine.attemptFlee(state)),
        onSandboxWin: () => _apply(_engine.sandboxWinBattle(state)),
      );
    }

    return switch (_tab) {
      _GameTab.cultivate => CultivateView(
          state: state,
          onMeditate: (d) => _apply(_engine.meditate(state, d)),
          onOpenBreakthrough: _openBreakthroughDialog,
          onCleanse: () => _apply(_engine.cleanseMeridians(state)),
          onGoMeridians: () => setState(() => _tab = _GameTab.meridians),
          onGoAlchemy: () => setState(() => _tab = _GameTab.alchemy),
          onGoExplore: () => setState(() => _tab = _GameTab.explore),
          onNewGame: () => setState(() => _state = null),
        ),
      _GameTab.meridians => MeridiansView(
          state: state,
          onUnblock: (id) => _apply(_engine.unblockMeridian(state, id)),
          onCirculate: (id) => _apply(_engine.circulateMeridian(state, id)),
          onCleanse: () => _apply(_engine.cleanseMeridians(state)),
        ),
      _GameTab.alchemy => AlchemyPanel(
          state: state,
          onRefine: (recipeId, flame, cat) => _apply(
            _engine.refinePill(
              state,
              recipeId,
              flameMode: flame,
              catalystHerbId: cat,
            ),
          ),
          onConsumePill: (itemId, grade) =>
              _apply(_engine.consumePill(state, itemId, preferredGrade: grade)),
        ),
      _GameTab.explore => ExploreView(
          state: state,
          onTravel: (id) => _apply(_engine.travelTo(state, id)),
          onForage: () => _apply(_engine.forageHerbs(state)),
          onSeekBattle: (boss) => _apply(_engine.seekBattle(state, boss: boss)),
          onWander: () => _apply(_engine.wander(state)),
          onResolveEncounter: (c) =>
              _apply(_engine.resolveEncounterChoice(state, c)),
          onBuyItem: (id) => _apply(_engine.buyItem(state, id)),
          onLearnTechnique: (id) => _apply(_engine.learnTechnique(state, id)),
        ),
      _GameTab.character => CharacterView(
          state: state,
          onToggleEquipTechnique: (id) =>
              _apply(_engine.toggleEquipTechnique(state, id)),
          onSellItem: (id, grade) =>
              _apply(_engine.sellItem(state, id, grade: grade)),
          onReturnTitle: () => setState(() => _state = null),
          onOpenSandbox: _openSandboxDialog,
        ),
      _GameTab.log => LogPanel(entries: state.logs),
      _GameTab.saves => SaveLoadView(
          storage: _storage,
          currentState: state,
          onLoadState: (loaded, label) {
            final stamped = loaded.addLog(
              LogCategory.system,
              'Loaded $label',
              'Restored cultivation chronicle.',
              severity: LogSeverity.info,
            );
            setState(() {
              _state = stamped;
              _latestSave = stamped;
              _tab = _GameTab.cultivate;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Loaded $label.')),
            );
          },
          onSaved: (updated, label) {
            setState(() {
              _state = updated;
              _latestSave = updated;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Saved to $label.')),
            );
          },
        ),
    };
  }
}
