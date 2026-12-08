part of '../message_catalog.dart';

const _pl2 = <AppMessage, String>{
  AppMessage.searchCaseSensitive: "Uwzględnij wielkość liter",

  AppMessage.smartTyping: "Inteligentne pisanie",

  AppMessage.searchRegex: "Wyrażenie regularne",
  AppMessage.searchWholeWord: "Całe słowo",
  AppMessage.invalidSearchPattern: "Nieprawidłowe wyrażenie regularne",
  AppMessage.searchTooComplex: "Limit czasu wyszukiwania; uprość wyrażenie",

  AppMessage.quickOpenDocument: "Znajdź dokument",
  AppMessage.noMatchingDocuments: "Brak pasujących dokumentów",
  AppMessage.refineDocumentSearch: "Sprecyzuj nazwę lub ścieżkę",

  AppMessage.imageResources: "Zasoby obrazów",
  AppMessage.versionAvailable: "jest dostępna",
  AppMessage.requestLimited: "Liczba żądań ograniczona. Spróbuj później.",
  AppMessage.cannotConnect:
      "Nie można połączyć. Sprawdź połączenie i spróbuj ponownie.",
  AppMessage.cannotReadVersion:
      "Nie można odczytać zainstalowanej wersji. Spróbuj ponownie.",
  AppMessage.invalidReleaseInfo:
      "Nieprawidłowe informacje o wydaniu. Spróbuj później.",
  AppMessage.checkFailed:
      "Sprawdzanie nie powiodło się. Spróbuj ponownie lub odwiedź stronę wydań.",
  AppMessage.viewAndDownload: "Zobacz i pobierz",
  AppMessage.releases: "Wydania",
  AppMessage.saveFailed: "Zapisywanie nie powiodło się",
  AppMessage.retry: "Ponów",
  AppMessage.yourEditsAreKeptAsADraftCheckFolderAccessAndFreeSpace:
      "Twoje zmiany są zachowane jako wersja robocza. Sprawdź dostęp do folderu i wolne miejsce.",
  AppMessage.exportComplete: "Eksport zakończony.",
  AppMessage.exportedToValue: "Wyeksportowano do {p0}",
  AppMessage.remainingWorkStopped: "Pozostała praca zatrzymana",
  AppMessage.thisFileIsAlreadyOpen: "Ten plik jest już otwarty",
  AppMessage.openedTheExistingFileWithoutOverwritingIt:
      "Otwarto istniejący plik bez nadpisywania go.",
  AppMessage.lnValueColValue: "Wiersz {p0}, kol. {p1}",
  AppMessage.characters: "znaków",
  AppMessage.unsavedDraftsRestored: "Przywrócono niezapisane wersje robocze.",
  AppMessage.draftNotSavedToFile: "Wersja robocza · Nie zapisano do pliku",
  AppMessage.saving: "Zapisywanie…",
  AppMessage.saveFailedRetry: "Zapisywanie nie powiodło się · Ponów",
  AppMessage.fileChangedResolve: "Plik zmieniony · Rozwiąż",
  AppMessage.fileDeleted: "Plik usunięty",
  AppMessage.pendingSave: "Oczekuje na zapis…",
  AppMessage.saved: "Zapisano",
  AppMessage.fileChangedOnDisk: "Plik zmieniony na dysku",
  AppMessage.loadDiskVersion: "Wczytaj wersję z dysku",
  AppMessage.overwriteWithMyVersion: "Nadpisz moją wersją",
  AppMessage.autosavePausedYourEditsArePreservedAsADraft:
      "Autozapis wstrzymany. Twoje zmiany są zachowane jako wersja robocza.",
  AppMessage.sentToTheSelectedApp: "Wysłano do wybranej aplikacji.",
  AppMessage.images: "Obrazy",
  AppMessage.addImage: "Dodaj obraz",
  AppMessage.takePhoto: "Zrób zdjęcie",
  AppMessage.chooseFromPhotos: "Wybierz ze Zdjęć",
  AppMessage.allowMarkerToAccessCameraOrPhotosInSystemSettings:
      "Zezwól Markerowi na dostęp do Aparatu lub Zdjęć w ustawieniach systemowych.",
  AppMessage.saveInMarker: "Zapisz w Marker",
  AppMessage.fileName: "Nazwa pliku",
  AppMessage.enterAFileNameWithoutSlashes:
      "Wprowadź nazwę pliku bez ukośników.",
  AppMessage.fileAlreadyExists: "Plik już istnieje",
  AppMessage.replaceExistingFile: "Zastąp istniejący plik",
  AppMessage.cannotImportFileValue: "Nie można zaimportować pliku: {p0}",
  AppMessage.valueFileSCouldNotBeImportedTheOtherDocumentsAreOpen:
      "Nie udało się zaimportować plików: {p0}. Pozostałe dokumenty są otwarte.",
  AppMessage.openedDocumentMissingImages:
      "Dokument otwarto z brakującymi obrazami. Zaimportuj ZIP zawierający dokument i obrazy.",
  AppMessage.openedTheExistingCopyInMarker:
      "Otwarto istniejącą kopię w Markerze.",
  AppMessage.importedACopyEditsWillNotChangeTheOriginalFile:
      "Zaimportowano kopię. Zmiany nie wpłyną na oryginalny plik.",
  AppMessage.chooseATemplateToInsertSelectedTextReplacesTheSample:
      "Wybierz szablon do wstawienia. Zaznaczony tekst zastąpi przykład.",
  AppMessage.syntaxHighlighting: "Wyróżnianie składni",
  AppMessage.editor: "Edytor",
  AppMessage.cannotDecodeImageCheckItsFormatOrIntegrity:
      "Nie można odczytać obrazu; sprawdź jego format lub integralność",
  AppMessage.saveTheDocumentToResolveRelativeImages:
      "Zapisz dokument, aby odnaleźć obrazy względne",
  AppMessage.diskChangesSyncedUnsavedEditsWerePreserved:
      "Zmiany z dysku zsynchronizowane. Niezapisane zmiany zostały zachowane.",
  AppMessage.saveNow: "Zapisz teraz",
  AppMessage.deleteDocument: "Usuń dokument",
  AppMessage.deleteDocument2: "Usunąć dokument?",
  AppMessage.deleteDocumentConfirmation:
      "Trwale usuń ten dokument z Markera. Obrazy zostaną zachowane. Niezapisane zmiany również zostaną zamknięte.",
  AppMessage.delete: "Usuń",
  AppMessage.fileOperationFailedValue:
      "Operacja na pliku nie powiodła się: {p0}",
  AppMessage.valueHasUnsavedChanges: "{p0} ma niezapisane zmiany.",
  AppMessage.exportDocument: "Eksportuj dokument",
  AppMessage.exportingDocument: "Eksportowanie dokumentu…",
  AppMessage.checkTheLatestPublicReleaseOnGitHub:
      "Sprawdź najnowsze publiczne wydanie na GitHubie.",
  AppMessage.checkingForUpdates: "Sprawdzanie aktualizacji…",
  AppMessage.noPublicReleaseWasFound: "Nie znaleziono publicznego wydania.",
  AppMessage.youAreUpToDate: "Masz najnowszą wersję.",
  AppMessage.valueHasUnsavedChanges2: "{p0} ma niezapisane zmiany.",
  AppMessage.versionValueIsAvailable: "Wersja {p0} jest dostępna",
  AppMessage.importImagesCopyOriginals: "Importuj obrazy (kopiuj oryginały)",
  AppMessage.linkOriginalLocation: "Powiąż oryginalną lokalizację…",
  AppMessage.pasteImage: "Wklej obraz",
  AppMessage.insertWebImage: "Wstaw obraz z sieci…",
  AppMessage.organizeDocumentImages: "Uporządkuj obrazy dokumentu…",
  AppMessage.cleanUnusedResources: "Wyczyść nieużywane zasoby…",
  AppMessage.allowFolderAccess: "Zezwól na dostęp do folderu…",
  AppMessage.newDocumentFolder: "Nowy obszar roboczy dokumentu…",
  AppMessage.renameDocument: "Zmień nazwę dokumentu…",
  AppMessage.packageDocumentAndImages: "Spakuj dokument i obrazy…",
  AppMessage.organizeDocumentImages2: "Uporządkuj obrazy dokumentu",
  AppMessage.organizingImages: "Porządkowanie obrazów",
  AppMessage.imagesOrganizedOriginalFilesKept:
      "Obrazy uporządkowane. Oryginalne pliki zachowane.",
  AppMessage.imagesOrganizedInTheEditorSaveTheDocument:
      "Obrazy uporządkowane w edytorze. Zapisz dokument.",
  AppMessage.image: "Obraz",
  AppMessage.locateInEditor: "Zlokalizuj w edytorze",
  AppMessage.insertAtCursor: "Wstaw w miejscu kursora",
  AppMessage.viewImage: "Wyświetl obraz",
  AppMessage.openImage: "Otwórz obraz",
  AppMessage.showInFileManager: "Pokaż w menedżerze plików",
  AppMessage.copyReferencePath: "Kopiuj ścieżkę odwołania",
  AppMessage.locateImage2: "Zlokalizuj obraz…",
  AppMessage.replaceWithImportedImage: "Zastąp zaimportowanym obrazem…",
  AppMessage.downloadToDocumentAssets: "Pobierz do zasobów dokumentu",
  AppMessage.reload: "Odśwież",
  AppMessage.referenceCopied: "Odwołanie skopiowane",
  AppMessage.updatingImage: "Aktualizowanie obrazu",
  AppMessage.downloadingImage: "Pobieranie obrazu",
  AppMessage.noSafeCleanupCandidatesSavedAndSharedReferencesAreProtected:
      "Brak bezpiecznych kandydatów do usunięcia. Zapisane i udostępnione odwołania są chronione.",
  AppMessage.moveToTrash2: "Przenieść do kosza?",
  AppMessage.unreferencedImagesDescription:
      "Te zaimportowane obrazy nie są przywoływane przez bieżącą zawartość, zapisane wersje ani znane dokumenty. Potwierdź, że inne narzędzia już ich nie używają.",
  AppMessage.moveToTrash3: "Przenieś do kosza",
  AppMessage.cleaningResources: "Czyszczenie zasobów",
  AppMessage.valueImagesMovedToTrashReferencedOrModifiedResourcesAreKept:
      "Przeniesiono obrazy do kosza: {p0}. Zasoby przywoływane lub zmodyfikowane są zachowywane.",
  AppMessage.chooseLocation: "Wybierz lokalizację",
  AppMessage.newDocumentFolder2: "Nowy obszar roboczy dokumentu",
  AppMessage.folderName: "Nazwa obszaru roboczego",
  AppMessage.enterAValidFolderName:
      "Wprowadź prawidłową nazwę obszaru roboczego.",
  AppMessage.theFolderAlreadyExistsChooseAnotherName:
      "Obszar roboczy już istnieje. Wybierz inną nazwę.",
  AppMessage.renameDocument2: "Zmień nazwę dokumentu",
  AppMessage.documentName: "Nazwa dokumentu",
  AppMessage.invalidDocumentName: "Nieprawidłowa nazwa dokumentu.",
  AppMessage.saveAndRename: "Zapisać i zmienić nazwę?",
};
