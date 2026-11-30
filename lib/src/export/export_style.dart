/// Shared by the HTML source and every native PDF/PNG renderer.
enum ExportStyle {
  standard(16, 11.5, 1.7, 48),
  compact(14, 10, 1.45, 32),
  reading(18, 13, 1.9, 56);

  const ExportStyle(this.pixels, this.points, this.lineHeight, this.padding);
  final int pixels, padding;
  final double points, lineHeight;
  String get css => this == standard
      ? ''
      : '''
body{font-size:${pixels}px;line-height:$lineHeight}
article{padding:clamp(20px,4vw,${padding}px)}
h1{font-size:2em}h2{font-size:1.625em}h3{font-size:1.375em}
th,td{padding:${this == compact ? '6px 8px' : '10px 12px'}}
@media print{body{font-size:${points}pt;line-height:$lineHeight}article{padding:0}}
''';
}
