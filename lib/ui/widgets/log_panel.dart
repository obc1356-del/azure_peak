/// Filterable Combat & Event Log widget usable both as a desktop sidebar and full mobile tab.
library;

import 'package:material_ui/material_ui.dart';

import '../../models/log_entry.dart';
import '../../theme/app_theme.dart';

class LogPanel extends StatefulWidget {
  const LogPanel({
    super.key,
    required this.entries,
    this.isSidebar = false,
  });

  final List<LogEntry> entries;
  final bool isSidebar;

  @override
  State<LogPanel> createState() => _LogPanelState();
}

class _LogPanelState extends State<LogPanel> {
  LogCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == null
        ? widget.entries
        : widget.entries.where((e) => e.category == _filter).toList();

    return Container(
      decoration: BoxDecoration(
        color: widget.isSidebar ? AppColors.bgSurface : AppColors.bgDeep,
        border: widget.isSidebar
            ? const Border(left: BorderSide(color: AppColors.border))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                const Icon(Icons.menu_book_outlined, size: 17, color: AppColors.gold),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Chronicle & Combat Log',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${filtered.length}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Row(
              children: [
                _chip('All', null),
                _chip('Combat', LogCategory.combat),
                _chip('Dao', LogCategory.cultivation),
                _chip('Break', LogCategory.breakthrough),
                _chip('Merid.', LogCategory.meridian),
                _chip('Alch.', LogCategory.alchemy),
                _chip('Loot', LogCategory.loot),
                _chip('World', LogCategory.world),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No entries match this filter yet.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(10),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 7),
                    itemBuilder: (_, index) => _LogRow(entry: filtered[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, LogCategory? cat) {
    final selected = _filter == cat;
    final color = cat == null ? AppColors.jade : AppTheme.logCategoryColor(cat);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _filter = cat),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.22) : AppColors.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? color : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.entry});

  final LogEntry entry;

  @override
  Widget build(BuildContext context) {
    final catColor = AppTheme.logCategoryColor(entry.category);
    final sevColor = AppTheme.logSeverityColor(entry.severity);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3.5, color: sevColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          entry.category.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w700,
                            color: catColor,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          entry.formattedDate,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: sevColor == AppColors.textSecondary
                            ? AppColors.textPrimary
                            : sevColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.message,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.32,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
