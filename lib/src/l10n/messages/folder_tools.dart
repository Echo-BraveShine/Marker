part of '../message_catalog.dart';

const _zhFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "重新选择",
  AppMessage.createMatchingFolder: "创建同名工作区",
  AppMessage.chooseSaveFolder: "选择保存工作区…",
  AppMessage.createDocument: "创建",
  AppMessage.appDocuments: "APP 文档",
  AppMessage.createInFolder: "新建于：{p0}",
  AppMessage.moveDocument: "移动文档",
  AppMessage.confirmDocumentChange: "确认文档变更",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\n同步图片资源，并更新 {p2} 篇文档中的引用。",

  AppMessage.moveWorkspaceFolder: "移动工作区",
  AppMessage.chooseWorkspaceDestination: "选择目标工作区",
  AppMessage.confirmFolderChange: "确认工作区变更",
  AppMessage.folderChangeDescription: "{p0}\n→ {p1}\n\n更新 {p2} 篇文档中的相对链接。",
  AppMessage.deleteWorkspaceFolder: "删除工作区",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\n包含 {p1} 个条目，有 {p2} 处外部 Markdown 引用。删除后这些引用可能失效。",
  AppMessage.folderUnsupportedReferences: "存在无法安全更新的链接或符号链接，未执行变更。",
  AppMessage.folderInvalidDestination: "请选择工作区内且不位于原工作区内部的目标位置。",
  AppMessage.folderTooLarge: "工作区过大，暂无法安全完成此操作，请缩小工作区。",
  AppMessage.folderRollbackFailed: "操作未完成，部分内容无法回退。请先检查此位置：{p0}",
  AppMessage.folderPermanentDelete: "将永久删除此工作区及其全部内容，无法撤销。",
  AppMessage.folderTrashDelete: "将把此工作区及其全部内容移至系统废纸篓。",
};

const _enFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Choose again",
  AppMessage.createMatchingFolder: "Create a workspace with the same name",
  AppMessage.chooseSaveFolder: "Choose save workspace…",
  AppMessage.createDocument: "Create",
  AppMessage.appDocuments: "App documents",
  AppMessage.createInFolder: "Create in: {p0}",
  AppMessage.moveDocument: "Move document",
  AppMessage.confirmDocumentChange: "Confirm document change",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nMove managed images and update references in {p2} documents.",

  AppMessage.moveWorkspaceFolder: "Move workspace",
  AppMessage.chooseWorkspaceDestination: "Choose destination workspace",
  AppMessage.confirmFolderChange: "Confirm workspace change",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nUpdate relative links in {p2} documents.",
  AppMessage.deleteWorkspaceFolder: "Delete workspace",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nContains {p1} entries with {p2} external Markdown references. These references may break after deletion.",
  AppMessage.folderUnsupportedReferences:
      "Some links or symbolic links cannot be updated safely. No changes were made.",
  AppMessage.folderInvalidDestination:
      "Choose a destination inside the workspace and outside the source workspace.",
  AppMessage.folderTooLarge:
      "The workspace is too large for this operation. Choose a smaller workspace.",
  AppMessage.folderRollbackFailed:
      "The operation failed and some changes could not be rolled back. Inspect: {p0}",
  AppMessage.folderPermanentDelete:
      "This permanently deletes the workspace and all its contents. This cannot be undone.",
  AppMessage.folderTrashDelete:
      "The workspace and all its contents will be moved to the system Trash.",
};

const _zhHantFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "重新選擇",
  AppMessage.createMatchingFolder: "建立同名工作區",
  AppMessage.chooseSaveFolder: "選擇儲存工作區…",
  AppMessage.createDocument: "建立",
  AppMessage.appDocuments: "APP 文件",
  AppMessage.createInFolder: "新增於：{p0}",
  AppMessage.moveDocument: "移動文件",
  AppMessage.confirmDocumentChange: "確認文件變更",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\n同步圖片資源，並更新 {p2} 篇文件中的引用。",

  AppMessage.moveWorkspaceFolder: "移動工作區",
  AppMessage.chooseWorkspaceDestination: "選擇目標工作區",
  AppMessage.confirmFolderChange: "確認工作區變更",
  AppMessage.folderChangeDescription: "{p0}\n→ {p1}\n\n更新 {p2} 篇文件中的相對連結。",
  AppMessage.deleteWorkspaceFolder: "刪除工作區",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\n包含 {p1} 個項目，有 {p2} 處外部 Markdown 引用。刪除後這些引用可能失效。",
  AppMessage.folderUnsupportedReferences: "存在無法安全更新的連結或符號連結，未執行變更。",
  AppMessage.folderInvalidDestination: "請選擇工作區內且不位於原工作區內部的目標位置。",
  AppMessage.folderTooLarge: "工作區過大，請縮小工作區後再試。",
  AppMessage.folderRollbackFailed: "操作未完成，部分內容無法還原。請檢查：{p0}",
  AppMessage.folderPermanentDelete: "將永久刪除此工作區及其全部內容，無法復原。",
  AppMessage.folderTrashDelete: "將把此工作區及其全部內容移至系統垃圾桶。",
};

const _jaFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "選び直す",
  AppMessage.createMatchingFolder: "同名のワークスペースを作成",
  AppMessage.chooseSaveFolder: "ワークスペースを選択…",
  AppMessage.createDocument: "作成",
  AppMessage.appDocuments: "アプリ内文書",
  AppMessage.createInFolder: "作成先：{p0}",
  AppMessage.moveDocument: "文書を移動",
  AppMessage.confirmDocumentChange: "文書の変更を確認",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\n画像を移動し、{p2} 件の文書の参照を更新します。",

  AppMessage.moveWorkspaceFolder: "ワークスペースを移動",
  AppMessage.chooseWorkspaceDestination: "移動先を選択",
  AppMessage.confirmFolderChange: "ワークスペースの変更を確認",
  AppMessage.folderChangeDescription: "{p0}\n→ {p1}\n\n{p2} 件の文書の相対リンクを更新します。",
  AppMessage.deleteWorkspaceFolder: "ワークスペースを削除",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\n{p1} 個の項目と {p2} 件の外部 Markdown 参照があります。削除後、参照が無効になる場合があります。",
  AppMessage.folderUnsupportedReferences:
      "安全に更新できないリンクまたはシンボリックリンクがあります。変更していません。",
  AppMessage.folderInvalidDestination: "ワークスペース内で、移動元の外側にある場所を選択してください。",
  AppMessage.folderTooLarge: "ワークスペースが大きすぎます。対象を絞ってください。",
  AppMessage.folderRollbackFailed: "一部の変更を元に戻せませんでした。確認してください：{p0}",
  AppMessage.folderPermanentDelete: "ワークスペースとすべての内容を完全に削除します。元に戻せません。",
  AppMessage.folderTrashDelete: "ワークスペースとすべての内容をごみ箱に移動します。",
};

const _koFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "다시 선택",
  AppMessage.createMatchingFolder: "같은 이름의 작업 공간 만들기",
  AppMessage.chooseSaveFolder: "저장 작업 공간 선택…",
  AppMessage.createDocument: "만들기",
  AppMessage.appDocuments: "앱 문서",
  AppMessage.createInFolder: "생성 위치: {p0}",
  AppMessage.moveDocument: "문서 이동",
  AppMessage.confirmDocumentChange: "문서 변경 확인",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\n이미지를 이동하고 문서 {p2}개의 참조를 업데이트합니다.",

  AppMessage.moveWorkspaceFolder: "작업 공간 이동",
  AppMessage.chooseWorkspaceDestination: "대상 작업 공간 선택",
  AppMessage.confirmFolderChange: "작업 공간 변경 확인",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\n문서 {p2}개의 상대 링크를 업데이트합니다.",
  AppMessage.deleteWorkspaceFolder: "작업 공간 삭제",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\n항목 {p1}개, 외부 Markdown 참조 {p2}개가 있습니다. 삭제하면 참조가 끊어질 수 있습니다.",
  AppMessage.folderUnsupportedReferences:
      "일부 링크 또는 심볼릭 링크를 안전하게 변경할 수 없어 변경하지 않았습니다.",
  AppMessage.folderInvalidDestination: "작업 공간 안에서 원본 작업 공간 밖의 위치를 선택하세요.",
  AppMessage.folderTooLarge: "작업 공간이 너무 큽니다. 더 작은 작업 공간을 선택하세요.",
  AppMessage.folderRollbackFailed: "일부 변경을 되돌리지 못했습니다. 확인하세요: {p0}",
  AppMessage.folderPermanentDelete: "작업 공간와 모든 내용을 영구 삭제합니다. 되돌릴 수 없습니다.",
  AppMessage.folderTrashDelete: "작업 공간와 모든 내용을 시스템 휴지통으로 이동합니다.",
};

const _deFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Neu auswählen",
  AppMessage.createMatchingFolder: "Gleichnamigen Arbeitsbereich erstellen",
  AppMessage.chooseSaveFolder: "Speicherordner wählen…",
  AppMessage.createDocument: "Erstellen",
  AppMessage.appDocuments: "App-Dokumente",
  AppMessage.createInFolder: "Erstellen in: {p0}",
  AppMessage.moveDocument: "Dokument verschieben",
  AppMessage.confirmDocumentChange: "Dokumentänderung bestätigen",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nBilder verschieben und Verweise in {p2} Dokumenten aktualisieren.",

  AppMessage.moveWorkspaceFolder: "Arbeitsbereich verschieben",
  AppMessage.chooseWorkspaceDestination: "Zielordner wählen",
  AppMessage.confirmFolderChange: "Arbeitsbereichänderung bestätigen",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nRelative Links in {p2} Dokumenten aktualisieren.",
  AppMessage.deleteWorkspaceFolder: "Arbeitsbereich löschen",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nEnthält {p1} Einträge und {p2} externe Markdown-Verweise. Diese können nach dem Löschen ungültig sein.",
  AppMessage.folderUnsupportedReferences:
      "Einige Links oder symbolische Links lassen sich nicht sicher ändern. Keine Änderungen vorgenommen.",
  AppMessage.folderInvalidDestination:
      "Wählen Sie ein Ziel im Arbeitsbereich außerhalb des Quellordners.",
  AppMessage.folderTooLarge:
      "Der Arbeitsbereich ist zu groß. Wählen Sie einen kleineren.",
  AppMessage.folderRollbackFailed:
      "Einige Änderungen konnten nicht rückgängig gemacht werden. Prüfen Sie: {p0}",
  AppMessage.folderPermanentDelete:
      "Arbeitsbereich und gesamter Inhalt werden unwiderruflich gelöscht.",
  AppMessage.folderTrashDelete:
      "Arbeitsbereich und gesamter Inhalt werden in den Systempapierkorb verschoben.",
};

const _frFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Choisir à nouveau",
  AppMessage.createMatchingFolder: "Créer un espace de travail du même nom",
  AppMessage.chooseSaveFolder: "Choisir le espace de travail…",
  AppMessage.createDocument: "Créer",
  AppMessage.appDocuments: "Documents de l’application",
  AppMessage.createInFolder: "Créer dans : {p0}",
  AppMessage.moveDocument: "Déplacer le document",
  AppMessage.confirmDocumentChange: "Confirmer la modification",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nDéplacer les images et mettre à jour les références dans {p2} documents.",

  AppMessage.moveWorkspaceFolder: "Déplacer le espace de travail",
  AppMessage.chooseWorkspaceDestination:
      "Choisir le espace de travail de destination",
  AppMessage.confirmFolderChange: "Confirmer la modification",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nMettre à jour les liens relatifs dans {p2} documents.",
  AppMessage.deleteWorkspaceFolder: "Supprimer le espace de travail",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nContient {p1} éléments et {p2} références Markdown externes. Elles peuvent devenir invalides après suppression.",
  AppMessage.folderUnsupportedReferences:
      "Certains liens ou liens symboliques ne peuvent pas être modifiés en toute sécurité. Aucun changement effectué.",
  AppMessage.folderInvalidDestination:
      "Choisissez une destination dans l’espace de travail, hors du espace de travail source.",
  AppMessage.folderTooLarge:
      "L’espace de travail est trop volumineux. Choisissez-en un plus petit.",
  AppMessage.folderRollbackFailed:
      "Certaines modifications n’ont pas pu être annulées. Vérifiez : {p0}",
  AppMessage.folderPermanentDelete:
      "Le espace de travail et tout son contenu seront supprimés définitivement. Cette action est irréversible.",
  AppMessage.folderTrashDelete:
      "Le espace de travail et tout son contenu seront déplacés dans la corbeille système.",
};

const _esFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Volver a elegir",
  AppMessage.createMatchingFolder:
      "Crear un espacio de trabajo con el mismo nombre",
  AppMessage.chooseSaveFolder: "Elegir espacio de trabajo de destino…",
  AppMessage.createDocument: "Crear",
  AppMessage.appDocuments: "Documentos de la app",
  AppMessage.createInFolder: "Crear en: {p0}",
  AppMessage.moveDocument: "Mover documento",
  AppMessage.confirmDocumentChange: "Confirmar cambio del documento",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nMover imágenes y actualizar referencias en {p2} documentos.",

  AppMessage.moveWorkspaceFolder: "Mover espacio de trabajo",
  AppMessage.chooseWorkspaceDestination: "Elegir espacio de trabajo de destino",
  AppMessage.confirmFolderChange: "Confirmar cambio de espacio de trabajo",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nActualizar enlaces relativos en {p2} documentos.",
  AppMessage.deleteWorkspaceFolder: "Eliminar espacio de trabajo",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nContiene {p1} elementos y {p2} referencias Markdown externas. Pueden dejar de funcionar tras eliminarla.",
  AppMessage.folderUnsupportedReferences:
      "Algunos enlaces o enlaces simbólicos no pueden actualizarse de forma segura. No se realizaron cambios.",
  AppMessage.folderInvalidDestination:
      "Elige un destino dentro del espacio de trabajo y fuera de el espacio de trabajo de origen.",
  AppMessage.folderTooLarge:
      "El espacio de trabajo es demasiado grande. Elige uno más pequeño.",
  AppMessage.folderRollbackFailed:
      "No se pudieron revertir algunos cambios. Revisa: {p0}",
  AppMessage.folderPermanentDelete:
      "Se eliminarán permanentemente el espacio de trabajo y todo su contenido. No se puede deshacer.",
  AppMessage.folderTrashDelete:
      "La espacio de trabajo y todo su contenido se moverán a la papelera del sistema.",
};

const _ptBRFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Selecionar novamente",
  AppMessage.createMatchingFolder:
      "Criar umo espaço de trabalho com o mesmo nome",
  AppMessage.chooseSaveFolder: "Escolher espaço de trabalho de destino…",
  AppMessage.createDocument: "Criar",
  AppMessage.appDocuments: "Documentos do app",
  AppMessage.createInFolder: "Criar em: {p0}",
  AppMessage.moveDocument: "Mover documento",
  AppMessage.confirmDocumentChange: "Confirmar alteração do documento",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nMover imagens e atualizar referências em {p2} documentos.",

  AppMessage.moveWorkspaceFolder: "Mover espaço de trabalho",
  AppMessage.chooseWorkspaceDestination:
      "Escolher espaço de trabalho de destino",
  AppMessage.confirmFolderChange: "Confirmar alteração do espaço de trabalho",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nAtualizar links relativos em {p2} documentos.",
  AppMessage.deleteWorkspaceFolder: "Excluir espaço de trabalho",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nContém {p1} itens e {p2} referências Markdown externas. Elas podem deixar de funcionar após a exclusão.",
  AppMessage.folderUnsupportedReferences:
      "Alguns links ou links simbólicos não podem ser atualizados com segurança. Nada foi alterado.",
  AppMessage.folderInvalidDestination:
      "Escolha um destino dentro da área de trabalho e fora do espaço de trabalho de origem.",
  AppMessage.folderTooLarge:
      "A área de trabalho é muito grande. Escolha uma menor.",
  AppMessage.folderRollbackFailed:
      "Não foi possível reverter algumas alterações. Verifique: {p0}",
  AppMessage.folderPermanentDelete:
      "A espaço de trabalho e todo o conteúdo serão excluídos permanentemente. Não é possível desfazer.",
  AppMessage.folderTrashDelete:
      "A espaço de trabalho e todo o conteúdo serão movidos para a lixeira do sistema.",
};

const _itFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Scegli di nuovo",
  AppMessage.createMatchingFolder: "Crea un’area di lavoro con lo stesso nome",
  AppMessage.chooseSaveFolder: "Scegli area di lavoro di destinazione…",
  AppMessage.createDocument: "Crea",
  AppMessage.appDocuments: "Documenti dell’app",
  AppMessage.createInFolder: "Crea in: {p0}",
  AppMessage.moveDocument: "Sposta documento",
  AppMessage.confirmDocumentChange: "Conferma modifica del documento",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nSposta le immagini e aggiorna i riferimenti in {p2} documenti.",

  AppMessage.moveWorkspaceFolder: "Sposta area di lavoro",
  AppMessage.chooseWorkspaceDestination:
      "Scegli area di lavoro di destinazione",
  AppMessage.confirmFolderChange: "Conferma modifica dell’area di lavoro",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nAggiorna i collegamenti relativi in {p2} documenti.",
  AppMessage.deleteWorkspaceFolder: "Elimina area di lavoro",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nContiene {p1} elementi e {p2} riferimenti Markdown esterni, che potrebbero non funzionare dopo l’eliminazione.",
  AppMessage.folderUnsupportedReferences:
      "Alcuni collegamenti o collegamenti simbolici non possono essere aggiornati in sicurezza. Nessuna modifica eseguita.",
  AppMessage.folderInvalidDestination:
      "Scegli una destinazione nell’area di lavoro, fuori dall’area di lavoro di origine.",
  AppMessage.folderTooLarge:
      "L’area di lavoro è troppo grande. Scegline una più piccola.",
  AppMessage.folderRollbackFailed:
      "Impossibile annullare alcune modifiche. Controlla: {p0}",
  AppMessage.folderPermanentDelete:
      "La area di lavoro e tutto il contenuto saranno eliminati definitivamente. Impossibile annullare.",
  AppMessage.folderTrashDelete:
      "La area di lavoro e tutto il contenuto saranno spostati nel Cestino di sistema.",
};

const _ruFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Выбрать снова",
  AppMessage.createMatchingFolder: "Создать рабочую область с таким же именем",
  AppMessage.chooseSaveFolder: "Выбрать рабочую область сохранения…",
  AppMessage.createDocument: "Создать",
  AppMessage.appDocuments: "Документы приложения",
  AppMessage.createInFolder: "Создать в: {p0}",
  AppMessage.moveDocument: "Переместить документ",
  AppMessage.confirmDocumentChange: "Подтвердить изменение документа",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nПереместить изображения и обновить ссылки в {p2} документах.",

  AppMessage.moveWorkspaceFolder: "Переместить рабочую область",
  AppMessage.chooseWorkspaceDestination: "Выбрать рабочую область назначения",
  AppMessage.confirmFolderChange: "Подтвердить изменение рабочей области",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nОбновить относительные ссылки в {p2} документах.",
  AppMessage.deleteWorkspaceFolder: "Удалить рабочую область",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nСодержит {p1} элементов и {p2} внешних ссылок Markdown. После удаления они могут перестать работать.",
  AppMessage.folderUnsupportedReferences:
      "Некоторые ссылки или символические ссылки нельзя безопасно обновить. Изменений нет.",
  AppMessage.folderInvalidDestination:
      "Выберите место внутри рабочей рабочей области, но вне исходной рабочей области.",
  AppMessage.folderTooLarge:
      "Рабочая рабочая область слишком велика. Выберите меньшую рабочую область.",
  AppMessage.folderRollbackFailed:
      "Не удалось отменить часть изменений. Проверьте: {p0}",
  AppMessage.folderPermanentDelete:
      "Рабочая область и всё её содержимое будут удалены навсегда. Отменить невозможно.",
  AppMessage.folderTrashDelete:
      "Рабочая область и всё её содержимое будут перемещены в системную корзину.",
};

const _trFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Yeniden seç",
  AppMessage.createMatchingFolder: "Aynı adlı çalışma alanı oluştur",
  AppMessage.chooseSaveFolder: "Kayıt çalışma alanıünü seç…",
  AppMessage.createDocument: "Oluştur",
  AppMessage.appDocuments: "Uygulama belgeleri",
  AppMessage.createInFolder: "Oluşturma konumu: {p0}",
  AppMessage.moveDocument: "Belgeyi taşı",
  AppMessage.confirmDocumentChange: "Belge değişikliğini onayla",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nGörselleri taşı ve {p2} belgedeki başvuruları güncelle.",

  AppMessage.moveWorkspaceFolder: "Çalışma alanıü taşı",
  AppMessage.chooseWorkspaceDestination: "Hedef çalışma alanıü seç",
  AppMessage.confirmFolderChange: "Çalışma alanı değişikliğini onayla",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\n{p2} belgedeki göreli bağlantıları güncelle.",
  AppMessage.deleteWorkspaceFolder: "Çalışma alanıü sil",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\n{p1} öğe ve {p2} harici Markdown başvurusu içerir. Silme işleminden sonra başvurular bozulabilir.",
  AppMessage.folderUnsupportedReferences:
      "Bazı bağlantılar veya sembolik bağlantılar güvenle güncellenemiyor. Değişiklik yapılmadı.",
  AppMessage.folderInvalidDestination:
      "Çalışma alanı içinde, kaynak çalışma alanıün dışında bir hedef seçin.",
  AppMessage.folderTooLarge:
      "Çalışma alanı çok büyük. Daha küçük bir alan seçin.",
  AppMessage.folderRollbackFailed:
      "Bazı değişiklikler geri alınamadı. Kontrol edin: {p0}",
  AppMessage.folderPermanentDelete:
      "Çalışma alanı ve tüm içeriği kalıcı olarak silinir. Bu işlem geri alınamaz.",
  AppMessage.folderTrashDelete:
      "Çalışma alanı ve tüm içeriği sistem çöp kutusuna taşınır.",
};

const _plFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Wybierz ponownie",
  AppMessage.createMatchingFolder: "Utwórz obszar roboczy o tej samej nazwie",
  AppMessage.chooseSaveFolder: "Wybierz obszar roboczy zapisu…",
  AppMessage.createDocument: "Utwórz",
  AppMessage.appDocuments: "Dokumenty aplikacji",
  AppMessage.createInFolder: "Utwórz w: {p0}",
  AppMessage.moveDocument: "Przenieś dokument",
  AppMessage.confirmDocumentChange: "Potwierdź zmianę dokumentu",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nPrzenieś obrazy i zaktualizuj odnośniki w {p2} dokumentach.",

  AppMessage.moveWorkspaceFolder: "Przenieś obszar roboczy",
  AppMessage.chooseWorkspaceDestination: "Wybierz obszar roboczy docelowy",
  AppMessage.confirmFolderChange: "Potwierdź zmianę obszaru roboczego",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nZaktualizuj odnośniki względne w {p2} dokumentach.",
  AppMessage.deleteWorkspaceFolder: "Usuń obszar roboczy",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nZawiera {p1} elementów i {p2} zewnętrznych odwołań Markdown. Po usunięciu mogą przestać działać.",
  AppMessage.folderUnsupportedReferences:
      "Nie można bezpiecznie zmienić części odnośników lub dowiązań symbolicznych. Nie wprowadzono zmian.",
  AppMessage.folderInvalidDestination:
      "Wybierz miejsce wewnątrz obszaru roboczego, poza obszar roboczyem źródłowym.",
  AppMessage.folderTooLarge: "Obszar roboczy jest zbyt duży. Wybierz mniejszy.",
  AppMessage.folderRollbackFailed:
      "Nie udało się cofnąć części zmian. Sprawdź: {p0}",
  AppMessage.folderPermanentDelete:
      "Obszar roboczy i cała jego zawartość zostaną trwale usunięte. Tej operacji nie można cofnąć.",
  AppMessage.folderTrashDelete:
      "Obszar roboczy i cała jego zawartość zostaną przeniesione do kosza systemowego.",
};

const _idFolderTools = <AppMessage, String>{
  AppMessage.reselectWorkspace: "Pilih ulang",
  AppMessage.createMatchingFolder: "Buat ruang kerja dengan nama yang sama",
  AppMessage.chooseSaveFolder: "Pilih ruang kerja penyimpanan…",
  AppMessage.createDocument: "Buat",
  AppMessage.appDocuments: "Dokumen aplikasi",
  AppMessage.createInFolder: "Buat di: {p0}",
  AppMessage.moveDocument: "Pindahkan dokumen",
  AppMessage.confirmDocumentChange: "Konfirmasi perubahan dokumen",
  AppMessage.documentChangeDescription:
      "{p0}\n→ {p1}\n\nPindahkan gambar dan perbarui referensi dalam {p2} dokumen.",

  AppMessage.moveWorkspaceFolder: "Pindahkan ruang kerja",
  AppMessage.chooseWorkspaceDestination: "Pilih ruang kerja tujuan",
  AppMessage.confirmFolderChange: "Konfirmasi perubahan ruang kerja",
  AppMessage.folderChangeDescription:
      "{p0}\n→ {p1}\n\nPerbarui tautan relatif dalam {p2} dokumen.",
  AppMessage.deleteWorkspaceFolder: "Hapus ruang kerja",
  AppMessage.deleteWorkspaceFolderDescription:
      "{p0}\n\nBerisi {p1} item dan {p2} referensi Markdown eksternal. Referensi dapat rusak setelah penghapusan.",
  AppMessage.folderUnsupportedReferences:
      "Sebagian tautan atau tautan simbolis tidak dapat diperbarui dengan aman. Tidak ada perubahan.",
  AppMessage.folderInvalidDestination:
      "Pilih tujuan di dalam ruang kerja dan di luar ruang kerja sumber.",
  AppMessage.folderTooLarge:
      "Ruang kerja terlalu besar. Pilih ruang kerja yang lebih kecil.",
  AppMessage.folderRollbackFailed:
      "Sebagian perubahan tidak dapat dibatalkan. Periksa: {p0}",
  AppMessage.folderPermanentDelete:
      "Ruang kerja dan seluruh isinya akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.",
  AppMessage.folderTrashDelete:
      "Ruang kerja dan seluruh isinya akan dipindahkan ke Sampah sistem.",
};
