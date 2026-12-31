/// Save/Load slots view with 3 manual Jade Slips, Autosave, and JSON Export/Import.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/game_state.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';
import 'stat_bar.dart';

class SaveLoadView extends StatefulWidget {
  const SaveLoadView({
    super.key,
    required this.storage,
    required this.currentState,
    required this.onLoadState,
    required this.onSaved,
  });

  final StorageService storage;
  final GameState? currentState;
  final void Function(GameState state, String label) onLoadState;
  final void Function(GameState updated, String label) onSaved;

  @override
  State<SaveLoadView> createState() => _SaveLoadViewState();
}

class _SaveLoadViewState extends State<SaveLoadView> {
  List<SaveSlotSummary> _slots = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await widget.storage.listSlots();
    if (!mounted) return;
    setState(() {
      _slots = list;
      _loading = false;
    });
  }

  Future<void> _saveTo(String slotId) async {
    final state = widget.currentState;
    if (state == null) return;
    final saved = await widget.storage.saveSlot(slotId, state);
    widget.onSaved(saved, widget.storage.labelForSlot(slotId));
    await _refresh();
  }

  Future<void> _loadFrom(String slotId) async {
    final loaded = await widget.storage.loadSlot(slotId);
    if (!mounted) return;
    if (loaded == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save slot is empty or corrupted.')),
      );
      return;
    }
    widget.onLoadState(loaded, widget.storage.labelForSlot(slotId));
  }

  Future<void> _deleteSlot(String slotId) async {
    await widget.storage.deleteSlot(slotId);
    await _refresh();
  }

  Future<void> _exportJson() async {
    final state = widget.currentState;
    if (state == null) return;
    final json = widget.storage.encodeSaveJson(state);
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Save JSON copied to clipboard.')),
    );
  }

  Future<void> _importJsonDialog() async {
    final controller = TextEditingController();
    final imported = await showDialog<GameState>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Save JSON'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste exported Azure Peak save JSON here...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              try {
                final parsed =
                    widget.storage.decodeSaveJson(controller.text.trim());
                if (parsed == null) throw const FormatException('Invalid save');
                Navigator.pop(ctx, parsed);
              } catch (_) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Could not parse save JSON.')),
                );
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (imported != null) {
      widget.onLoadState(imported, 'Imported JSON');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Jade Slips (Save / Load)',
            subtitle: 'Stored locally as atomic JSON files — works offline on Desktop & Samsung A17',
          ),
          const SizedBox(height: 12),
          for (final slot in _slots) ...[
            _slotCard(slot),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Portable Backup',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Copy your current cultivation save to clipboard or paste a backup JSON to transfer between Linux desktop and your Samsung A17.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed:
                            widget.currentState != null ? _exportJson : null,
                        icon: const Icon(Icons.copy_outlined, size: 17),
                        label: const Text('Copy Save JSON'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _importJsonDialog,
                        icon: const Icon(Icons.paste_outlined, size: 17),
                        label: const Text('Import JSON'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slotCard(SaveSlotSummary slot) {
    final isAutosave = slot.slotId == 'autosave';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isAutosave ? Icons.sync_outlined : Icons.bookmark_outline,
                  color: slot.isCorrupted ? AppColors.cinnabar : AppColors.gold,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    slot.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (slot.exists && !slot.isCorrupted)
                  TagChip(
                    label: '${slot.spiritStones ?? 0} Stones',
                    color: AppColors.gold,
                    dense: true,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (!slot.exists)
              const Text(
                'Empty Jade Slip',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              )
            else if (slot.isCorrupted)
              const Text(
                'Corrupted save file detected.',
                style: TextStyle(color: AppColors.cinnabar, fontSize: 12.5),
              )
            else ...[
              Text(
                '${slot.name}  ·  ${slot.realmTitle}',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${slot.dateLabel}  ·  Saved ${_formatIso(slot.lastSavedIso)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.currentState != null && !isAutosave)
                  FilledButton.icon(
                    onPressed: () => _saveTo(slot.slotId),
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: Text(slot.exists ? 'Overwrite' : 'Save Here'),
                  ),
                if (slot.exists && !slot.isCorrupted)
                  OutlinedButton.icon(
                    onPressed: () => _loadFrom(slot.slotId),
                    icon: const Icon(Icons.folder_open_outlined, size: 17),
                    label: const Text('Load'),
                  ),
                if (slot.exists)
                  TextButton.icon(
                    onPressed: () => _deleteSlot(slot.slotId),
                    icon: const Icon(Icons.delete_outline,
                        size: 17, color: AppColors.cinnabar),
                    label: const Text(
                      'Delete',
                      style: TextStyle(color: AppColors.cinnabar),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatIso(String? iso) {
    if (iso == null || iso.isEmpty) return 'recently';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $hh:$mm';
  }
}
