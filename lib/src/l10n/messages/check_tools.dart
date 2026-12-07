part of '../message_catalog.dart';

const _zhCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "文档检查",
  AppMessage.checkWorkspace: "检查工作区",
  AppMessage.checkAgain: "重新检查",
  AppMessage.checkInspecting: "正在检查…",
  AppMessage.checkNoIssues: "未发现问题",
  AppMessage.checkIssuesCount: "{p0} 个问题 · 已检查 {p1} 篇文档",
  AppMessage.checkStale: "内容已更改，请重新检查后修复。",
  AppMessage.checkSummaryHint: "检查本地链接与语法引用；不请求网络。点击问题可定位原文。",
  AppMessage.checkError: "错误",
  AppMessage.checkWarning: "提醒",
  AppMessage.checkUncertain: "无法确认",
  AppMessage.checkMissingFile: "本地文件不存在",
  AppMessage.checkCannotRead: "无法读取或无访问权限",
  AppMessage.checkNeedsLocation: "请先保存文档以解析相对路径",
  AppMessage.checkMissingAnchor: "目标标题不存在",
  AppMessage.checkMissingDefinition: "引用定义缺失",
  AppMessage.checkDuplicateDefinition: "引用定义重复",
  AppMessage.checkMissingFootnote: "脚注定义缺失",
  AppMessage.checkDuplicateFootnote: "脚注定义重复",
  AppMessage.checkDuplicateHeading: "标题重复，请确认链接锚点",
  AppMessage.checkLimit: "内容过大或扫描达到上限，检查未完成",
};

const _enCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Document check",
  AppMessage.checkWorkspace: "Check workspace",
  AppMessage.checkAgain: "Check again",
  AppMessage.checkInspecting: "Checking…",
  AppMessage.checkNoIssues: "No issues found",
  AppMessage.checkIssuesCount: "{p0} issues · {p1} documents checked",
  AppMessage.checkStale: "Content changed. Check again before repairing.",
  AppMessage.checkSummaryHint:
      "Checks local links and references without network requests. Select an issue to locate it.",
  AppMessage.checkError: "Error",
  AppMessage.checkWarning: "Warning",
  AppMessage.checkUncertain: "Uncertain",
  AppMessage.checkMissingFile: "Local file is missing",
  AppMessage.checkCannotRead: "Cannot read or access denied",
  AppMessage.checkNeedsLocation: "Save the document to resolve relative paths",
  AppMessage.checkMissingAnchor: "Target heading is missing",
  AppMessage.checkMissingDefinition: "Reference definition is missing",
  AppMessage.checkDuplicateDefinition: "Duplicate reference definition",
  AppMessage.checkMissingFootnote: "Footnote definition is missing",
  AppMessage.checkDuplicateFootnote: "Duplicate footnote definition",
  AppMessage.checkDuplicateHeading: "Duplicate heading; check its anchor",
  AppMessage.checkLimit: "Content or scan limit reached; check is incomplete",
};

const _zhHantCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "文件檢查",
  AppMessage.checkWorkspace: "檢查工作區",
  AppMessage.checkAgain: "重新檢查",
  AppMessage.checkInspecting: "正在檢查…",
  AppMessage.checkNoIssues: "未發現問題",
  AppMessage.checkIssuesCount: "{p0} 個問題 · 已檢查 {p1} 篇文件",
  AppMessage.checkStale: "內容已變更，請重新檢查後修復。",
  AppMessage.checkSummaryHint: "檢查本機連結與語法參照；不請求網路。點選問題可定位原文。",
  AppMessage.checkError: "錯誤",
  AppMessage.checkWarning: "提醒",
  AppMessage.checkUncertain: "無法確認",
  AppMessage.checkMissingFile: "本機檔案不存在",
  AppMessage.checkCannotRead: "無法讀取或無存取權限",
  AppMessage.checkNeedsLocation: "請先儲存文件以解析相對路徑",
  AppMessage.checkMissingAnchor: "目標標題不存在",
  AppMessage.checkMissingDefinition: "參照定義缺失",
  AppMessage.checkDuplicateDefinition: "參照定義重複",
  AppMessage.checkMissingFootnote: "註腳定義缺失",
  AppMessage.checkDuplicateFootnote: "註腳定義重複",
  AppMessage.checkDuplicateHeading: "標題重複，請確認連結錨點",
  AppMessage.checkLimit: "內容過大或掃描達到上限，檢查未完成",
};

const _jaCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "文書チェック",
  AppMessage.checkWorkspace: "ワークスペースをチェック",
  AppMessage.checkAgain: "再チェック",
  AppMessage.checkInspecting: "チェック中…",
  AppMessage.checkNoIssues: "問題はありません",
  AppMessage.checkIssuesCount: "問題 {p0} 件 · 文書 {p1} 件をチェック",
  AppMessage.checkStale: "内容が変更されました。修復前に再チェックしてください。",
  AppMessage.checkSummaryHint: "ネット接続せずローカルリンクと参照をチェックします。問題を選択すると原文へ移動します。",
  AppMessage.checkError: "エラー",
  AppMessage.checkWarning: "注意",
  AppMessage.checkUncertain: "確認不可",
  AppMessage.checkMissingFile: "ローカルファイルがありません",
  AppMessage.checkCannotRead: "読み取り不可またはアクセス拒否",
  AppMessage.checkNeedsLocation: "相対パスの解決には文書を保存してください",
  AppMessage.checkMissingAnchor: "リンク先の見出しがありません",
  AppMessage.checkMissingDefinition: "リンク参照の定義がありません",
  AppMessage.checkDuplicateDefinition: "リンク参照の定義が重複しています",
  AppMessage.checkMissingFootnote: "脚注の定義がありません",
  AppMessage.checkDuplicateFootnote: "脚注の定義が重複しています",
  AppMessage.checkDuplicateHeading: "見出しが重複しています。アンカーを確認してください",
  AppMessage.checkLimit: "サイズまたは走査の上限に達しました。チェックは未完了です",
};

const _koCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "문서 검사",
  AppMessage.checkWorkspace: "작업 공간 검사",
  AppMessage.checkAgain: "다시 검사",
  AppMessage.checkInspecting: "검사 중…",
  AppMessage.checkNoIssues: "문제가 없습니다",
  AppMessage.checkIssuesCount: "문제 {p0}개 · 문서 {p1}개 검사",
  AppMessage.checkStale: "내용이 변경되었습니다. 수정 전에 다시 검사하세요.",
  AppMessage.checkSummaryHint:
      "네트워크 요청 없이 로컬 링크와 참조를 검사합니다. 문제를 선택하면 원문으로 이동합니다.",
  AppMessage.checkError: "오류",
  AppMessage.checkWarning: "알림",
  AppMessage.checkUncertain: "확인 불가",
  AppMessage.checkMissingFile: "로컬 파일이 없습니다",
  AppMessage.checkCannotRead: "읽을 수 없거나 접근이 거부되었습니다",
  AppMessage.checkNeedsLocation: "상대 경로를 확인하려면 문서를 저장하세요",
  AppMessage.checkMissingAnchor: "대상 제목이 없습니다",
  AppMessage.checkMissingDefinition: "참조 정의가 없습니다",
  AppMessage.checkDuplicateDefinition: "참조 정의가 중복되었습니다",
  AppMessage.checkMissingFootnote: "각주 정의가 없습니다",
  AppMessage.checkDuplicateFootnote: "각주 정의가 중복되었습니다",
  AppMessage.checkDuplicateHeading: "제목이 중복되었습니다. 앵커를 확인하세요",
  AppMessage.checkLimit: "내용 또는 검사 한도에 도달했습니다. 검사가 완료되지 않았습니다",
};

const _deCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Dokumentprüfung",
  AppMessage.checkWorkspace: "Arbeitsbereich prüfen",
  AppMessage.checkAgain: "Erneut prüfen",
  AppMessage.checkInspecting: "Prüfung…",
  AppMessage.checkNoIssues: "Keine Probleme gefunden",
  AppMessage.checkIssuesCount: "{p0} Probleme · {p1} Dokumente geprüft",
  AppMessage.checkStale: "Inhalt geändert. Vor der Reparatur erneut prüfen.",
  AppMessage.checkSummaryHint:
      "Prüft lokale Links und Verweise ohne Netzwerkzugriff. Problem auswählen, um zur Quelle zu springen.",
  AppMessage.checkError: "Fehler",
  AppMessage.checkWarning: "Hinweis",
  AppMessage.checkUncertain: "Unklar",
  AppMessage.checkMissingFile: "Lokale Datei fehlt",
  AppMessage.checkCannotRead: "Nicht lesbar oder Zugriff verweigert",
  AppMessage.checkNeedsLocation:
      "Dokument zum Auflösen relativer Pfade speichern",
  AppMessage.checkMissingAnchor: "Zielüberschrift fehlt",
  AppMessage.checkMissingDefinition: "Verweisdefinition fehlt",
  AppMessage.checkDuplicateDefinition: "Doppelte Verweisdefinition",
  AppMessage.checkMissingFootnote: "Fußnotendefinition fehlt",
  AppMessage.checkDuplicateFootnote: "Doppelte Fußnotendefinition",
  AppMessage.checkDuplicateHeading: "Doppelte Überschrift; Anker prüfen",
  AppMessage.checkLimit:
      "Inhalts- oder Prüflimit erreicht; Prüfung unvollständig",
};

const _frCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Vérification du document",
  AppMessage.checkWorkspace: "Vérifier l’espace de travail",
  AppMessage.checkAgain: "Vérifier à nouveau",
  AppMessage.checkInspecting: "Vérification…",
  AppMessage.checkNoIssues: "Aucun problème détecté",
  AppMessage.checkIssuesCount: "{p0} problèmes · {p1} documents vérifiés",
  AppMessage.checkStale:
      "Contenu modifié. Vérifiez à nouveau avant de réparer.",
  AppMessage.checkSummaryHint:
      "Vérifie les liens locaux et les références sans accès réseau. Sélectionnez un problème pour le localiser.",
  AppMessage.checkError: "Erreur",
  AppMessage.checkWarning: "Attention",
  AppMessage.checkUncertain: "Indéterminé",
  AppMessage.checkMissingFile: "Fichier local introuvable",
  AppMessage.checkCannotRead: "Lecture impossible ou accès refusé",
  AppMessage.checkNeedsLocation:
      "Enregistrez le document pour résoudre les chemins relatifs",
  AppMessage.checkMissingAnchor: "Titre cible introuvable",
  AppMessage.checkMissingDefinition: "Définition de référence manquante",
  AppMessage.checkDuplicateDefinition: "Définition de référence en double",
  AppMessage.checkMissingFootnote: "Définition de note manquante",
  AppMessage.checkDuplicateFootnote: "Définition de note en double",
  AppMessage.checkDuplicateHeading: "Titre en double ; vérifiez son ancre",
  AppMessage.checkLimit:
      "Limite de contenu ou d’analyse atteinte ; vérification incomplète",
};

const _esCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Revisar documento",
  AppMessage.checkWorkspace: "Revisar espacio de trabajo",
  AppMessage.checkAgain: "Revisar de nuevo",
  AppMessage.checkInspecting: "Revisando…",
  AppMessage.checkNoIssues: "No se encontraron problemas",
  AppMessage.checkIssuesCount: "{p0} problemas · {p1} documentos revisados",
  AppMessage.checkStale:
      "El contenido cambió. Revise de nuevo antes de reparar.",
  AppMessage.checkSummaryHint:
      "Revisa enlaces locales y referencias sin usar la red. Seleccione un problema para localizarlo.",
  AppMessage.checkError: "Error",
  AppMessage.checkWarning: "Aviso",
  AppMessage.checkUncertain: "Sin confirmar",
  AppMessage.checkMissingFile: "Falta el archivo local",
  AppMessage.checkCannotRead: "No se puede leer o acceso denegado",
  AppMessage.checkNeedsLocation:
      "Guarde el documento para resolver rutas relativas",
  AppMessage.checkMissingAnchor: "Falta el encabezado de destino",
  AppMessage.checkMissingDefinition: "Falta la definición de referencia",
  AppMessage.checkDuplicateDefinition: "Definición de referencia duplicada",
  AppMessage.checkMissingFootnote: "Falta la definición de nota al pie",
  AppMessage.checkDuplicateFootnote: "Definición de nota al pie duplicada",
  AppMessage.checkDuplicateHeading: "Encabezado duplicado; revise el ancla",
  AppMessage.checkLimit:
      "Se alcanzó el límite de contenido o revisión; revisión incompleta",
};

const _ptBRCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Verificar documento",
  AppMessage.checkWorkspace: "Verificar espaço de trabalho",
  AppMessage.checkAgain: "Verificar novamente",
  AppMessage.checkInspecting: "Verificando…",
  AppMessage.checkNoIssues: "Nenhum problema encontrado",
  AppMessage.checkIssuesCount: "{p0} problemas · {p1} documentos verificados",
  AppMessage.checkStale:
      "Conteúdo alterado. Verifique novamente antes de corrigir.",
  AppMessage.checkSummaryHint:
      "Verifica links locais e referências sem acessar a rede. Selecione um problema para localizá-lo.",
  AppMessage.checkError: "Erro",
  AppMessage.checkWarning: "Aviso",
  AppMessage.checkUncertain: "Incerto",
  AppMessage.checkMissingFile: "Arquivo local ausente",
  AppMessage.checkCannotRead: "Não foi possível ler ou acesso negado",
  AppMessage.checkNeedsLocation:
      "Salve o documento para resolver caminhos relativos",
  AppMessage.checkMissingAnchor: "Título de destino ausente",
  AppMessage.checkMissingDefinition: "Definição de referência ausente",
  AppMessage.checkDuplicateDefinition: "Definição de referência duplicada",
  AppMessage.checkMissingFootnote: "Definição de nota de rodapé ausente",
  AppMessage.checkDuplicateFootnote: "Definição de nota de rodapé duplicada",
  AppMessage.checkDuplicateHeading: "Título duplicado; verifique a âncora",
  AppMessage.checkLimit:
      "Limite de conteúdo ou verificação atingido; verificação incompleta",
};

const _itCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Controlla documento",
  AppMessage.checkWorkspace: "Controlla area di lavoro",
  AppMessage.checkAgain: "Controlla di nuovo",
  AppMessage.checkInspecting: "Controllo…",
  AppMessage.checkNoIssues: "Nessun problema rilevato",
  AppMessage.checkIssuesCount: "{p0} problemi · {p1} documenti controllati",
  AppMessage.checkStale:
      "Contenuto modificato. Ricontrolla prima di correggere.",
  AppMessage.checkSummaryHint:
      "Controlla link locali e riferimenti senza rete. Seleziona un problema per individuarlo.",
  AppMessage.checkError: "Errore",
  AppMessage.checkWarning: "Avviso",
  AppMessage.checkUncertain: "Non verificabile",
  AppMessage.checkMissingFile: "File locale mancante",
  AppMessage.checkCannotRead: "Lettura impossibile o accesso negato",
  AppMessage.checkNeedsLocation:
      "Salva il documento per risolvere i percorsi relativi",
  AppMessage.checkMissingAnchor: "Titolo di destinazione mancante",
  AppMessage.checkMissingDefinition: "Definizione del riferimento mancante",
  AppMessage.checkDuplicateDefinition: "Definizione del riferimento duplicata",
  AppMessage.checkMissingFootnote: "Definizione della nota mancante",
  AppMessage.checkDuplicateFootnote: "Definizione della nota duplicata",
  AppMessage.checkDuplicateHeading: "Titolo duplicato; controlla l’ancora",
  AppMessage.checkLimit:
      "Limite di contenuto o analisi raggiunto; controllo incompleto",
};

const _ruCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Проверка документа",
  AppMessage.checkWorkspace: "Проверить рабочую область",
  AppMessage.checkAgain: "Проверить снова",
  AppMessage.checkInspecting: "Проверка…",
  AppMessage.checkNoIssues: "Проблем не найдено",
  AppMessage.checkIssuesCount: "Проблем: {p0} · Проверено документов: {p1}",
  AppMessage.checkStale:
      "Содержимое изменено. Повторите проверку перед исправлением.",
  AppMessage.checkSummaryHint:
      "Проверяет локальные ссылки без сетевых запросов. Выберите проблему для перехода к тексту.",
  AppMessage.checkError: "Ошибка",
  AppMessage.checkWarning: "Замечание",
  AppMessage.checkUncertain: "Не подтверждено",
  AppMessage.checkMissingFile: "Локальный файл отсутствует",
  AppMessage.checkCannotRead: "Ошибка чтения или доступ запрещён",
  AppMessage.checkNeedsLocation:
      "Сохраните документ для проверки относительных путей",
  AppMessage.checkMissingAnchor: "Целевой заголовок отсутствует",
  AppMessage.checkMissingDefinition: "Определение ссылки отсутствует",
  AppMessage.checkDuplicateDefinition: "Повторное определение ссылки",
  AppMessage.checkMissingFootnote: "Определение сноски отсутствует",
  AppMessage.checkDuplicateFootnote: "Повторное определение сноски",
  AppMessage.checkDuplicateHeading: "Повторный заголовок; проверьте якорь",
  AppMessage.checkLimit:
      "Достигнут предел объёма или проверки; проверка не завершена",
};

const _trCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Belge denetimi",
  AppMessage.checkWorkspace: "Çalışma alanını denetle",
  AppMessage.checkAgain: "Yeniden denetle",
  AppMessage.checkInspecting: "Denetleniyor…",
  AppMessage.checkNoIssues: "Sorun bulunamadı",
  AppMessage.checkIssuesCount: "{p0} sorun · {p1} belge denetlendi",
  AppMessage.checkStale: "İçerik değişti. Onarmadan önce yeniden denetleyin.",
  AppMessage.checkSummaryHint:
      "Yerel bağlantıları ağ isteği olmadan denetler. Metne gitmek için bir sorun seçin.",
  AppMessage.checkError: "Hata",
  AppMessage.checkWarning: "Uyarı",
  AppMessage.checkUncertain: "Belirsiz",
  AppMessage.checkMissingFile: "Yerel dosya eksik",
  AppMessage.checkCannotRead: "Okunamıyor veya erişim reddedildi",
  AppMessage.checkNeedsLocation: "Göreli yolları çözmek için belgeyi kaydedin",
  AppMessage.checkMissingAnchor: "Hedef başlık eksik",
  AppMessage.checkMissingDefinition: "Başvuru tanımı eksik",
  AppMessage.checkDuplicateDefinition: "Yinelenen başvuru tanımı",
  AppMessage.checkMissingFootnote: "Dipnot tanımı eksik",
  AppMessage.checkDuplicateFootnote: "Yinelenen dipnot tanımı",
  AppMessage.checkDuplicateHeading:
      "Yinelenen başlık; bağlantı hedefini denetleyin",
  AppMessage.checkLimit:
      "İçerik veya tarama sınırına ulaşıldı; denetim tamamlanmadı",
};

const _plCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Sprawdź dokument",
  AppMessage.checkWorkspace: "Sprawdź obszar roboczy",
  AppMessage.checkAgain: "Sprawdź ponownie",
  AppMessage.checkInspecting: "Sprawdzanie…",
  AppMessage.checkNoIssues: "Nie znaleziono problemów",
  AppMessage.checkIssuesCount: "{p0} problemów · sprawdzono {p1} dokumentów",
  AppMessage.checkStale: "Treść zmieniona. Sprawdź ponownie przed naprawą.",
  AppMessage.checkSummaryHint:
      "Sprawdza lokalne łącza bez dostępu do sieci. Wybierz problem, aby przejść do tekstu.",
  AppMessage.checkError: "Błąd",
  AppMessage.checkWarning: "Uwaga",
  AppMessage.checkUncertain: "Niepotwierdzone",
  AppMessage.checkMissingFile: "Brak pliku lokalnego",
  AppMessage.checkCannotRead: "Nie można odczytać lub odmowa dostępu",
  AppMessage.checkNeedsLocation:
      "Zapisz dokument, aby rozwiązać ścieżki względne",
  AppMessage.checkMissingAnchor: "Brak nagłówka docelowego",
  AppMessage.checkMissingDefinition: "Brak definicji odnośnika",
  AppMessage.checkDuplicateDefinition: "Powtórzona definicja odnośnika",
  AppMessage.checkMissingFootnote: "Brak definicji przypisu",
  AppMessage.checkDuplicateFootnote: "Powtórzona definicja przypisu",
  AppMessage.checkDuplicateHeading: "Powtórzony nagłówek; sprawdź kotwicę",
  AppMessage.checkLimit:
      "Osiągnięto limit treści lub skanowania; sprawdzanie niepełne",
};

const _idCheckTools = <AppMessage, String>{
  AppMessage.checkDocument: "Periksa dokumen",
  AppMessage.checkWorkspace: "Periksa ruang kerja",
  AppMessage.checkAgain: "Periksa lagi",
  AppMessage.checkInspecting: "Memeriksa…",
  AppMessage.checkNoIssues: "Tidak ditemukan masalah",
  AppMessage.checkIssuesCount: "{p0} masalah · {p1} dokumen diperiksa",
  AppMessage.checkStale: "Konten berubah. Periksa lagi sebelum memperbaiki.",
  AppMessage.checkSummaryHint:
      "Memeriksa tautan lokal dan referensi tanpa jaringan. Pilih masalah untuk menuju teks.",
  AppMessage.checkError: "Kesalahan",
  AppMessage.checkWarning: "Peringatan",
  AppMessage.checkUncertain: "Belum pasti",
  AppMessage.checkMissingFile: "File lokal tidak ditemukan",
  AppMessage.checkCannotRead: "Tidak dapat dibaca atau akses ditolak",
  AppMessage.checkNeedsLocation:
      "Simpan dokumen untuk menyelesaikan jalur relatif",
  AppMessage.checkMissingAnchor: "Judul tujuan tidak ditemukan",
  AppMessage.checkMissingDefinition: "Definisi referensi tidak ditemukan",
  AppMessage.checkDuplicateDefinition: "Definisi referensi duplikat",
  AppMessage.checkMissingFootnote: "Definisi catatan kaki tidak ditemukan",
  AppMessage.checkDuplicateFootnote: "Definisi catatan kaki duplikat",
  AppMessage.checkDuplicateHeading: "Judul duplikat; periksa jangkarnya",
  AppMessage.checkLimit:
      "Batas konten atau pemindaian tercapai; pemeriksaan belum lengkap",
};
