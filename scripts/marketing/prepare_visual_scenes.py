#!/usr/bin/env python3
"""Prepare localized showcase documents and real Mermaid snapshots, without uploads.

macOS only for snapshot generation: uses the production WKWebView renderer.
The landscape is original code-drawn document artwork, not application chrome.
"""
import json
import subprocess
import shutil
import tempfile
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'store-listings/_screenshots-source'
# Short, localized labels stay legible in narrow landscape phone previews.
LABELS = {
'zh-CN': ['灵感远行', '从想法到作品', '记录', '整理', '写作', '预览', '分享', '创作节奏', '灵感', '专注', '表达', '探索与发现', '清晰呈现每一个想法'],
'zh-TW': ['靈感遠行', '從想法到作品', '記錄', '整理', '寫作', '預覽', '分享', '創作節奏', '靈感', '專注', '表達', '探索與發現', '清晰呈現每一個想法'],
'en-US': ['Ideas in motion', 'From idea to creation', 'Capture', 'Organize', 'Write', 'Preview', 'Share', 'Creative rhythm', 'Ideas', 'Focus', 'Express', 'Explore & discover', 'Give every idea a clear expression'],
'ja-JP': ['ひらめきの旅', 'アイデアから作品へ', '記録', '整理', '執筆', '確認', '共有', '創作のリズム', '発想', '集中', '表現', '探索と発見', 'すべてのアイデアを明確に'],
'ko-KR': ['영감의 여정', '아이디어에서 작품으로', '기록', '정리', '쓰기', '미리보기', '공유', '창작의 리듬', '영감', '집중', '표현', '탐험과 발견', '모든 아이디어를 선명하게'],
'de-DE': ['Ideen unterwegs', 'Von der Idee zum Werk', 'Sammeln', 'Ordnen', 'Schreiben', 'Vorschau', 'Teilen', 'Kreativer Rhythmus', 'Ideen', 'Fokus', 'Ausdruck', 'Entdecken', 'Jede Idee klar ausdrücken'],
'fr-FR': ['Les idées en mouvement', 'De l’idée à la création', 'Noter', 'Organiser', 'Écrire', 'Aperçu', 'Partager', 'Rythme créatif', 'Idées', 'Focus', 'Expression', 'Explorer et découvrir', 'Exprimer chaque idée clairement'],
'es-ES': ['Ideas en movimiento', 'De la idea a la creación', 'Anotar', 'Ordenar', 'Escribir', 'Vista previa', 'Compartir', 'Ritmo creativo', 'Ideas', 'Enfoque', 'Expresión', 'Explorar y descubrir', 'Expresa cada idea con claridad'],
'pt-BR': ['Ideias em movimento', 'Da ideia à criação', 'Anotar', 'Organizar', 'Escrever', 'Prévia', 'Compartilhar', 'Ritmo criativo', 'Ideias', 'Foco', 'Expressão', 'Explorar e descobrir', 'Expresse cada ideia com clareza'],
'it-IT': ['Idee in movimento', 'Dall’idea alla creazione', 'Annota', 'Organizza', 'Scrivi', 'Anteprima', 'Condividi', 'Ritmo creativo', 'Idee', 'Focus', 'Espressione', 'Esplora e scopri', 'Esprimi ogni idea con chiarezza'],
'ru-RU': ['Идеи в движении', 'От идеи к творчеству', 'Запись', 'Порядок', 'Текст', 'Просмотр', 'Обмен', 'Ритм творчества', 'Идеи', 'Фокус', 'Выражение', 'Исследуй и открывай', 'Выражайте каждую идею ясно'],
'tr-TR': ['Fikirler yolculukta', 'Fikirden esere', 'Kaydet', 'Düzenle', 'Yaz', 'Önizle', 'Paylaş', 'Yaratıcı ritim', 'Fikir', 'Odak', 'İfade', 'Keşfet', 'Her fikri açıkça ifade et'],
'pl-PL': ['Pomysły w ruchu', 'Od pomysłu do dzieła', 'Zapisz', 'Porządkuj', 'Pisz', 'Podgląd', 'Udostępnij', 'Rytm tworzenia', 'Pomysły', 'Skupienie', 'Wyraz', 'Odkrywaj', 'Wyrażaj każdą myśl jasno'],
'id-ID': ['Ide dalam perjalanan', 'Dari ide menjadi karya', 'Catat', 'Susun', 'Tulis', 'Pratinjau', 'Bagikan', 'Ritme kreatif', 'Ide', 'Fokus', 'Ekspresi', 'Jelajahi', 'Ungkapkan setiap ide dengan jelas'],
}


def prepare():
    assets = OUT / 'visual-assets'
    assets.mkdir(parents=True, exist_ok=True)
    # Original landscape illustration for demonstrating local image support.
    im = Image.new('RGB', (1400, 440), '#e0f2f1')
    d = ImageDraw.Draw(im)
    for y in range(440):
        t = y / 440
        d.line((0, y, 1400, y), fill=(int(219+20*t), int(241+8*t), int(243-4*t)))
    d.ellipse((1050, 45, 1170, 165), fill='#f6cf8c')
    d.polygon([(0,340),(220,140),(410,310),(650,80),(1000,380),(1240,190),(1400,330),(1400,440),(0,440)], fill='#86c8c7')
    d.polygon([(0,390),(340,260),(540,400),(830,210),(1140,390),(1400,280),(1400,440),(0,440)], fill='#3f9fa4')
    d.polygon([(0,430),(330,360),(620,440),(1000,320),(1400,420),(1400,440),(0,440)], fill='#20747e')
    im.save(assets/'landscape.png')
    originals = json.loads((ROOT/'scripts/marketing/screenshot_documents.json').read_text(encoding='utf-8'))
    scenes, diagrams = {}, {}
    for locale, a in LABELS.items():
        flow = f'''flowchart LR
  A["{a[2]}"] --> B["{a[3]}"]
  B --> C["{a[4]}"]
  C --> D["{a[5]}"]
  D --> E["{a[6]}"]
  D -.-> C
  style A fill:#ccf3ed,stroke:#22a6a1,color:#164b50
  style B fill:#dceafa,stroke:#6f9ace,color:#243d65
  style C fill:#e6dff7,stroke:#a38bd0,color:#46345f
  style D fill:#fff0d7,stroke:#d4ab60,color:#5b4728
  style E fill:#ccf3ed,stroke:#22a6a1,color:#164b50'''
        pie = '%%{init: {"themeVariables": {"pie1": "#56c6c2", "pie2": "#a38cdb", "pie3": "#edbd77", "pieStrokeColor": "#718c96", "pieSectionTextColor": "#18343b"}}}%%\n' + f'''pie showData
  title {a[7]}
  "{a[8]}" : 25
  "{a[9]}" : 45
  "{a[10]}" : 30'''
        intro = originals[locale].split('\n\n')[1]
        writing = f'# {a[0]}\n\n{intro}\n\n![{a[11]}](landscape.png)\n\n## {a[1]}\n\n```mermaid\n{flow}\n```\n\n- [x] {a[2]}\n- [x] {a[4]}\n- [ ] {a[6]}\n'
        dark = f'# {a[7]}\n\n> {a[12]}\n\n```mermaid\n{pie}\n```\n\n## {a[1]}\n\n```mermaid\n{flow}\n```\n'
        preview = f'# {a[12]}\n\n```mermaid\n{flow}\n```\n\n$$\nf(x)=\\frac{{1}}{{\\sigma\\sqrt{{2\\pi}}}}e^{{-\\frac{{(x-\\mu)^2}}{{2\\sigma^2}}}}\n$$\n\n| {a[8]} | {a[9]} | {a[10]} |\n| :--- | :---: | ---: |\n| Markdown | Mermaid | PDF |\n| LaTeX | PNG | HTML |\n\n![{a[11]}](landscape.png)\n'
        scenes[locale] = dict(zip(['01-writing','02-dark','03-preview','04-export'], [writing,dark,preview,writing]))
        diagrams[locale] = [flow,pie]
    (assets/'scenes.json').write_text(json.dumps(scenes,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    return assets, diagrams


def main():
    assets, diagrams = prepare()
    source = (ROOT/'macos/Runner/MainFlutterWindow.swift').read_text(encoding='utf-8')
    renderer = 'private final class DocumentExportJob:' + source.split('private final class DocumentExportJob:',1)[1]
    harness = (ROOT/'test/macos_mermaid_test.swift').read_text(encoding='utf-8')
    with tempfile.TemporaryDirectory(prefix='marker-store-visual-') as folder:
        stage = Path(folder)
        (stage/'main.swift').write_text('import Cocoa\nimport WebKit\nimport PDFKit\n'+renderer+'\n'+harness.replace('import Cocoa\nimport WebKit\nimport PDFKit\n','',1),encoding='utf-8')
        subprocess.run(['xcrun','swiftc',str(stage/'main.swift'),'-o',str(stage/'render')],check=True)
        for path in ['assets/mermaid.min.js', 'assets/fonts/NotoSansSC.ttf', 'assets/fonts/NotoSansKR.ttf', 'assets/fonts/MarkerSans-Regular.ttf']:
            shutil.copy2(ROOT/path, stage/Path(path).name)
        previous = json.loads((assets/'diagrams.json').read_text(encoding='utf-8')) if (assets/'diagrams.json').exists() else {}
        index = {}
        for locale, sources in diagrams.items():
            for i, chart in enumerate(sources):
                for dark in [False,True]:
                    name=f'{locale}-{i}-{"dark" if dark else "light"}.png'
                    target=assets/name
                    index[chart+'|'+str(dark).lower()]=name
                    if target.exists() and previous.get(chart+'|'+str(dark).lower()) == name:
                        continue
                    fonts=''.join(f'@font-face{{font-family:{family};src:url("{(stage/Path(path).name).as_uri()}");}}' for family,path in [('Marker','assets/fonts/NotoSansSC.ttf'),('Korean','assets/fonts/NotoSansKR.ttf'),('Latin','assets/fonts/MarkerSans-Regular.ttf')])
                    page='''<!doctype html><meta charset="utf-8"><style>FONTS body{margin:0;background:BG}#document{padding:12px;box-sizing:border-box;width:960px}svg{display:block;max-width:100%;height:auto}</style><div id="document"></div><script src="SCRIPT"></script><script>(async()=>{try{await document.fonts.load('14px Marker');await document.fonts.load('14px Korean');await document.fonts.load('14px Latin');mermaid.initialize({startOnLoad:false,securityLevel:'strict',theme:'THEME',fontFamily:'Latin, Marker, Korean',themeVariables:{fontSize:'18px',primaryColor:'#d7f4ef',primaryBorderColor:'#35a9a6',lineColor:'#59a6ac'}});const result=await mermaid.render('diagram',SOURCE);document.querySelector('#document').innerHTML=result.svg;await document.fonts.ready;const svg=document.querySelector('svg'),b=svg.viewBox.baseVal;svg.style.width=Math.min(936,b.width)+'px';svg.style.height=(b.height*Math.min(936,b.width)/b.width)+'px';document.querySelector('#document').style.width=(Math.min(936,b.width)+24)+'px';setTimeout(()=>window.markerExport={ready:true,width:Math.ceil(Math.min(936,b.width)+24),height:Math.ceil(document.querySelector('#document').getBoundingClientRect().height)},100);}catch(e){window.markerExport={error:String(e)}}})();</script>'''
                    page=page.replace('FONTS',fonts).replace('BG','#2b2b2d' if dark else '#ffffff').replace('SCRIPT',(stage/'mermaid.min.js').as_uri()).replace('THEME','dark' if dark else 'default').replace('SOURCE',json.dumps(chart))
                    html=stage/'chart.html';html.write_text(page,encoding='utf-8')
                    subprocess.run([str(stage/'render'),str(html),str(target)],check=True)
        (assets/'diagrams.json').write_text(json.dumps(index,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Prepared 14 localized scenes, original landscape, and 56 real Mermaid snapshots.')


if __name__=='__main__':
    main()
