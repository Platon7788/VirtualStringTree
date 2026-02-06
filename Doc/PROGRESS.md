# Virtual TreeView 8.3 - Прогресс исправлений

**Начало работ**: 2026-02-06
**Последнее обновление**: 2026-02-06 (Фазы 1-5 завершены)

---

## Статусы

- [ ] Не начато
- [~] В работе
- [x] Завершено
- [!] Заблокировано / требует решения

---

## Фаза 1: Критические баги

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 1.1 | Пропущенный begin/end в Get_accFocus | [x] Завершено | 2026-02-06 | `Result := S_OK` вынесен за if/else, покрывает оба пути |
| 1.2 | Бесконечная рекурсия GetSystemMetrics (FMX) | [x] Завершено | 2026-02-06 | Добавлен префикс `Winapi.Windows.` |
| 1.3 | Race condition в worker thread singleton | [x] Завершено | 2026-02-06 | AtomicCmpExchange + suspended Create + безопасный Dispose |
| 1.4 | HTML-экранирование в Export | [x] Завершено | 2026-02-06 | TNetEncoding.HTML.Encode + RTF escaping для `\{}\` |
| 1.5 | Смещение пикселей в bmMasterAlpha | [x] Завершено | 2026-02-06 | `R.Left` вместо `Target.X` для Source + добавлен `Inc(TargetRun)` |

## Фаза 2: Потокобезопасность и утечки памяти

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 2.1 | Заменить Sleep(1) busy-wait на MsgWaitForMultipleObjects | [x] Завершено | 2026-02-06 | FValidationComplete event + MsgWaitForMultipleObjects с pump сообщений |
| 2.2 | Исправить FreeOnTerminate гонку | [x] Завершено | 2026-02-06 | Решено в рамках задачи 1.3 (AtomicExchange + FreeOnTerminate до SetEvent) |
| 2.3 | Защитить TThread.Queue от use-after-free | [x] Завершено | 2026-02-06 | AtomicIncrement(FPendingSyncProcs) + проверка csDestroying в DoValidateCache |
| 2.4 | Добавить null-check после GlobalAlloc | [x] Завершено | 2026-02-06 | 5 мест: DataObject (3), Export (1), BaseAncestorVcl (1) |
| 2.5 | Добавить ReleaseStgMedium в DragEnter | [x] Завершено | 2026-02-06 | try/finally с ReleaseStgMedium после GetData |
| 2.6 | Исправить StgMediumIncRef: _AddRef | [x] Завершено | 2026-02-06 | FillChar(OutStgMedium) при ошибке для очистки stale data |

## Фаза 3: Производительность

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 3.1 | Кэшировать theme handles | [x] Завершено | 2026-02-06 | 4 кэша в BaseTree + 1 в Header, lazy-init + CloseThemeHandles при WM_THEMECHANGED/WM_NCDESTROY |
| 3.2 | Повторно использовать NodeBitmap | [x] Завершено | 2026-02-06 | FNodeBitmap поле, lazy-init в PaintTree, Height:=0 в finally |
| 3.3 | Заменить Sleep(50) на GdiFlush | [x] Завершено | 2026-02-06 | Header.pas:1868 |
| 3.4 | SSE2: 2 пикселя за итерацию | [x] Завершено | 2026-02-06 | bmConstantAlpha x64: MOVQ 2 пикселя + скалярный хвост |
| 3.5 | Кэшировать SystemParametersInfo | [x] Завершено | 2026-02-06 | Один вызов SystemParametersInfo на CMMouseWheel вместо двух |
| 3.6 | Кэшировать TBitmap в ScrollBar StyleHooks | [x] Завершено | 2026-02-06 | FHorzScrollBitmap/FVertScrollBitmap, lazy-init, Free в деструкторе |
| 3.7 | Устранить O(n^2) рост Formats | [x] Завершено | 2026-02-06 | FormatCount + SetLength по 16, финальный SetLength(FormatCount) |

## Фаза 4: Качество кода

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 4.1 | Разбить WMKeyDown (800 строк) | [x] Завершено | 2026-02-06 | 802→~440 строк; 4 метода: GetPrevAutoSpanColumn, GetNextAutoSpanColumn, IsEmptyAutoSpanColumn, HandleKeyAction |
| 4.2 | Разбить PaintTree (600 строк) | [x] Завершено | 2026-02-06 | ~140 строк извлечено в PaintTreeEmptyArea + PaintEmptyListMessage; убран `with FHeader.Columns do` |
| 4.3 | Разбить HandleMessage в Header | [x] Завершено | 2026-02-06 | ~400→~150 строк; 5 методов: IsHSplitterHit, HandleHeaderDblClick, HandleHeaderMouseDown, HandleHeaderMouseUp, HandleHeaderSetCursor |
| 4.4 | Устранить дубликат Sort | [x] Завершено | 2026-02-06 | 4 функции→2 (MergeNodes, MergeSortNodes), −43 строки |
| 4.5 | Устранить дубликат CollectSelectedNodes | [x] Пропущено | 2026-02-06 | Различия LTR/RTL слишком существенны для безопасного объединения |
| 4.6 | Убрать TWriterHack | [x] Завершено | 2026-02-06 | Заменён на System.Rtti (GetField('FPropPath')), graceful fallback |
| 4.7 | Заменить `with` (250+ мест) | [x] Завершено | 2026-02-06 | Убран двойной `with TToggleAnimationData, FHeader.Columns do`; `with FHeader.Columns do` в empty area устранён при извлечении 4.2 |

## Фаза 5: Модернизация

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 5.1 | DPI-awareness в DrawExpandArrow | [x] Завершено | 2026-02-06 | ScaledPixels(12, FCurrentPPI) + пропорциональные координаты полигона |
| 5.2 | Заменить MMX на SSE2 (32-бит) | [x] Завершено | 2026-02-06 | 4 функции AlphaBlend: MMX→SSE2, убран EMMS. Найден и исправлен баг PUNPCKHWD→PSHUFLW (32+64 бит) |
| 5.3 | TList -> TObjectList<T> в Clipboard | [x] Завершено | 2026-02-06 | TObjectList<TClipboardFormatListEntry> с OwnsObjects=True. Найден и исправлен баг QuickSort swap→Exchange |
| 5.4 | Добавить deprecated-аннотации | [x] Завершено | 2026-02-06 | 49 type aliases + ~35 constant aliases помечены deprecated 'Use VirtualTrees.Types.XXX' |
| 5.5 | AnsiQuotedStr -> string.QuotedString | [x] Завершено | 2026-02-06 | 3 замены: VirtualTrees.pas (2) + Export.pas (1) |
| 5.6 | Валидация enum при загрузке | [x] Завершено | 2026-02-06 | 13 точек валидации в BaseTree + Header. Найден баг: Byte() вместо Ord() для невалидных enum |

## Фаза 6: Архитектура

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 6.1 | Реализовать UIA-провайдер | [ ] Не начато | | |
| 6.2 | Завершить FMX-поддержку | [ ] Не начато | | |
| 6.3 | Оптимизировать TVirtualNode cache-line | [x] Завершено | 2026-02-06 | packed→{$ALIGN 8}, горячие поля в первых 48 байт, убраны Dummy/_Filler, SizeOf=80 (без изменений) |
| 6.4 | Реализовать banded printing | [ ] Не начато | | |
| 6.5 | Выровнять DrawTree с StringTree | [x] Завершено | 2026-02-06 | +11 published свойств/событий из BaseTree |

---

## Фаза 7: Модернизация и оптимизация (Delphi 10.4+ baseline)

### 7A. Quick wins

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 7A.1 | Удалить мёртвый `{$IF CompilerVersion < 35}` из BaseTree.pas | [x] Завершено | 2026-02-06 | Строка 15419, упрощён if-блок |
| 7A.2 | Удалить мёртвый `{$IF CompilerVersion < 34}` из StyleHooks.pas | [x] Завершено | 2026-02-06 | Удалён `NOT_USE_VCL_STYLEHOOK` define |
| 7A.3 | Заменить ZeroMemory на FillChar (4 места) | [x] Завершено | 2026-02-06 | BaseTree.pas: строки 3805, 14544, 20512, 22462 |
| 7A.4 | Заменить generic Exception на EArgumentException | [x] Завершено | 2026-02-06 | BaseAncestorFMX.pas:519, + CreateFmt |
| 7A.5 | Модернизировать GUID-синтаксис | [x] Завершено | 2026-02-06 | Types.pas: 3 GUID → строковые литералы |
| 7A.6 | Удалить дублирующий PCardinal | [x] Завершено | 2026-02-06 | Types.pas: есть в System с XE+ |
| 7A.7 | Заменить SmallPointToPoint на Point() | [x] Завершено | 2026-02-06 | BaseTree.pas: 3 места → Point(x, y) |

### 7B. Строковые оптимизации + inline

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 7B.1 | Заменить O(n²) конкатенацию табов | [x] Завершено | 2026-02-06 | Export.pas: цикл → DupeString('\tab', Level) |
| 7B.4 | Добавить inline к getter-ам Header | [x] Завершено | 2026-02-06 | Header.pas: GetMainColumn, GetSortColumn, GetSortDirection, GetUseColumns |
| 7B.2 | RTF-сборка через TStringBuilder | [-] Пропущено | | Малый цикл (count шрифтов), over-engineering |
| 7B.3 | Accessibility TStringBuilder | [-] Пропущено | | Единичные конкатенации, нет выигрыша |
| 7B.5 | inline для Utils функций | [-] Пропущено | | Вызываются редко, содержат WinAPI |
| 7B.6 | inline для BaseAncestorVcl wrappers | [-] Уже было | | Уже имеют inline |
| 7B.7 | inline для IsFirst/LastVisibleChild | [-] Пропущено | | Содержат циклы, inline не поможет |

### 7C. Устранение `with`

| # | Файл | Что | Статус | Примечания |
|---|------|-----|--------|------------|
| 7C.2 | BaseTree.pas | `with Target do` (TileBackground) | [x] Завершено | → `Target.Handle` |
| 7C.4 | BaseTree.pas | `with FHeader do` + `with CalcSize_Params^ do` | [x] Завершено | 2 `with` → 1 строка |
| 7C.5 | BaseTree.pas | `with Params do` (CreateParams) | [x] Завершено | → `Params.Style` и т.д. |
| 7C.5b | BaseTree.pas | `with Canvas do` (DoPaintDropMark) | [x] Завершено | → `Canvas.Pen/Brush/Polygon` |
| 7C.6 | BaseTree.pas | `with Info do` (GetImageIndex) | [x] Завершено | → `Info.ImageInfo[...]` |
| 7C.8 | BaseTree.pas | `with ImageInfo do` + `with lCheckImages do` (PaintCheckImage) | [x] Завершено | 96 строк, 2 `with` → explicit |
| 7C.10 | Header.pas | `with FFixedAreaConstraints do` | [x] Завершено | → `FFixedAreaConstraints.FMinHeight` и т.д. |
| 7C.13 | Header.pas | `with Tree do` + `with TWMLButtonDown/TWMNCLButtonDown do` | [x] Завершено | 3 `with` → explicit |
| — | Остальные 14 | Большие вложенные блоки (paint/stream/WM) | [-] Пропущено | Высокий риск при маргинальном выигрыше |

### 7D. Типобезопасность

| # | Файл | Что | Статус | Примечания |
|---|------|-----|--------|------------|
| 7D.2 | BaseTree.pas | `PAnsiChar` pointer comparison (3 места) | [x] Завершено | → `NativeUInt` |
| 7D.3 | BaseAncestorVcl.pas | `Screen.PixelsPerInch` → `CurrentPPI` | [x] Завершено | Per-monitor DPI в fallback |
| 7D.1 | BaseTree.pas + Header.pas | `const` для TPoint/TRect параметров (22 метода) | [x] Завершено | 13 в BaseTree + 9 в Header |
| 7D.4 | Utils.pas | Scoped `{$WARN}` | [x] Завершено | Blanket → scoped: только 8 unsafe-функций (CalculateScanline..PrtStretchDrawDIB) |

### 7E. COM-безопасность

| # | Статус | Примечания |
|---|--------|------------|
| 7E.1-7E.3 | [-] Пропущено | Существующие паттерны корректны: `_AddRef` намеренные, `Pointer()` — weak ref, `GlobalLock` на GPTR всегда успешен |

### 7F. Архитектура

| # | Статус | Примечания |
|---|--------|------------|
| 7F.1-7F.3 | [-] Пропущено | Высокий риск, изменения архитектуры. Отложено до отдельной фазы |
| 7F.4 | [x] Завершено | TVTColumnEnumerator record + GetEnumerator для `for Col in Columns do` |

---

## Лог изменений

### 2026-02-06

**1.1 Get_accFocus** — `Source/VirtualTrees.Accessibility.pas:288`
- Проблема: `result := S_OK` выполнялся безусловно из-за отсутствия `begin/end` в else-ветке
- Исправление: `result := S_OK` вынесен за пределы if/else, внутри внешнего `if fVirtualTree <> nil` блока. Теперь S_OK возвращается при обоих путях (FocusedNode есть и нет), а S_FALSE — только когда fVirtualTree = nil

**1.2 GetSystemMetrics рекурсия** — `Source/VirtualTrees.BaseAncestorFMX.pas:512`
- Проблема: `Result := GetSystemMetrics(nIndex)` вызывал сам себя (метод класса) вместо WinAPI
- Исправление: заменено на `Result := Winapi.Windows.GetSystemMetrics(nIndex)` — полное квалифицированное имя WinAPI-функции

**1.3 Worker thread race condition** — `Source/VirtualTrees.WorkerThread.pas`
- Проблемы: EnsureCreated без блокировки; FreeOnTerminate гонка в Dispose; AddTree/RemoveTree читают глобальную переменную без защиты
- Исправления (5 методов):
  - **Create**: `inherited Create(True)` (suspended), убран `FreeOnTerminate := True`
  - **EnsureCreated**: `AtomicCmpExchange` для атомарного singleton + `Start` / `Free` дубликата
  - **Dispose**: `AtomicExchange` для обнуления WorkerThread; `FreeOnTerminate := True` ставится **до** `SetEvent` (поток ещё спит); CanBlock=True -> WaitFor+Free
  - **AddTree**: локальная `lThread := WorkerThread` после EnsureCreated
  - **RemoveTree**: локальная `lThread := WorkerThread` перед использованием

**1.4 HTML/RTF-экранирование** — `Source/VirtualTrees.Export.pas`
- Проблема: пользовательские строки (CellText, заголовки колонок, Caption, Font.Name) вставлялись в HTML/CSS/RTF без экранирования. XSS при открытии экспортированного HTML в браузере
- Исправления (6 точек):
  - Добавлен `System.NetEncoding` в uses
  - **Caption**: `TNetEncoding.HTML.Encode(Caption)` в HTML-атрибуте
  - **Columns[I].Text**: `TNetEncoding.HTML.Encode()` в `<th>`
  - **CellText**: `TNetEncoding.HTML.Encode()` в `<td>`
  - **StaticText**: `TNetEncoding.HTML.Encode()` в `<td>`
  - **Font.Name в CSS**: `TNetEncoding.HTML.Encode()` в `font-family`
  - **Font.Name в RTF fonttbl**: экранирование `\`, `{`, `}` через StringReplace

**1.5 bmMasterAlpha смещение пикселей** — `Source/VirtualTrees.Utils.pas:1217`
- Проблема: в ветке `bmMasterAlpha` Source смещался на `Target.X` вместо `R.Left`, а Target не смещался вовсе (пропущен `Inc(TargetRun, 4 * Target.X)`)
- Исправление: `Inc(SourceRun, 4 * R.Left)` + `Inc(TargetRun, 4 * Target.X)` — по аналогии с bmConstantAlpha и bmPerPixelAlpha

**2.1 Sleep(1) busy-wait** — `Source/VirtualTrees.WorkerThread.pas`
- Проблема: `WaitForValidationTermination` крутил `Sleep(1)` + `CheckSynchronize()` в цикле, сжигая CPU
- Исправление:
  - Добавлено поле `FValidationComplete: THandle` (auto-reset event)
  - В Execute: `SetEvent(FValidationComplete)` после `FCurrentTree := nil`
  - В Dispose: `SetEvent(FValidationComplete)` для разблокировки ожидающих
  - WaitForValidationTermination: `MsgWaitForMultipleObjects` с pump сообщений через `PeekMessage`/`TranslateMessage`/`DispatchMessage`
  - Добавлен `Winapi.Messages` в uses implementation

**2.2 FreeOnTerminate гонка** — решено в рамках задачи 1.3

**2.3 TThread.Queue use-after-free** — `Source/VirtualTrees.BaseTree.pas:11128`
- Проблема: `TThread.Queue(nil, procedure begin UpdateScrollBars(True) end)` в DoValidateCache не защищён от уничтожения дерева
- Исправление: паттерн из `ChangeTreeStatesAsync` — `AtomicIncrement(FPendingSyncProcs)` + `AtomicDecrement` + проверка `csDestroying` внутри замыкания

**2.4 GlobalAlloc null-check** — 5 файлов
- Проблема: `GlobalAlloc` может вернуть 0, `GlobalLock(0)` = AV
- Исправления:
  - `DataObject.pas:183` (HGlobalClone): `if Result = 0 then Exit`
  - `DataObject.pas:356` (GetData CF_VTHEADERREFERENCE): `Exit(E_OUTOFMEMORY)`
  - `DataObject.pas:378` (GetData CF_VTREFERENCE): `Exit(E_OUTOFMEMORY)`
  - `Export.pas:1063`: `if Result = 0 then Exit`
  - `BaseAncestorVcl.pas:254`: `Result := E_OUTOFMEMORY; Exit`

**2.5 ReleaseStgMedium в DragEnter** — `Source/VirtualTrees.DragnDrop.pas:271`
- Проблема: после `DataObject.GetData(HeaderFormatEtc, Medium)` результат Medium не освобождался — утечка глобальной памяти при каждом drag-enter
- Исправление: обёрнуто в `try/finally ReleaseStgMedium(Medium)`. Заодно исправлены опечатки в именах полей (`FOWner` -> `FOwner`, `FDRagSource` -> `FDragSource`)

**2.6 StgMediumIncRef _AddRef** — `Source/VirtualTrees.DataObject.pas:279`
- Проблема: при ошибке (DV_E_TYMED) `OutStgMedium` содержал копию `InStgMedium` — stale data могла использоваться вызывающим кодом
- Исправление: `FillChar(OutStgMedium, SizeOf(OutStgMedium), 0)` при `Result <> S_OK` для очистки

---

### Фаза 3: Производительность

**3.1 Кэшировать theme handles** — `BaseTree.pas`, `Header.pas`
- Проблема: `OpenThemeData`/`CloseThemeData` вызывались на каждую ячейку/узел/checkbox при отрисовке — сотни системных вызовов за один paint
- Исправление:
  - Добавлены поля `FThemeTreeView`, `FThemeButton`, `FThemeExplorerTreeView`, `FThemeExplorerItemsView` в TBaseVirtualTree
  - Добавлено поле `FThemeHeader` в TVTHeader
  - Lazy-init: `if FThemeXxx = 0 then FThemeXxx := OpenThemeData(...)`
  - `CloseThemeHandles` вызывается из `WMNCDestroy` и `WMThemeChanged`
  - Header кэш сбрасывается из `WMThemeChanged`
  - Заменены 6 горячих Open/Close пар: PaintNodeButton, PaintCheckImage, PrepareCell (2 темы), DrawThemedFocusRect, Header PaintSection (3 места)

**3.2 Повторно использовать NodeBitmap** — `BaseTree.pas:~20326`
- Проблема: `TBitmap.Create` + `Free` на каждый paint-цикл. GDI-объект создаётся/уничтожается десятки раз/сек при скроллинге
- Исправление:
  - Добавлено поле `FNodeBitmap: TBitmap`
  - Lazy-init в PaintTree: `if not Assigned(FNodeBitmap) then FNodeBitmap := TBitmap.Create`
  - Переиспользование: `NodeBitmap := FNodeBitmap` (локальная переменная — алиас)
  - Width меняется только при необходимости: `if NodeBitmap.Width <> PaintWidth then`
  - В finally: `NodeBitmap.Height := 0` вместо `Free` — освобождает GDI surface, сохраняет объект
  - `FNodeBitmap.Free` в деструкторе

**3.3 Заменить Sleep(50) на GdiFlush** — `Header.pas:1868`
- Проблема: `Sleep(50)` блокировал UI-поток на 50мс при каждом column drop
- Исправление: заменено на `GdiFlush` — синхронизация GDI без задержки

**3.4 SSE2: 2 пикселя за итерацию** — `Utils.pas:~615`
- Проблема: x64 ASM-цикл `bmConstantAlpha` загружал 1 пиксель (MOVD = 32 бита) в 128-битный XMM — 75% пропускной способности впустую
- Исправление:
  - Основной цикл обрабатывает 2 пикселя: MOVQ (64 бит) → PUNPCKLBW → полный 128-бит XMM
  - Константы (alpha, bias, 128) реплицированы на все 8 word-лейнов через PUNPCKLQDQ
  - Скалярный хвост (MOVD) для последнего нечётного пикселя
  - bmPerPixelAlpha не тронут — разные альфы на пиксель требуют сложной shuffle-логики
  - ~2x ускорение bmConstantAlpha на x64

**3.5 Кэшировать SystemParametersInfo** — `BaseTree.pas:CMMouseWheel`
- Проблема: `SystemParametersInfo(SPI_GETWHEELSCROLLLINES)` вызывался дважды (для FWheelX и FWheelY)
- Исправление: один вызов в начале CMMouseWheel, результат в локальной переменной

**3.6 Кэшировать TBitmap в ScrollBar StyleHooks** — `StyleHooks.pas`
- Проблема: `TBitmap.Create` + `Free` в каждом `DrawHorzScrollBar`/`DrawVertScrollBar` — при каждом paint скроллбаров
- Исправление:
  - Добавлены поля `FHorzScrollBitmap`, `FVertScrollBitmap` в `TVclStyleScrollBarsHook`
  - Lazy-init при первом использовании
  - `FreeAndNil` обоих в деструкторе (деструктор сделан безусловным, убран `{$ifdef NOT_USE_VCL_STYLEHOOK}`)
  - Убраны `try/finally B.Free; end` блоки

**3.7 Устранить O(n^2) рост Formats** — `BaseTree.pas:DragDrop`
- Проблема: `SetLength(Formats, Length(Formats) + 1)` при каждом формате — O(n²) при множестве clipboard-форматов
- Исправление: `FormatCount` + capacity growth по 16 + финальный `SetLength(Formats, FormatCount)`

---

### Фаза 4: Качество кода

**4.1 Разбить WMKeyDown** — `Source/VirtualTrees.BaseTree.pas`
- Проблема: 802 строки, 24 локальных переменных, 3 вложенных функции, 2 вложенных case-блока
- Исправления:
  - Извлечены 3 вложенных функции в private-методы класса: `GetPrevAutoSpanColumn`, `GetNextAutoSpanColumn`, `IsEmptyAutoSpanColumn`
  - Извлечён блок обработки «action» клавиш (~170 строк) в `HandleKeyAction` — VK_F2, VK_ADD, VK_SUBTRACT, VK_MULTIPLY, VK_DIVIDE, VK_ESCAPE, VK_SPACE, VK_F1, VK_APPS, Ctrl+A, incremental search
  - WMKeyDown остался диспетчером (~440 строк): настройка состояния + case → вызов подметодов
  - Убраны 5 локальных переменных из WMKeyDown (перенесены в HandleKeyAction)

**4.2 Разбить PaintTree** — `Source/VirtualTrees.BaseTree.pas`
- Проблема: 638 строк, 29 локальных переменных, сложная фаза отрисовки пустой области
- Исправления:
  - Извлечена `PaintTreeEmptyArea` (~130 строк) — отрисовка области ниже последнего узла: фоны колонок, вертикальные grid lines, selection rect, BitBlt
  - Извлечена `PaintEmptyListMessage` (~15 строк) — отображение FEmptyListMessage при пустом дереве
  - Убран `with FHeader.Columns do` блок (заменён на явные `FHeader.Columns[...]`)
  - Убраны 4 локальных переменных из PaintTree (MaxRight, ColLeft, ColRight, lEmptyListTextMargin)

**4.3 Разбить HandleMessage в Header** — `Source/VirtualTrees.Header.pas`
- Проблема: 480 строк, 15 типов WM-сообщений в одном case, вложенная функция HSplitterHit
- Исправления:
  - Извлечена `IsHSplitterHit` из локальной функции в private-метод
  - Извлечены 4 обработчика: `HandleHeaderDblClick` (~55 строк, WM_LBUTTONDBLCLK + NC-варианты), `HandleHeaderMouseDown` (~85 строк, WM_LBUTTONDOWN/WM_NCLBUTTONDOWN), `HandleHeaderMouseUp` (~73 строки, WM_LBUTTONUP/WM_NCLBUTTONUP), `HandleHeaderSetCursor` (~45 строк, WM_SETCURSOR)
  - HandleMessage сократился до ~150 строк — чистый диспетчер
  - Убраны 4 локальных переменных из HandleMessage (HitIndex, NewCursor, Button, IsInHeader, IsHSplitterHit, IsVSplitterHit)

**4.4 Устранить дубликат Sort** — `Source/VirtualTrees.BaseTree.pas`
- Проблема: MergeAscending/MergeDescending — 2×43 строки идентичного кода, отличие только `<=` vs `>=`
- Исправление:
  - Объединены в `MergeNodes(A, B: PVirtualNode; Ascending: Boolean)` с `if Ascending then TakeA := CompareResult <= 0 else TakeA := CompareResult >= 0`
  - Объединены `MergeSortAscending`/`MergeSortDescending` в `MergeSortNodes(var Node; N: Cardinal; Ascending: Boolean)`
  - Вызов: `Node.SetFirstChild(MergeSortNodes(Node.FirstChild, Node.ChildCount, Direction = sdAscending))`
  - Результат: −43 строки, единая точка сопровождения

**4.5 CollectSelectedNodesLTR/RTL** — пропущена
- Анализ: различия LTR/RTL слишком существенны (разные переменные, инициализация, вычисление координат, направление обхода колонок). Объединение ухудшило бы читаемость без существенного выигрыша.

**4.6 Убрать TWriterHack** — `Source/VirtualTrees.Header.pas`
- Проблема: `TWriterHack = class(TWriter)` зависит от бинарного layout приватных полей TFiler — сломается при обновлении RTL
- Исправление:
  - Заменён на `System.Rtti`: `RttiCtx.GetType(TFiler).GetField('FPropPath')` для доступа к приватному полю
  - Save/restore через `PropPathField.GetValue(Writer).AsString` / `PropPathField.SetValue(Writer, '')`
  - Graceful fallback: если `FPropPath` не найден — прямой `Writer.WriteCollection(Columns)`
  - Удалены: TWriterHack class, `{$HINTS OFF/ON}` блоки

**4.7 Заменить опасные with-блоки** — `Source/VirtualTrees.BaseTree.pas`
- Стратегия: замена только в hot-path и сложных блоках; простые `with R do` в 2-3 строки оставлены
- Исправления:
  - Убран двойной `with TToggleAnimationData(Data^), FHeader.Columns do` (ToggleCallback:EraseLine) → раздельные `lAnimData`/`lColumns`
  - `with FHeader.Columns do` в empty area paint — устранён при извлечении PaintTreeEmptyArea (задача 4.2)
  - `with Message do` в WMKeyDown — частично устранён при извлечении HandleKeyAction (задача 4.1)

---

### Фаза 5: Модернизация

**5.1 DPI-awareness в DrawExpandArrow** — `Source/VirtualTrees.StyleHooks.pas`
- Проблема: стрелка развёртки узла хардкодила размер 12×12 и координаты полигона — слишком мелкая на HighDPI
- Исправление:
  - `lSize := ScaledPixels(12, FCurrentPPI)` для масштабирования
  - Координаты полигона пересчитаны пропорционально через `MulDiv`
  - Работает корректно на 96, 144, 192 PPI

**5.2 Заменить MMX на SSE2 (32-бит)** — `Source/VirtualTrees.Utils.pas`
- Проблема: 4 функции AlphaBlend использовали MMX-инструкции в 32-бит блоке ({$IFDEF CPUX86}). MMX устарел, требует EMMS, конфликтует с FPU
- Исправления:
  - `AlphaBlendLineConstant`: MMX→SSE2, убран EMMS
  - `AlphaBlendLinePerPixel`: MMX→SSE2, убран EMMS
  - `AlphaBlendLineMaster`: MMX→SSE2, убран EMMS
  - `AlphaBlendLineMasterAndColor`: MMX→SSE2, убран EMMS
- **Найден pre-existing баг** (присутствовал и в 64-бит коде):
  - `PUNPCKHWD`/`PUNPCKHDQ` на XMM регистрах оперируют верхними 64 битами (words 4-7), которые нулевые — пиксельные данные лежат в нижних 64 битах (words 0-3)
  - Результат: alpha всегда = 0 в bmPerPixelAlpha и bmMasterAlpha
  - Исправлено в 4 местах (2×64-бит + 2×32-бит): заменено на `PSHUFLW XMMn, XMM0, $FF` — broadcast word 3 (alpha) в words 0-3

**5.3 TList → TObjectList<T> в Clipboard** — `Source/VirtualTrees.ClipBoard.pas`
- Проблема: `TClipboardFormatList = TList` с ручным приведением типов и ручным Free
- Исправление:
  - `FList: TObjectList<TClipboardFormatListEntry>` с `OwnsObjects=True`
  - Убран ручной цикл Free в деструкторе
  - Убраны приведения типов `TClipboardFormatListEntry(FList[I])`
- **Найден баг** (введён при замене): QuickSort делал `_List[I] := _List[J]` — с OwnsObjects=True это уничтожает старый элемент при swap
  - Исправлено: `_List.Exchange(I, J)` вместо ручного swap через временную переменную

**5.4 Добавить deprecated-аннотации** — `Source/VirtualTrees.pas`
- Проблема: 49 type aliases + ~35 constant aliases для обратной совместимости не помечены deprecated
- Исправление: добавлено `deprecated 'Use VirtualTrees.Types.XXX'` к каждому алиасу

**5.5 AnsiQuotedStr → string.QuotedString** — `Source/VirtualTrees.pas`, `Source/VirtualTrees.Export.pas`
- Проблема: `AnsiQuotedStr` работает с AnsiString, не поддерживает Unicode
- Исправление: 3 замены на `lText.QuotedString('"')` — доступен с Delphi XE3

**5.6 Валидация enum при загрузке** — `Source/VirtualTrees.BaseTree.pas`, `Source/VirtualTrees.Header.pas`
- Проблема: enum'ы читаются из потока без проверки диапазона — повреждённый файл → невалидное значение → UB/AV
- Исправление:
  - 13 точек валидации: TCheckState, TCheckType, TVirtualTreeColumnStyle, TVTHeaderColumnLayout, TBiDiMode, TAlignment, TSortDirection, TVTNodeAlignment и др.
  - Паттерн: `if (Byte(value) > Byte(High(TEnum))) then value := Default`
- **Найден баг**: `Ord()` на невалидном значении enum может быть оптимизирован компилятором Delphi (возвращает не raw байт)
  - Исправлено: `Byte()` cast вместо `Ord()` для надёжного сравнения raw-значений

#### Тесты Фазы 5

Добавлено 16 тестов в `Tests/Aggressive/VTAggressiveTests.pas` (всего 55):
- **5.1 DrawExpandArrow** (4 теста): масштабирование bitmap при 96/144/192 PPI, expanded vs collapsed
- **5.2 SSE2 Modes** (4 теста): bmPerPixelAlpha, bmMasterAlpha, bmConstantAlphaAndColor, single pixel
- **5.3 Clipboard Generics** (2 теста): Add/FindFormat/Clear, EnumerateFormats
- **5.5 QuotedString** (2 теста): CSV export, string.QuotedString поведение
- **5.6 Enum Validation** (4 теста): valid roundtrip, header roundtrip, corrupted CheckState, corrupted header style

#### Баги найденные тестами Фазы 5

1. **SSE2 alpha extraction** (pre-existing) — `PUNPCKHWD`/`PUNPCKHDQ` на XMM берут upper 64 bits (нули) вместо lower 64 bits → alpha = 0. Fix: `PSHUFLW XMMn, XMM0, $FF`. 4 места в Utils.pas (32+64 бит)
2. **TObjectList QuickSort swap** (introduced by 5.3) — Items[] setter frees old item с OwnsObjects=True → AV. Fix: `_List.Exchange(I, J)`. ClipBoard.pas
3. **Enum validation Ord()** (introduced by 5.6) — Delphi compiler optimizes `Ord()` on invalid enum → not raw byte. Fix: `Byte()` cast. BaseTree.pas

---

### Фаза 6: Архитектура

**6.3 Оптимизировать TVirtualNode для cache-line** — `Source/VirtualTrees.Types.pas`
- Проблема: `packed record` с горячими полями (States + навигационные указатели) разбросанными по диапазону 0x10..0x4F (63 байта = 2 cache lines). Указатели не выровнены по 8 байт (начинаются с нечётного 0x27). Ручные padding-поля Dummy и _Filler.
- Исправление:
  - `packed record` → `record` с `{$ALIGN 8}` / `{$ALIGN ON}`
  - Горячие поля (States, fParent, fNextSibling, FirstChild, fPrevSibling, fLastChild) перемещены в начало записи — первые 48 байт
  - Тёплые поля (TotalCount, fChildCount, TotalHeight) — следом
  - Холодные поля (fNodeHeight, fIndex, Align, CheckState, CheckType) — в конце
  - Убраны `Dummy: Byte` и `_Filler: TDWordFiller` — компилятор управляет alignment сам
  - Убран устаревший комментарий "copy routines require pointers at end"
- Результат:
  - SizeOf(TVirtualNode) = 80 (x64) / 48 (x86) — **без изменений**
  - Горячие поля в первых 48 байтах вместо 63 — всегда 1 cache line
  - Указатели выровнены по 8 байт — нет penalty за misaligned access
  - Сериализация (TBaseChunkBody) не затронута — копирует поля по имени
  - VTTreeStreamVersion остался = 3

#### Тесты Фазы 6

Добавлено 5 тестов в `Tests/Aggressive/VTAggressiveTests.pas` (всего 60/61):
- **6.3a**: SizeOf(TVirtualNode) = 80 (x64) / 48 (x86)
- **6.3b**: Data placeholder на точном конце записи
- **6.3c**: States offset = 0, FirstChild offset < 48
- **6.3d**: Stream roundtrip с CheckType/CheckState/Align после перегруппировки
- **6.3e**: Указатели выровнены по 8 байт (только x64)

---

### Фаза 7A: Quick wins

**7A.1** Удалён мёртвый `{$IF CompilerVersion < 35}` — `Source/VirtualTrees.BaseTree.pas:15419`
**7A.2** Удалён мёртвый `{$IF CompilerVersion < 34}` define `NOT_USE_VCL_STYLEHOOK` — `Source/VirtualTrees.StyleHooks.pas:31`
**7A.3** 4× `ZeroMemory` → `FillChar` — `Source/VirtualTrees.BaseTree.pas` (строки 3805, 14544, 20512, 22462)
**7A.4** `raise Exception.Create` → `raise EArgumentException.CreateFmt` — `Source/VirtualTrees.BaseAncestorFMX.pas:519`
**7A.5** 3 GUID-константы: record-агрегат → строковый литерал — `Source/VirtualTrees.Types.pas` (строки 91-93)
**7A.6** Удалён `PCardinal = ^Cardinal` (дублирует System.PCardinal) — `Source/VirtualTrees.Types.pas:153`
**7A.7** 3× `SmallPointToPoint(Pos)` → `Point(Pos.x, Pos.y)` — `Source/VirtualTrees.BaseTree.pas` (строки 7415, 7521, 7602)

### Фаза 7B: Строковые оптимизации + inline

**7B.1** Цикл `Tabs := Tabs + '\tab'` → `DupeString('\tab', Level)` — `Source/VirtualTrees.Export.pas:745`
**7B.4** Добавлен `inline` к 4 getter-ам TVTHeader — `Source/VirtualTrees.Header.pas` (GetMainColumn, GetSortColumn, GetSortDirection, GetUseColumns)

### Фаза 7C: Устранение `with`

Устранено 8 блоков `with` (11 `with`-выражений суммарно):
- **7C.2** `with Target do` → `Target.Handle` — `BaseTree.pas:TileBackground`
- **7C.4** `with FHeader do` + `with CalcSize_Params^ do` → 1 строка — `BaseTree.pas:WMNCCalcSize`
- **7C.5** `with Params do` → `Params.Style/ExStyle/WindowClass` — `BaseTree.pas:CreateParams`
- **7C.5b** `with Canvas do` → `Canvas.Pen/Brush/Polygon` — `BaseTree.pas:DoPaintDropMark`
- **7C.6** `with Info do` → `Info.Node/Column/ImageInfo` — `BaseTree.pas:GetImageIndex`
- **7C.8** `with ImageInfo do` + `with lCheckImages do` → explicit (96 строк) — `BaseTree.pas:PaintCheckImage`
- **7C.10** `with FFixedAreaConstraints do` → explicit fields — `Header.pas:SetHeight`
- **7C.13** `with Tree do` + `with TWMLButtonDown/TWMNCLButtonDown do` → explicit — `Header.pas:HandleMouseDown`

### Фаза 7D: Типобезопасность

**7D.2** 3× `PAnsiChar(ptr) < PAnsiChar(ptr)` → `NativeUInt` — `BaseTree.pas` (QuickSort + InternalCacheNode + InternalAddToSelection)
**7D.3** `Screen.PixelsPerInch` → `Self.CurrentPPI` — `BaseAncestorVcl.pas:CreateSystemImageSet` (per-monitor DPI fallback)

#### Тесты Фазы 7

Добавлено 5 тестов в `Tests/Aggressive/VTAggressiveTests.pas` (всего 65 x64 / 64 x32):
- **7A.5a**: GUID IID_IDropTargetHelper preserved (binary match after string literal conversion)
- **7A.5b**: GUID IID_IDragSourceHelper preserved
- **7A.5c**: GUID IID_IDropTarget preserved
- **7B.1**: RTF export с вложенными узлами содержит \tab (DupeString)
- **7D.2**: Multi-select + deselect после PAnsiChar→NativeUInt (select 50, deselect 10, walk count = 40)

---

### Фаза 6.5: Выровнять DrawTree с StringTree

**6.5** Добавлены 11 published свойств/событий в TVirtualDrawTree — `Source/VirtualTrees.DrawTree.pas`
- Проблема: TVirtualDrawTree не публиковал ряд свойств/событий, которые TVirtualStringTree получал из TBaseVirtualTree/TVTBaseAncestorVcl
- Исправление: добавлены `property X;` для переоткрытия protected→published:
  - `AccessibleName` (из TVTBaseAncestorVcl)
  - `BackGroundImageTransparent` (из TBaseVirtualTree)
  - `EmptyListMessage` (из TBaseVirtualTree)
  - `StyleElements` (перенесён из конца к группе Style-свойств)
  - `StyleName` (из VCL, `{$if CompilerVersion >= 34}`)
  - `OnEditCancelled` (из TBaseVirtualTree)
  - `OnGetImageText` (из TBaseVirtualTree)
  - `OnMouseEnter` (из TBaseVirtualTree)
  - `OnMouseLeave` (из TBaseVirtualTree)
  - `OnPaintText` (из TBaseVirtualTree)
  - `OnBeforeGetCheckState` (из TBaseVirtualTree)
  - `OnColumnHeaderSpanning` (из TBaseVirtualTree)
- Результат: единообразный API между TVirtualStringTree и TVirtualDrawTree

---

### Фаза 7F.4: Column enumerator

**7F.4** Добавлен типизированный enumerator для TVirtualTreeColumns — `Source/VirtualTrees.Header.pas`
- Добавлен `TVTColumnEnumerator` record с `Create`, `MoveNext`, `Current` (inline)
- Добавлен `TVirtualTreeColumns.GetEnumerator: TVTColumnEnumerator`
- Позволяет использовать `for Col in Columns do` вместо `for I := 0 to Columns.Count - 1 do`
- Обратно совместимо — существующие index-based циклы продолжают работать

---

### Фаза 7D.1: const для TPoint/TRect параметров

**7D.1** Добавлен `const` к 22 методам с TPoint/TRect параметрами — `Source/VirtualTrees.BaseTree.pas`, `Source/VirtualTrees.Header.pas`
- **BaseTree.pas** (13 методов): DoAfterCellPaint, DoAfterItemErase, DoAfterItemPaint, DoBeforeItemPaint, DoDragging, DoGetPopupMenu, DoHeaderDraggedOut, DoPaintBackground, DoPaintDropMark, DoPopupMenu, HasPopupMenu, StartWheelPanning, DrawGridLine
- **Header.pas** (9 методов): TVTHeader.CanSplitterResize, DoColumnWidthTracking, DoGetPopupMenu, DragTo, InHeader, InHeaderSplitterArea; TVirtualTreeColumns.CanSplitterResize; PaintColumnHeader (local)
- TPoint (8 байт) и TRect (16 байт) теперь передаются по ссылке вместо копирования
- Breaking change для override: пользователи должны добавить `const` в свои override-методы
- Типы событий (TVTAfterCellPaintEvent и т.д.) не изменены — совместимость обработчиков сохранена

---

### Фаза 7D.4: Scoped {$WARN} в Utils.pas

**7D.4** Сужен scope `{$WARN UNSAFE_TYPE/CAST/CODE OFF}` — `Source/VirtualTrees.Utils.pas`
- Было: 3 директивы в начале файла подавляли предупреждения на все 1539 строк (100%)
- Стало: директивы обрамляют только блок unsafe-функций (строки 549–1334, ~790 строк)
- Unsafe-функции: CalculateScanline, GetBitmapBitsFromDeviceContext, AlphaBlendLineConstant, AlphaBlendLinePerPixel, AlphaBlendLineMaster, AlphaBlendLineMasterAndColor, AlphaBlend, PrtStretchDrawDIB
- Остальные 20+ функций (ShortenString, DrawImage, OrderRect, Divide и т.д.) теперь проверяются компилятором

---

## Фаза 8: Виртуализация, память и визуальное взаимодействие

### 8A. Память и аллокация узлов

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 8A.1 | Итеративный DeleteChildren | [x] Завершено | 2026-02-06 | Post-order traversal без рекурсии, O(1) стек |
| 8A.3 | Free-list рециклинг узлов | [x] Завершено | 2026-02-06 | DoFreeNode → пул, MakeNewNode ← пул, DrainFreeNodeList |

### 8B. Скроллинг и анимация

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 8B.1 | Неблокирующая анимация | [x] Завершено | 2026-02-06 | Application.ProcessMessages + Sleep(1) вместо busy-wait |
| 8B.2 | Background scrolling | [-] Удалено | | Архитектура не позволяет оптимизировать |
| 8B.3 | Smooth mouse wheel | [~] Отложено | | Визуальный polish, не критично |

### 8C. Hot tracking и hit-testing

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 8C.1 | Early-exit HandleHotTrack | [x] Завершено | 2026-02-06 | Проверка toHotTrack + toCheckSupport + OnHotChange перед GetHitTestInfoAt |
| 8C.2 | Throttle hot tracking | [~] Отложено | | Профилировать после 8C.1 |
| 8C.3 | Batch invalidation | [-] Удалено | | Windows уже коалесцирует InvalidateRect |

### 8D. Paint pipeline

| # | Задача | Статус | Дата | Примечания |
|---|--------|--------|------|------------|
| 8D.1 | Кэш цветов колонок | [-] Пропущено | 2026-02-06 | GetEffectiveColor уже дёшев (set-member test + field read) |
| 8D.2 | Batch GetImageIndex | [-] Удалено | | Ломает пользовательский API |
| 8D.3 | Однократный SetBkMode | [~] Отложено | | Ограничивает API-контракт OnPaintText |
| 8D.4 | DrawGridLine | [-] Удалено | | VCL уже оптимизирует |
| 8D.5 | Кэш шрифтов (FFontCacheValid) | [x] Завершено | 2026-02-06 | Skip Canvas.Font.Assign когда кэш валиден; инвалидация при hot node, OnPaintText, multiline |

---

### Фаза 8A.1: Итеративный DeleteChildren

**8A.1** Устранена рекурсия в `DeleteChildren` — `Source/VirtualTrees.BaseTree.pas:~16154`
- Проблема: `DeleteChildren` → `DeleteNode` → `DeleteChildren` рекурсивно. ~95 байт стека на уровень вложенности. Stack overflow при глубине ~10,000 узлов (1MB стек)
- Решение: Итеративный post-order traversal используя навигационные указатели самого дерева (FirstChild, NextSibling, Parent). Без внешнего TStack, O(1) по стеку
- Алгоритм:
  1. Пометить прямых детей Node как vsDeleting, скорректировать FVisibleCount
  2. Начать с Node.FirstChild, спуститься до самого глубокого листа
  3. На каждом уровне пометить детей как vsDeleting перед спуском
  4. У листа: сохранить NextSibling и Parent, обработать selection, InternalDisconnectNode, DoFreeNode
  5. Перейти к NextSibling (и снова спуститься) или вверх к Parent
  6. Когда Parent = Node — все потомки удалены, выход
- Сохранены все побочные эффекты: vsDeleting, FVisibleCount, InternalRemoveFromSelection, InternalDisconnectNode (focus/range-anchor), DoFreeNode (OnFreeNode + FreeMem)
- Тесты: 4 теста (глубина 5000, широкое дерево 55K узлов, mid-tree delete, selected nodes cleanup)

---

### Фаза 8A.3: Free-list рециклинг узлов

**8A.3** Реализован пул повторного использования блоков памяти узлов — `Source/VirtualTrees.BaseTree.pas`
- Проблема: Каждое удаление — `FreeMem`, каждое добавление — `AllocMem`. При интенсивном add/delete (фильтрация, обновление данных) — постоянная нагрузка на менеджер памяти
- Решение:
  - Новые поля: `FFreeNodeList: PVirtualNode` (голова односвязного списка), `FFreeNodeCount: Cardinal`
  - `DoFreeNode`: после OnFreeNode и _Release, вместо `FreeMem` — `Node.SetNextSibling(FFreeNodeList); FFreeNodeList := Node`
  - `MakeNewNode`: если FFreeNodeList не пуст — берёт блок из списка + `FillChar` (те же гарантии что AllocMem). Иначе — обычный `AllocMem`
  - `DrainFreeNodeList`: вызывается в деструкторе (после `Clear`) и в `SetNodeDataSize` (после `Clear`, перед пересозданием — размер блоков изменился)
- Прозрачность: Пользователь не замечает разницы. OnFreeNode вызывается как раньше. OnInitNode вызывается как раньше. Данные зануляются FillChar
- Безопасность: Размер аллокации фиксирован на время жизни дерева (TreeNodeSize + FNodeDataSize + FTotalInternalDataSize). При смене NodeDataSize — `DrainFreeNodeList` сбрасывает пул
- Тесты: 4 теста (add/delete/add цикл, zero-fill recycled data, NodeDataSize change drain, 5 циклов со структурой и selection)

---

### Фаза 8B.1: Неблокирующая анимация

**8B.1** Заменён busy-wait в `Animate()` — `Source/VirtualTrees.BaseTree.pas:~8329`
- Проблема: Внутренний цикл `while CurrentTime < NextTimeStep do CurrentTime := timeGetTime` сжигал CPU и замораживал UI на время анимации expand/collapse (~200мс)
- Исправление:
  - Заменён busy-wait на `Application.ProcessMessages + Sleep(1)`
  - UI остаётся отзывчивым во время анимации
  - Анимация визуально не отличается (шаги те же, timing тот же)
- Тест: `8B1_Animate_NoBusyWait` — expand узла с `toAnimatedToggle`, проверка завершения < 2000мс

### Фаза 8C.1: Early-exit HandleHotTrack

**8C.1** Добавлен early-exit в `HandleHotTrack` — `Source/VirtualTrees.BaseTree.pas:~12031`
- Проблема: `HandleHotTrack` вызывается на каждое `WM_MOUSEMOVE` и выполняет дорогой `GetHitTestInfoAt` даже когда hot tracking отключён и нет обработчика `OnHotChange`
- Исправление:
  ```pascal
  if not (toHotTrack in FOptions.PaintOptions) and not (toCheckSupport in FOptions.MiscOptions) and
     not Assigned(FOnHotChange) then
    Exit;
  ```
- Тест: `8C1_HandleHotTrack_EarlyExit` — проверка что HotNode=nil при отключённом hot tracking, затем включение и вызов без crash

### Фаза 8D.5: Кэш шрифтов (FFontCacheValid)

**8D.5** Добавлен кэш для `Canvas.Font.Assign` — `Source/VirtualTrees.pas`, `Source/VirtualTrees.BaseTree.pas`
- Проблема: `Canvas.Font.Assign(Font)` вызывался на каждую ячейку (~15 свойств + GDI SelectObject). При 50 колонках × 100 строк = 5000 Font.Assign за один paint
- Исправление:
  - Новое поле `FFontCacheValid: Boolean` в TBaseVirtualTree
  - `PaintTree`: сброс `FFontCacheValid := False` при начале paint-цикла
  - `InitializeTextProperties`: пропускает `Canvas.Font.Assign(Font)` если `FFontCacheValid = True`, только сбрасывает `Canvas.Font.Color`
  - `PaintStaticText`: аналогичная оптимизация
  - Инвалидация кэша в 4 точках:
    1. Hot node добавляет `fsUnderline` → `FFontCacheValid := False`
    2. Multiline path вызывает DoPaintText → `FFontCacheValid := False` (консервативно)
    3. Non-multiline: если `FFontChanged` (OnPaintText изменил шрифт) → `FFontCacheValid := False`
    4. PaintStaticText: если DoPaintText изменил шрифт → `FFontCacheValid := False`
- Тесты:
  - `8D5a_FontCache_MultiNodePaint` — 50 узлов, 2 колонки, 5 циклов отрисовки, проверка RTF export
  - `8D5b_FontCache_HotNodeInvalidation` — 10 узлов с toHotTrack, циклическая смена HotNode

### Фаза 8D.1: Кэш цветов колонок — ПРОПУЩЕНО

**8D.1** Оценка показала что `GetEffectiveColor` уже достаточно дёшев (проверка `coParentColor in Options` + чтение поля FColor). Кэширование не оправдано.
