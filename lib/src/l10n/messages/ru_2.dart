part of '../message_catalog.dart';

const _ru2 = <AppMessage, String>{
  AppMessage.searchCaseSensitive: "Учитывать регистр",

  AppMessage.smartTyping: "Помощь при вводе",

  AppMessage.searchRegex: "Регулярное выражение",
  AppMessage.searchWholeWord: "Слово целиком",
  AppMessage.invalidSearchPattern: "Некорректное регулярное выражение",
  AppMessage.searchTooComplex: "Время поиска истекло; упростите выражение",

  AppMessage.quickOpenDocument: "Найти документ",
  AppMessage.noMatchingDocuments: "Документы не найдены",
  AppMessage.refineDocumentSearch: "Уточните имя файла или путь",

  AppMessage.imageResources: "Ресурсы изображений",
  AppMessage.error: "ошибка",
  AppMessage.escape: "Экранирование",
  AppMessage.exploreTheMarkdownSyntaxExamples:
      "Изучите примеры синтаксиса Markdown",
  AppMessage.export: "Экспорт",
  AppMessage.exportA4Info:
      "Страницы A4 с выделяемым и копируемым текстом, включая формулы, Mermaid и изображения.",
  AppMessage.exportComplete: "Экспорт завершён.",
  AppMessage.exportDataCannotBeEmpty: "Данные экспорта не могут быть пустыми",
  AppMessage.exportDocument: "Экспортировать документ",
  AppMessage.exportFileAccessFailed:
      "Нет доступа к изображению или месту назначения. Проверьте, что файл существует, права на папку и свободное место.\n{p0}",
  AppMessage.exportFormat: "Формат",
  AppMessage.exportHtml: "Экспорт HTML",
  AppMessage.exportIncomplete:
      "Экспорт не завершён. Ничего не записано. Проверьте изображения, формулы и синтаксис Mermaid. Для длинных документов выберите PDF.\n{p0}",
  AppMessage.exportNetworkImageFailed:
      "Не удалось скачать удалённое изображение. Проверьте соединение или используйте локальное изображение.",
  AppMessage.exportPathCannotBeTheSameAsSourceFile:
      "Путь экспорта не может совпадать с исходным файлом",
  AppMessage.exportPdf: "Экспорт PDF",
  AppMessage.exportTimedOutTryReducingTheNumberOfImagesOrDiagrams:
      "Время экспорта истекло. Попробуйте уменьшить количество изображений или диаграмм.",
  AppMessage.exportedToValue: "Экспортировано в {p0}",
  AppMessage.exportingDocument: "Экспорт документа…",
  AppMessage.file: "Файл",
  AppMessage.fileAlreadyExists: "Файл уже существует",
  AppMessage.fileChangedOnDisk: "Файл изменён на диске",
  AppMessage.fileChangedResolve: "Файл изменён · Устранить",
  AppMessage.fileDeleted: "Файл удалён",
  AppMessage.fileName: "Имя файла",
  AppMessage.fileOperationFailed: "Не удалось выполнить операцию с файлом",
  AppMessage.fileOperationFailedCheckTheLocationAndSystemDetailsBelow:
      "Не удалось выполнить операцию с файлом. Проверьте расположение и сведения о системе ниже.",
  AppMessage.fileOperationFailedValue:
      "Не удалось выполнить операцию с файлом: {p0}",
  AppMessage.files: "Файлы",
  AppMessage.find: "Найти",
  AppMessage.findAndReplace: "Найти и заменить",
  AppMessage.findAndReplace2: "Найти и заменить",
  AppMessage.findText: "Найти текст",
  AppMessage.flowchart: "Блок-схема",
  AppMessage.folderAccessGranted: "Доступ к папке предоставлен.",
  AppMessage.folderAccessIsRequiredAllowAccessToThisLocationAndRetry:
      "Требуется доступ к папке. Разрешите доступ к этому расположению и повторите.",
  AppMessage.folderAccessPurpose:
      "Marker нужен доступ к этой папке, чтобы читать изображения или создавать ресурсы рядом с вашим документом. Разрешите доступ, чтобы продолжить, или отмените, чтобы остановить операцию.\n{p0}",
  AppMessage.folderName: "Имя рабочей области",
  AppMessage.focusedMarkdown:
      "Сосредоточенная работа с Markdown и живой предпросмотр.",
  AppMessage.fontSize: "символы",
  AppMessage.footnote: "Сноска",
  AppMessage.fraction: "Дробь",
  AppMessage.ganttChart: "Диаграмма Ганта",
  AppMessage.general: "Общие",
  AppMessage.heading: "Заголовок",
  AppMessage.heading1: "Заголовок 1",
  AppMessage.heading2: "Заголовок 2",
  AppMessage.heading3: "Заголовок 3",
  AppMessage.heading4: "Заголовок 4",
  AppMessage.heading5: "Заголовок 5",
  AppMessage.heading6: "Заголовок 6",
  AppMessage.headings: "Заголовки",
  AppMessage.horizontalRule: "Горизонтальная линия",
  AppMessage.image: "Изображение",
  AppMessage.imageDescription: "Описание изображения",
  AppMessage.imageDimensionsAreTooLarge: "Размеры изображения слишком велики.",
  AppMessage.imageExceeds50MB: "Изображение превышает 50 МБ.",
  AppMessage.imageExceeds50MB2: "Изображение превышает 50 МБ.",
  AppMessage.imageExceedsSizeLimit: "Изображение превышает 25 МБ.",
  AppMessage.imageExceedsSizeLimitAt: "Изображение превышает 25 МБ: {p0}",
  AppMessage.imageNotFound: "Изображение не найдено",
  AppMessage.imageWidth: "Ширина изображения (px)",
  AppMessage.images: "Изображения",
  AppMessage.imagesInsertedOriginalsKept:
      "Вставлено изображений: {p0}. Оригиналы сохранены.",
  AppMessage.imagesOrganizedInTheEditorSaveTheDocument:
      "Изображения упорядочены в редакторе. Сохраните документ.",
  AppMessage.imagesOrganizedOriginalFilesKept:
      "Изображения упорядочены. Исходные файлы сохранены.",
  AppMessage.importCancelledOriginalImagesUnchanged:
      "Импорт отменён. Исходные изображения не изменены.",
  AppMessage.importImages: "Импорт изображений",
  AppMessage.importImagesCopyOriginals:
      "Импортировать изображения (копировать оригиналы)",
  AppMessage.importOrPasteImages:
      "Импортируйте изображения или вставьте снимок экрана.\nОригиналы сохраняются; папка ресурсов создаётся при необходимости.",
  AppMessage.importStoppedImagesInserted:
      "Импорт остановлен. Вставлено изображений: {p0}.",
  AppMessage.importedACopyEditsWillNotChangeTheOriginalFile:
      "Импортирована копия. Изменения не затронут исходный файл.",
  AppMessage.importingImages: "Импорт изображений",
  AppMessage.indentEditor: "Увеличить отступ (редактор)",
  AppMessage.indentedCode: "Код с отступом",
  AppMessage.inlineCode: "Встроенный код",
  AppMessage.inlineEquation: "Встроенное уравнение",
  AppMessage.inlineMath: "Встроенная формула",
  AppMessage.insertAtCursor: "Вставить в позицию курсора",
  AppMessage.insertAtCursorKeepEditing:
      "Вставить в позицию курсора · Продолжить редактирование",
  AppMessage.insertWebImage: "Вставить веб-изображение…",
  AppMessage.insertWebImage2: "Вставить веб-изображение",
  AppMessage.integral: "Интеграл",
  AppMessage.interfaceLanguage: "Язык",
  AppMessage.invalidDocumentName: "Недопустимое имя документа.",
  AppMessage.invalidImageExportDimensions:
      "Неверные размеры изображения или документ слишком длинный.",
  AppMessage.invalidImageUsePNGJPEGGIFWebPOrBMP:
      "Недопустимое изображение; используйте PNG, JPEG, GIF, WebP или BMP.",
  AppMessage.invalidReleaseInfo:
      "Неверные сведения о выпуске. Повторите позже.",
  AppMessage.italic: "Курсив",
  AppMessage.keepAddressesAndContinue: "Сохранить адреса и продолжить",
  AppMessage.keyboardShortcuts: "Сочетания клавиш",
  AppMessage.language: "Язык",
  AppMessage.languageEn: "Английский",
  AppMessage.languageZh: "Китайский",
  AppMessage.limit: "Предел",
  AppMessage.lineBreak: "Разрыв строки",
  AppMessage.link: "Ссылка",
  AppMessage.linkOriginalLocation: "Связать исходное расположение…",
  AppMessage.linkText: "Текст ссылки",
  AppMessage.linkedUrl: "Связанный URL",
  AppMessage.linksAndExtensions: "Ссылки и расширения",
  AppMessage.listItem: "Элемент списка",
  AppMessage.listsAndBlocks: "Списки и блоки",
  AppMessage.lnValueColValue: "Стр. {p0}, Стлб. {p1}",
  AppMessage.loadDiskVersion: "Загрузить версию с диска",
  AppMessage.loadingVersion: "Загрузка версии…",
  AppMessage.localImages: "Локальные изображения",
  AppMessage.locateImage: "Найти изображение",
  AppMessage.locateImage2: "Найти изображение…",
  AppMessage.locateInEditor: "Найти в редакторе",
  AppMessage.location: "Расположение",
};
