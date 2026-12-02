part of '../message_catalog.dart';

const _zhWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "创建工作区",
  AppMessage.workspaceImportHint: "导入本地资源前，先将文档整理到独立工作区。取消将停止本次导入。",
  AppMessage.workspaceResourceSummary:
      "将整理 {p0} 个本地资源，合并 {p1} 处重复引用。原资源保留，网络地址不变。",
  AppMessage.workspaceIssuesBlocking: "以下资源需要先处理。文档尚未移动，可重新定位、授权或重试。",
  AppMessage.locateResource: "重新定位文件…",
};

const _enWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Create workspace",
  AppMessage.workspaceImportHint:
      "Before importing local resources, organize the document into its own workspace. Cancel stops this import.",
  AppMessage.workspaceResourceSummary:
      "Organize {p0} local resources and reuse {p1} duplicate references. Originals are kept; web URLs stay unchanged.",
  AppMessage.workspaceIssuesBlocking:
      "Resolve these resources first. The document has not moved. Locate files, grant access, or retry.",
  AppMessage.locateResource: "Locate file…",
};

const _zhHantWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "建立工作區",
  AppMessage.workspaceImportHint: "匯入本機資源前，先將文件整理到獨立工作區。取消將停止本次匯入。",
  AppMessage.workspaceResourceSummary:
      "將整理 {p0} 個本機資源，合併 {p1} 處重複參照。保留原始資源，網路位址不變。",
  AppMessage.workspaceIssuesBlocking: "請先處理以下資源。文件尚未移動，可重新定位、授權或重試。",
  AppMessage.locateResource: "重新定位檔案…",
};

const _jaWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "ワークスペースを作成",
  AppMessage.workspaceImportHint:
      "ローカルリソースの読み込み前に、文書を専用ワークスペースへ整理します。キャンセルすると読み込みを中止します。",
  AppMessage.workspaceResourceSummary:
      "ローカルリソース {p0} 個を整理し、重複参照 {p1} 件を統合します。元のファイルとウェブURLは保持されます。",
  AppMessage.workspaceIssuesBlocking:
      "先に以下のリソースを解決してください。文書は移動していません。ファイルの再選択、アクセス許可、再試行が可能です。",
  AppMessage.locateResource: "ファイルを指定…",
};

const _koWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "작업 공간 만들기",
  AppMessage.workspaceImportHint:
      "로컬 리소스를 가져오기 전에 문서를 전용 작업 공간로 정리합니다. 취소하면 가져오기를 중단합니다.",
  AppMessage.workspaceResourceSummary:
      "로컬 리소스 {p0}개를 정리하고 중복 참조 {p1}개를 통합합니다. 원본과 웹 URL은 유지됩니다.",
  AppMessage.workspaceIssuesBlocking:
      "먼저 아래 리소스를 확인하세요. 문서는 이동되지 않았습니다. 파일 찾기, 접근 허용 또는 재시도를 선택하세요.",
  AppMessage.locateResource: "파일 찾기…",
};

const _deWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Arbeitsbereich erstellen",
  AppMessage.workspaceImportHint:
      "Vor dem Import lokaler Ressourcen wird das Dokument in einem eigenen Arbeitsbereich organisiert. Abbrechen beendet diesen Import.",
  AppMessage.workspaceResourceSummary:
      "{p0} lokale Ressourcen organisieren und {p1} doppelte Verweise zusammenführen. Originale und Web-URLs bleiben erhalten.",
  AppMessage.workspaceIssuesBlocking:
      "Diese Ressourcen müssen zuerst geprüft werden. Das Dokument wurde nicht verschoben. Dateien suchen, Zugriff erlauben oder erneut versuchen.",
  AppMessage.locateResource: "Datei suchen…",
};

const _frWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Créer un espace de travail",
  AppMessage.workspaceImportHint:
      "Avant d’importer des ressources locales, placez le document dans son propre espace de travail. Annuler arrête cet import.",
  AppMessage.workspaceResourceSummary:
      "Organiser {p0} ressources locales et regrouper {p1} références en double. Les originaux et les URL web restent inchangés.",
  AppMessage.workspaceIssuesBlocking:
      "Résolvez ces ressources avant de continuer. Le document n’a pas été déplacé. Localisez les fichiers, autorisez l’accès ou réessayez.",
  AppMessage.locateResource: "Localiser le fichier…",
};

const _esWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Crear espacio de trabajo",
  AppMessage.workspaceImportHint:
      "Antes de importar recursos locales, organice el documento en su propia espacio de trabajo. Cancelar detiene esta importación.",
  AppMessage.workspaceResourceSummary:
      "Organizar {p0} recursos locales y reutilizar {p1} referencias duplicadas. Se conservan los originales y las URL web.",
  AppMessage.workspaceIssuesBlocking:
      "Resuelva primero estos recursos. El documento no se ha movido. Localice archivos, permita el acceso o reintente.",
  AppMessage.locateResource: "Localizar archivo…",
};

const _ptBRWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Criar área de trabalho",
  AppMessage.workspaceImportHint:
      "Antes de importar recursos locais, organize o documento em umo espaço de trabalho própria. Cancelar interrompe esta importação.",
  AppMessage.workspaceResourceSummary:
      "Organizar {p0} recursos locais e reutilizar {p1} referências duplicadas. Os originais e as URLs são mantidos.",
  AppMessage.workspaceIssuesBlocking:
      "Resolva estes recursos primeiro. O documento não foi movido. Localize arquivos, permita o acesso ou tente novamente.",
  AppMessage.locateResource: "Localizar arquivo…",
};

const _itWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Crea area di lavoro",
  AppMessage.workspaceImportHint:
      "Prima di importare risorse locali, organizza il documento in un’area di lavoro dedicata. Annulla interrompe questa importazione.",
  AppMessage.workspaceResourceSummary:
      "Organizza {p0} risorse locali e riutilizza {p1} riferimenti duplicati. Originali e URL web restano invariati.",
  AppMessage.workspaceIssuesBlocking:
      "Risolvi prima queste risorse. Il documento non è stato spostato. Individua i file, consenti l’accesso o riprova.",
  AppMessage.locateResource: "Individua file…",
};

const _ruWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Создать рабочую область",
  AppMessage.workspaceImportHint:
      "Перед импортом локальных ресурсов документ будет помещён в отдельную рабочую область. Отмена остановит импорт.",
  AppMessage.workspaceResourceSummary:
      "Будет упорядочено ресурсов: {p0}; объединено повторных ссылок: {p1}. Оригиналы и веб-адреса сохраняются.",
  AppMessage.workspaceIssuesBlocking:
      "Сначала устраните проблемы с ресурсами. Документ ещё не перемещён. Найдите файлы, разрешите доступ или повторите попытку.",
  AppMessage.locateResource: "Найти файл…",
};

const _trWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Çalışma alanı oluştur",
  AppMessage.workspaceImportHint:
      "Yerel kaynakları içe aktarmadan önce belgeyi kendi çalışma alanıünde düzenleyin. İptal, bu içe aktarmayı durdurur.",
  AppMessage.workspaceResourceSummary:
      "{p0} yerel kaynak düzenlenir ve {p1} yinelenen başvuru birleştirilir. Özgün dosyalar ve web adresleri korunur.",
  AppMessage.workspaceIssuesBlocking:
      "Önce bu kaynakları çözümleyin. Belge taşınmadı. Dosyaları bulun, erişim izni verin veya yeniden deneyin.",
  AppMessage.locateResource: "Dosyayı bul…",
};

const _plWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Utwórz obszar roboczy",
  AppMessage.workspaceImportHint:
      "Przed importem lokalnych zasobów dokument zostanie uporządkowany we własnym obszarze roboczym. Anulowanie zatrzyma import.",
  AppMessage.workspaceResourceSummary:
      "Porządkowanie {p0} lokalnych zasobów i scalenie {p1} powtórzonych odwołań. Oryginały i adresy internetowe pozostaną bez zmian.",
  AppMessage.workspaceIssuesBlocking:
      "Najpierw rozwiąż problemy z zasobami. Dokument nie został przeniesiony. Znajdź pliki, zezwól na dostęp lub ponów próbę.",
  AppMessage.locateResource: "Znajdź plik…",
};

const _idWorkspaceTools = <AppMessage, String>{
  AppMessage.createDocumentWorkspace: "Buat ruang kerja",
  AppMessage.workspaceImportHint:
      "Sebelum mengimpor sumber daya lokal, susun dokumen dalam ruang kerja tersendiri. Batal menghentikan impor ini.",
  AppMessage.workspaceResourceSummary:
      "Susun {p0} sumber daya lokal dan gabungkan {p1} referensi duplikat. Berkas asli dan URL web tetap dipertahankan.",
  AppMessage.workspaceIssuesBlocking:
      "Selesaikan masalah sumber daya ini terlebih dahulu. Dokumen belum dipindahkan. Temukan berkas, izinkan akses, atau coba lagi.",
  AppMessage.locateResource: "Temukan berkas…",
};
