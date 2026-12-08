/// CSS pixels (96 dpi), A4, and one 18 mm inset on each edge on every platform.
const exportPdfViewportWidth = 794;
const exportPdfContentWidth = (210 - 18 * 2) * 96 / 25.4;

/// Fit formulas using font metrics, not transforms that leave stale line boxes.
/// Native PDF backends call markerPreparePrint before cloning or paginating.
final exportLayoutScript =
    '''
window.markerFitExport=()=>{
for(const node of document.querySelectorAll('.math-block')){
const formula=node.querySelector('.katex');if(!formula)continue;
formula.style.fontSize='';formula.style.transform='';formula.style.transformOrigin='';node.style.height='';
const available=node.clientWidth;if(available<=0)continue;
let size=parseFloat(getComputedStyle(formula).fontSize);
// WebKit rounds small glyph advances; remeasure after shrinking instead of
// assuming that one proportional step exactly matches the final line box.
for(let attempt=0;attempt<4;attempt++){
const actual=Math.max(formula.scrollWidth,formula.getBoundingClientRect().width);
if(actual<=available)break;
size*=Math.max(.1,(available-2)/actual);formula.style.fontSize=size+'px';
}
}
};
window.markerPreparePrint=()=>{
const article=document.getElementById('document');
if(!article)return;
article.style.width='${exportPdfContentWidth}px';article.style.maxWidth='100%';article.style.padding='0';
document.body.style.fontSize='var(--marker-export-points,11.5pt)';
document.body.style.lineHeight='var(--marker-export-leading,1.7)';
window.markerFitExport();
};
window.addEventListener('resize',()=>window.markerFitExport());
window.addEventListener('beforeprint',()=>window.markerFitExport());
''';
