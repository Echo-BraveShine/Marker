import 'resource_service.dart';
import 'resource_references.dart';

/// Storage stays deduplicated; the sidebar represents each Markdown occurrence.
List<ResourceItem> resourceOccurrences(
  ResourceInventory inventory,
  String text,
) {
  final references =
      inventory.references ?? parseResourceReferences(text).images;
  final counts = <String, int>{};
  for (final reference in references) {
    counts.update(reference.source, (n) => n + 1, ifAbsent: () => 1);
  }
  final seen = <String, int>{};
  final items = {for (final item in inventory.items) item.source: item};
  final rows = <ResourceItem>[];
  for (final reference in references) {
    final item = items[reference.source];
    if (item == null) continue;
    final ordinal = seen.update(
      reference.source,
      (n) => n + 1,
      ifAbsent: () => 1,
    );
    rows.add(
      ResourceItem(
        item.source,
        reference.alt,
        item.availability,
        path: item.path,
        size: item.size,
        managed: item.managed,
        referenceStart: reference.start,
        referenceEnd: reference.end,
        referenceTitle: reference.title,
        occurrence: ordinal,
        occurrences: counts[item.source]!,
      ),
    );
  }
  // Keep inventory-only entries supplied by callers, including unused resources.
  rows.addAll(
    inventory.items.where((item) => !counts.containsKey(item.source)),
  );
  return rows;
}
