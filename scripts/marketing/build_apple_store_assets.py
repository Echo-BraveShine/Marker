#!/usr/bin/env python3
"""Build Apple-localized metadata and screenshot delivery folders; no upload."""
import csv
import json
import shutil
import zipfile
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'store-listings'
STORE_NAME = (OUT/'apple-store-name.txt').read_text(encoding='utf-8').strip()
COPY = json.loads(Path(__file__).with_name('screenshot_copy.json').read_text(encoding='utf-8'))
# Apple locale codes differ from the Microsoft asset folder names.
APPLE = {}
# Use explicit mappings rather than depending on source dictionary order.
APPLE.update({'zh-CN':'zh-Hans','zh-TW':'zh-Hant','en-US':'en-US','ja-JP':'ja','ko-KR':'ko','de-DE':'de-DE','fr-FR':'fr-FR','es-ES':'es-ES','pt-BR':'pt-BR','it-IT':'it','ru-RU':'ru','tr-TR':'tr','pl-PL':'pl','id-ID':'id'})
# subtitle, keywords, mobile-specific copy, Mac-specific copy, first release notes.
TEXT = {
'zh-CN': ['Markdown 编辑与预览','笔记,写作,文档,公式,图表,Mermaid,文本,PDF,排版', '在 iPhone 和 iPad 上横屏写作。从相册或相机添加图片，将文档保存到应用内，并通过系统分享面板导出文件。', '在 Mac 上打开本地 Markdown 文档，使用键盘快捷键和分屏预览整理内容。保存后的文档自动同步到原文件。', '首个版本：支持 Markdown 编辑、分屏预览、公式、Mermaid、图片管理，以及 PDF、PNG 和 HTML 导出。'],
'zh-TW': ['Markdown 編輯與預覽','筆記,寫作,文件,公式,圖表,Mermaid,文字,PDF,排版','在 iPhone 和 iPad 上以橫向畫面寫作。從相簿或相機加入圖片，將文件儲存在 App 內，並透過系統分享面板匯出檔案。','在 Mac 上開啟本機 Markdown 文件，使用鍵盤快速鍵與分割預覽整理內容。已儲存文件的變更會自動寫入原始檔案。','首個版本：支援 Markdown 編輯、分割預覽、公式、Mermaid、圖片管理，以及 PDF、PNG 和 HTML 匯出。'],
'en-US': ['Markdown editor & preview','notes,writing,documents,equations,diagrams,Mermaid,text,PDF,formatting','Write in landscape on iPhone and iPad. Add pictures from your camera or photo library, keep documents in the app, and export files through the system share sheet.','Open local Markdown documents on your Mac. Use keyboard shortcuts and split preview to organise your work. Changes to saved documents are written back automatically.','First release: Markdown editing, split preview, equations, Mermaid diagrams, image management, and PDF, PNG and HTML export.'],
'ja-JP': ['Markdown編集とプレビュー','ノート,執筆,文書,数式,図表,Mermaid,テキスト,PDF','iPhoneとiPadの横向き画面で執筆。カメラや写真ライブラリから画像を追加し、文書をアプリ内に保存。システムの共有シートから書き出せます。','MacのローカルMarkdown文書を開いて編集。キーボードショートカットと分割プレビューで作業を進め、保存済み文書の変更を元のファイルへ自動保存します。','初回リリース：Markdown編集、分割プレビュー、数式、Mermaid図、画像管理、PDF・PNG・HTML書き出しに対応。'],
'ko-KR': ['Markdown 편집 및 미리보기','노트,글쓰기,문서,수식,도표,Mermaid,텍스트,PDF','iPhone과 iPad에서 가로 화면으로 글을 쓰세요. 카메라나 사진 보관함에서 이미지를 추가하고 앱에 문서를 보관하며 시스템 공유 시트로 파일을 내보내세요.','Mac에서 로컬 Markdown 문서를 여세요. 키보드 단축키와 분할 미리보기로 내용을 정리하고 저장된 문서의 변경 사항을 원본 파일에 자동으로 저장하세요.','첫 출시: Markdown 편집, 분할 미리보기, 수식, Mermaid 도표, 이미지 관리 및 PDF, PNG, HTML 내보내기를 지원합니다.'],
'de-DE': ['Markdown bearbeiten & ansehen','Notizen,Schreiben,Dokumente,Formeln,Diagramme,Mermaid,Text,PDF','Schreibe auf iPhone und iPad im Querformat. Füge Bilder aus Kamera oder Fotomediathek hinzu, speichere Dokumente in der App und exportiere sie über das Teilen-Menü.','Öffne lokale Markdown-Dateien auf deinem Mac. Nutze Tastaturkurzbefehle und die geteilte Vorschau. Änderungen an gespeicherten Dokumenten werden automatisch in die Originaldatei geschrieben.','Erste Version: Markdown-Editor, geteilte Vorschau, Formeln, Mermaid-Diagramme, Bildverwaltung und Export als PDF, PNG und HTML.'],
'fr-FR': ['Éditeur et aperçu Markdown','notes,écriture,documents,équations,diagrammes,Mermaid,texte,PDF','Écrivez en paysage sur iPhone et iPad. Ajoutez des images depuis l’appareil photo ou la photothèque, conservez vos documents dans l’app et exportez-les avec la feuille de partage du système.','Ouvrez des documents Markdown locaux sur Mac. Utilisez les raccourcis clavier et l’aperçu partagé. Les modifications des documents enregistrés sont automatiquement écrites dans le fichier d’origine.','Première version : édition Markdown, aperçu partagé, équations, diagrammes Mermaid, gestion des images et export PDF, PNG et HTML.'],
'es-ES': ['Editor y vista previa Markdown','notas,escritura,documentos,ecuaciones,diagramas,Mermaid,texto,PDF','Escribe en horizontal en iPhone y iPad. Añade imágenes desde la cámara o la fototeca, guarda documentos en la app y expórtalos con la hoja de compartir del sistema.','Abre documentos Markdown locales en tu Mac. Usa los atajos de teclado y la vista dividida. Los cambios de los documentos guardados se escriben automáticamente en el archivo original.','Primera versión: edición Markdown, vista dividida, ecuaciones, diagramas Mermaid, gestión de imágenes y exportación a PDF, PNG y HTML.'],
'pt-BR': ['Editor e prévia Markdown','notas,escrita,documentos,equações,diagramas,Mermaid,texto,PDF','Escreva na horizontal no iPhone e no iPad. Adicione imagens da câmera ou fototeca, mantenha os documentos no app e exporte arquivos pela folha de compartilhamento do sistema.','Abra documentos Markdown locais no Mac. Use atalhos de teclado e a prévia dividida. As alterações em documentos salvos são gravadas automaticamente no arquivo original.','Primeira versão: edição Markdown, prévia dividida, equações, diagramas Mermaid, gerenciamento de imagens e exportação em PDF, PNG e HTML.'],
'it-IT': ['Editor e anteprima Markdown','note,scrittura,documenti,formule,diagrammi,Mermaid,testo,PDF','Scrivi in orizzontale su iPhone e iPad. Aggiungi immagini dalla fotocamera o dalla libreria foto, conserva i documenti nell’app ed esportali dal pannello di condivisione di sistema.','Apri documenti Markdown locali sul Mac. Usa le scorciatoie da tastiera e l’anteprima affiancata. Le modifiche ai documenti salvati vengono scritte automaticamente nel file originale.','Prima versione: editor Markdown, anteprima affiancata, formule, diagrammi Mermaid, gestione delle immagini ed esportazione PDF, PNG e HTML.'],
'ru-RU': ['Редактор и просмотр Markdown','заметки,тексты,документы,формулы,схемы,Mermaid,PDF','Пишите на iPhone и iPad в альбомной ориентации. Добавляйте изображения из камеры или медиатеки, храните документы в приложении и экспортируйте файлы через системное меню «Поделиться».','Открывайте локальные документы Markdown на Mac. Используйте сочетания клавиш и разделённый просмотр. Изменения сохранённых документов автоматически записываются в исходный файл.','Первый выпуск: редактор Markdown, разделённый просмотр, формулы, схемы Mermaid, работа с изображениями и экспорт в PDF, PNG и HTML.'],
'tr-TR': ['Markdown editörü ve önizleme','notlar,yazma,belgeler,denklemler,diyagramlar,Mermaid,metin,PDF','iPhone ve iPad’de yatay ekranda yazın. Kameradan veya fotoğraf arşivinden resim ekleyin, belgeleri uygulamada saklayın ve sistem paylaşım sayfasından dışa aktarın.','Mac’inizde yerel Markdown belgelerini açın. Klavye kısayollarını ve bölünmüş önizlemeyi kullanın. Kaydedilmiş belgelerdeki değişiklikler özgün dosyaya otomatik olarak yazılır.','İlk sürüm: Markdown düzenleme, bölünmüş önizleme, denklemler, Mermaid diyagramları, resim yönetimi ve PDF, PNG, HTML dışa aktarımı.'],
'pl-PL': ['Edytor i podgląd Markdown','notatki,pisanie,dokumenty,równania,diagramy,Mermaid,tekst,PDF','Pisz poziomo na iPhonie i iPadzie. Dodawaj obrazy z aparatu lub biblioteki zdjęć, przechowuj dokumenty w aplikacji i eksportuj je przez systemowy arkusz udostępniania.','Otwieraj lokalne dokumenty Markdown na Macu. Korzystaj ze skrótów klawiaturowych i podzielonego podglądu. Zmiany w zapisanych dokumentach trafiają automatycznie do oryginalnego pliku.','Pierwsza wersja: edytor Markdown, podzielony podgląd, równania, diagramy Mermaid, zarządzanie obrazami oraz eksport PDF, PNG i HTML.'],
'id-ID': ['Editor dan pratinjau Markdown','catatan,menulis,dokumen,persamaan,diagram,Mermaid,teks,PDF','Tulis dalam orientasi lanskap di iPhone dan iPad. Tambahkan gambar dari kamera atau perpustakaan foto, simpan dokumen dalam app, dan ekspor melalui lembar berbagi sistem.','Buka dokumen Markdown lokal di Mac. Gunakan pintasan papan ketik dan pratinjau terbagi. Perubahan pada dokumen tersimpan otomatis ditulis kembali ke berkas asli.','Rilis pertama: penyuntingan Markdown, pratinjau terbagi, persamaan, diagram Mermaid, pengelolaan gambar, serta ekspor PDF, PNG, dan HTML.'],
}


def main():
    records=[]
    for platform, profiles in {'ios':['ios-iphone','ios-ipad'], 'macos':['macos']}.items():
        review=[]
        for locale,pairs in COPY.items():
            apple=APPLE[locale]
            subtitle,keywords,mobile,desktop,release=TEXT[locale]
            # Apple documents keywords as a 100-byte field. Remove whole trailing
            # keywords if needed, never split a Unicode character or keyword.
            while len(keywords.encode('utf-8'))>100:
                keywords=keywords.rsplit(',',1)[0]
            if len(subtitle)>30:
                raise ValueError((locale,'subtitle',len(subtitle)))
            source=(ROOT/'store-listings/windows/microsoft-store'/locale/'description.txt').read_text(encoding='utf-8').strip()
            # Keep the shared introductory paragraphs; Apple-specific copy below
            # replaces desktop-only shortcuts and all Windows runtime requirements.
            intro='\n\n'.join(source.split('\n\n')[:2]).replace('Marker Document',STORE_NAME)
            features='\n\n'.join('• '+title+'\n'+detail for title,detail in pairs)
            shared='\n\n'.join(source.split('\n\n')[:-2]).replace('Marker Document',STORE_NAME)
            if platform=='ios':
                blocks=shared.split('• ')
                # Omit the shared desktop keyboard-shortcut and direct-file
                # autosave bullets; mobile workflow is described separately.
                shared=blocks[0]+''.join('• '+block for index,block in enumerate(blocks[1:],1) if index not in (3,5))
            description=shared.strip()+'\n\n'+(mobile if platform=='ios' else desktop)
            promotional=' '.join(pairs[0])+' '+pairs[3][1]
            assert len(promotional)<=170,(locale,len(promotional))
            data={'name':STORE_NAME,'subtitle':subtitle,'promotional_text':promotional,'description':description,'keywords':keywords,'release_notes':release}
            metadata=OUT/platform/'metadata'/apple
            metadata.mkdir(parents=True,exist_ok=True)
            for field,value in data.items():
                (metadata/f'{field}.txt').write_text(value+'\n',encoding='utf-8')
            (metadata/'metadata.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
            for profile in profiles:
                for kind in ['artwork','raw']:
                    destination=OUT/platform/'screenshots'/kind/profile/apple
                    destination.mkdir(parents=True,exist_ok=True)
                    for source in sorted((ROOT/'store-listings/_screenshots-source'/kind/profile/locale).glob('*.png')):
                        shutil.copy2(source,destination/source.name)
                    assert len(list(destination.glob('*.png')))==4,destination
            for field,value in data.items():review.append([apple,field,value])
            records.append({'platform':platform,'locale':apple,'metadata':str(metadata.relative_to(OUT)), 'lengths':{k:len(v) for k,v in data.items()},'keywords_utf8_bytes':len(keywords.encode('utf-8'))})
        with (OUT/platform/'metadata-review.csv').open('w',encoding='utf-8-sig',newline='') as stream:
            writer=csv.writer(stream);writer.writerow(['Locale','Field','Text']);writer.writerows(review)
    count=0
    for path in [* (OUT/'ios/screenshots').rglob('*.png'), * (OUT/'macos/screenshots').rglob('*.png')]:
        with Image.open(path) as image:
            assert image.mode=='RGB',path
            profile=path.parts[-3]
            expected={'macos':(2880,1800),'ios-iphone':(2622,1206),'ios-ipad':(2752,2064)}[profile]
            assert image.size==expected,(path,image.size)
            image.verify()
        count+=1
    assert count==336,count
    for record in records:
        assert record['lengths']['description']<=4000
        assert record['lengths']['name']<=30
    (OUT/'apple-generation-manifest.json').write_text(json.dumps({'bundle_id':'com.ekko.marker','name':STORE_NAME,'translation_review':'Assistant drafts; native-language review recommended','capture_source':'Real Flutter offscreen target-platform layouts, not native-device captures','metadata':records,'png_count':count},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    for platform in ('ios', 'macos'):
        platform_records = [dict(record, metadata=record['metadata'].removeprefix(platform + '/')) for record in records if record['platform'] == platform]
        (OUT/platform/'manifest.json').write_text(json.dumps({'bundle_id':'com.ekko.marker','name':STORE_NAME,'metadata':platform_records,'png_count':224 if platform=='ios' else 112,'capture_source':'Real Flutter offscreen layouts; not device screenshots'},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    for platform in ('ios', 'macos'):
        target = OUT/platform/'manifest.json'
        data = json.loads(target.read_text(encoding='utf-8'))
        data['screenshot_slots'] = ({'ios-iphone':{'size':[2622,1206],'slot':'iPhone 6.1 / 6.3 inch'},'ios-ipad':{'size':[2752,2064],'slot':'iPad 12.9 / 13 inch'}} if platform == 'ios' else {'macos':{'size':[2880,1800],'slot':'Mac'}})
        target.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(f'Validated {len(records)} platform/locales and {count} screenshots; Apple field limits checked.')


if __name__=='__main__':main()
