/// Pure helper functions for immutable inventory updates.
library;

import '../models/item.dart';

class InventoryUtils {
  InventoryUtils._();

  static List<InventoryItem> addItem(
    List<InventoryItem> inventory,
    String itemId,
    int amount, {
    PillGrade? grade,
  }) {
    if (amount <= 0) return inventory;
    final list = List<InventoryItem>.from(inventory);
    final idx = list.indexWhere(
      (i) => i.itemId == itemId && i.grade == grade,
    );
    if (idx >= 0) {
      list[idx] = list[idx].copyWith(quantity: list[idx].quantity + amount);
    } else {
      list.add(InventoryItem(itemId: itemId, quantity: amount, grade: grade));
    }
    return list;
  }

  static List<InventoryItem> removeItem(
    List<InventoryItem> inventory,
    String itemId,
    int amount, {
    PillGrade? grade,
  }) {
    if (amount <= 0) return inventory;
    final list = List<InventoryItem>.from(inventory);
    var remaining = amount;

    for (var i = 0; i < list.length && remaining > 0; i++) {
      final entry = list[i];
      if (entry.itemId != itemId) continue;
      if (grade != null && entry.grade != grade) continue;
      if (entry.quantity <= remaining) {
        remaining -= entry.quantity;
        list.removeAt(i);
        i--;
      } else {
        list[i] = entry.copyWith(quantity: entry.quantity - remaining);
        remaining = 0;
      }
    }
    return list;
  }

  /// Removes 1 pill preferring the requested grade, or highest grade available if null.
  static ({List<InventoryItem> inventory, PillGrade? usedGrade}) consumeOnePill(
    List<InventoryItem> inventory,
    String itemId, {
    PillGrade? preferredGrade,
  }) {
    InventoryItem? chosen;
    for (final entry in inventory) {
      if (entry.itemId != itemId || entry.quantity <= 0) continue;
      if (preferredGrade != null && entry.grade == preferredGrade) {
        chosen = entry;
        break;
      }
      if (chosen == null) {
        chosen = entry;
      } else {
        final curRank = entry.grade?.index ?? 1;
        final bestRank = chosen.grade?.index ?? 1;
        if (curRank > bestRank) chosen = entry;
      }
    }
    if (chosen == null) {
      return (inventory: inventory, usedGrade: null);
    }
    return (
      inventory: removeItem(inventory, itemId, 1, grade: chosen.grade),
      usedGrade: chosen.grade ?? PillGrade.standard,
    );
  }
}
