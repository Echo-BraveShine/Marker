import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/resources/resource_references.dart';
import 'package:marker/src/resources/resource_occurrences.dart';
import 'package:marker/src/resources/image_presentation.dart';

void main() {
  test('one physical asset expands to individually addressable image uses', () {
    const source =
        '![One](same.png "[marker-width=320]")\n\n![Two](same.png "[marker-width=640]")';
    const inventory = ResourceInventory([
      ResourceItem('same.png', 'One', ResourceAvailability.local, size: 100),
    ], []);
    final rows = resourceOccurrences(inventory, source);
    expect(rows.length, 2);
    expect(inventory.totalBytes, 100);
    expect(rows.map((r) => r.occurrence), [1, 2]);
    expect(rows.map((r) => r.occurrences), [2, 2]);
    expect(rows[0].occurrenceKey, isNot(rows[1].occurrenceKey));
    expect(rows[1].referenceStart, source.indexOf('![Two]'));
    expect(rows.map((r) => imageDisplayWidth(r.referenceTitle)), [320, 640]);
    final changed = parseResourceReferences(source).rewrite(source, {
      'same.png': 'new.png',
    }, referenceStart: rows[1].referenceStart);
    final images = parseResourceReferences(changed).images;
    expect(images.map((r) => r.source), ['same.png', 'new.png']);
    expect(images.map((r) => imageDisplayWidth(r.title)), [320, 640]);
  });
}
