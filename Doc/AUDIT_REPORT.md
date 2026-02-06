# Virtual TreeView 8.3 - Full Code Audit Report

**Date**: 2026-02-06
**Scope**: All 25 source units, design-time registration, tests
**Total findings**: 130+
**Methodology**: Static analysis across 6 parallel audit streams

---

## Executive Summary

Virtual TreeView 8.3 is a mature, feature-rich component with 20+ years of evolution. The codebase is functional and battle-tested but carries significant technical debt from early-2000s Delphi patterns. Key concerns:

- **5 Critical bugs** requiring immediate attention
- **20+ High-severity issues** affecting performance, thread safety, accessibility
- **50+ Medium findings** covering code quality, modernness, optimization
- **FMX support is incomplete** (clipboard, accessibility, some drawing primitives are stubs)
- **Accessibility is MSAA-only** and exposes only the focused node

### Overall Ratings

| Category | Rating | Comment |
|----------|--------|---------|
| **Code Quality** | 5/10 | Monolithic methods (500-800 lines), `with` anti-pattern (250+ uses), cracker classes, duplicated logic |
| **Performance** | 6/10 | Virtual paradigm is excellent, but per-paint GDI allocations, uncached theme handles, Sleep(50), O(n^2) in loops |
| **Modernness** | 4/10 | Win9x comments, MMX assembly, ANSI string ops, no generics in collections, no UIA accessibility |
| **Optimization** | 5/10 | SSE2 processes 1 pixel instead of 4, unnecessary full Invalidate calls, uncached SystemParametersInfo |
| **Thread Safety** | 3/10 | Worker thread singleton race, Sleep(1) busy-wait, FreeOnTerminate race, TThread.Queue without lifetime guard |
| **Accessibility** | 2/10 | MSAA-only (no UIA), exposes only focused node, coordinate bug, missing begin/end logic bug, FMX has zero support |

---

## CRITICAL Findings (Fix Immediately)

### C1. Missing begin/end in Get_accFocus -- Logic Bug
- **File**: `Accessibility.pas:282`
- **Impact**: Accessibility reports wrong state for focused nodes

```pascal
// CURRENT (BROKEN):
if FVirtualTree.FocusedNode <> nil then
  pvarChild := FVirtualTree.AccessibleItem
else
  pvarChild := childid_self;
  result := S_OK;    // <-- ALWAYS executes, not part of else!
end;

// FIXED:
else begin
  pvarChild := childid_self;
  result := S_OK;
end;
```

### C2. GetSystemMetrics Infinite Recursion (FMX)
- **File**: `BaseAncestorFMX.pas:510`
- **Impact**: Stack overflow crash on any FMX Windows tree

```pascal
// CURRENT (BROKEN):
function TVTBaseAncestorFMX.GetSystemMetrics(nIndex: Integer): Integer;
begin
  Result := GetSystemMetrics(nIndex);  // calls itself!
end;

// FIXED:
Result := WinApi.Windows.GetSystemMetrics(nIndex);
```

### C3. Worker Thread Singleton Race Condition
- **File**: `WorkerThread.pas:64-68`
- **Impact**: Two trees created concurrently can create two worker threads; one leaks, FRefCount corrupts

```pascal
// CURRENT (BROKEN):
class procedure TWorkerThread.EnsureCreated();
begin
  if not Assigned(WorkerThread) then
    WorkerThread := TWorkerThread.Create();  // no lock!
end;
```
- **Fix**: Add TCriticalSection or use TInterlocked.CompareExchange pattern

### C4. HTML Export: No Entity Encoding (XSS)
- **File**: `Export.pas:335`
- **Impact**: `<script>alert(1)</script>` in cell text passes through raw to HTML output

```pascal
// CURRENT: Buffer.Add(lGetCellTextEventArgs.CellText);
// FIXED:   Buffer.Add(TNetEncoding.HTML.Encode(lGetCellTextEventArgs.CellText));
```

### C5. AlphaBlend bmMasterAlpha: Wrong Source/Target Offset
- **File**: `Utils.pas:~600`
- **Impact**: Master alpha blending reads wrong source pixels and writes to column 0

```pascal
// CURRENT (BROKEN):
Inc(SourceRun, 4 * Target.X);   // should be R.Left
// Missing: Inc(TargetRun, 4 * Target.X);
```

---

## HIGH Findings (20)

### Performance

| # | File | Line | Issue | Impact |
|---|------|------|-------|--------|
| H1 | BaseTree.pas | ~13889 | OpenThemeData/CloseThemeData per-node per-paint | 20+ theme handle open/close per paint cycle per visible node |
| H2 | BaseTree.pas | ~20308 | NodeBitmap created/destroyed every paint cycle | GDI churn on every repaint |
| H3 | Header.pas | ~1868 | `Sleep(50)` blocks UI thread on column drop | 50ms freeze on every column drag |
| H4 | Utils.pas | ~340 | SSE2 alpha blend processes 1 pixel/iteration, not 4 | 75% of SIMD throughput wasted |
| H5 | Header.pas | ~5660 | OpenThemeData per-column during header paint | N system calls for N visible columns |
| H6 | StyleHooks.pas | ~113 | DrawExpandArrow not DPI-aware (hardcoded 12x12px) | Blurry/tiny arrows on HiDPI |

### Thread Safety

| # | File | Line | Issue | Impact |
|---|------|------|-------|--------|
| H7 | WorkerThread.pas | ~103 | `Sleep(1)` busy-wait in WaitForValidationTermination | Burns CPU, no proper event signaling |
| H8 | WorkerThread.pas | ~72 | FreeOnTerminate race on thread lifetime | Use-after-free possible |
| H9 | BaseTree.pas | ~11128 | TThread.Queue without lifetime guard | Crash if tree destroyed before queue processed |
| H10 | BaseTree.pas | ~8472 | TThread.Synchronize can deadlock with worker thread | Known fragile area with CheckSynchronize workaround |

### Security / Memory

| # | File | Line | Issue | Impact |
|---|------|------|-------|--------|
| H11 | DataObject.pas | ~183 | No null check after GlobalAlloc in HGlobalClone | Access violation on allocation failure |
| H12 | DataObject.pas | ~356 | No null check after GlobalAlloc for CF_VTREFERENCE | AV on allocation failure |
| H13 | DragnDrop.pas | ~268 | Missing ReleaseStgMedium for header format | Global memory leak on every drag enter |
| H14 | Export.pas | ~105 | Font name not escaped in CSS (HTML export) | CSS injection possible |
| H15 | DataObject.pas | ~247 | StgMediumIncRef: _AddRef on error path | COM ref count corruption |

### Code Quality

| # | File | Line | Issue | Impact |
|---|------|------|-------|--------|
| H16 | Header.pas | ~2140 | TWriterHack accesses private fields by binary layout | Silent memory corruption on Delphi updates |
| H17 | Header.pas | ~1433 | HandleMessage is 370+ lines | Unmaintainable |
| H18 | BaseTree.pas | ~6602 | WMKeyDown is 800+ lines | Unmaintainable, high bug risk |
| H19 | Types.pas | ~490 | TVirtualTreeStates: 47-member anonymous enum | Cannot reference states outside set context |
| H20 | Accessibility.pas | all | Only focused node exposed (child count always 1) | Screen readers see 1 item, not tree structure |

---

## MEDIUM Findings (50+)

### Performance / Optimization

| # | File | Issue |
|---|------|-------|
| M1 | BaseTree.pas | SystemParametersInfo called on every mouse wheel event |
| M2 | BaseTree.pas | CountVisibleChildren: recursive with no depth guard |
| M3 | BaseTree.pas | SetLength(Formats, +1) in loop -- O(n^2) array growth |
| M4 | BaseTree.pas | Print method creates full-size bitmap of entire tree |
| M5 | BaseTree.pas | ~48 full Invalidate calls could be targeted InvalidateRect |
| M6 | BaseTree.pas | GetDisplayRect O(n) without cache, called 29 times |
| M7 | BaseTree.pas | DeleteNodes calls DeleteNode individually -- O(n^2) with sibling reindex |
| M8 | BaseTree.pas | InternalConnectNode reindexes all following siblings |
| M9 | Header.pas | Duplicate sort glyph size calculation in two methods |
| M10 | Utils.pas | WrapString: O(n^2) string concatenation per character |
| M11 | Utils.pas | ScaleImageList: 4 TBitmap Create/Free per loop iteration |
| M12 | Export.pas | RTF header built with S := S + ... in loop |
| M13 | StyleHooks.pas | TBitmap created every scroll bar paint |
| M14 | Colors.pas | StyleServices called 3x per GetColor invocation |

### Code Quality / Duplication

| # | File | Issue |
|---|------|-------|
| M15 | BaseTree.pas | Sort: MergeAscending/MergeDescending duplicate ~120 lines |
| M16 | BaseTree.pas | CollectSelectedNodesLTR/RTL duplicate ~200 lines each |
| M17 | BaseTree.pas | HandleMouseDown: 350 lines, 15+ Boolean helper variables |
| M18 | BaseTree.pas | PaintTree: 600 lines -- main paint loop |
| M19 | BaseTree.pas | LSB pointer manipulation for selection marking |
| M20 | BaseTree.pas | FSelectionCount tracked separately from Length(FSelection) |
| M21 | Header.pas | 88 `with` statements |
| M22 | Header.pas | 6 Cracker/Helper classes for cross-class access |
| M23 | Header.pas | ComputeHeaderLayout: 350 lines monolithic |
| M24 | VirtualTrees.pas | Duplicated font color logic in PaintStaticText vs InitializeTextProperties |
| M25 | VirtualTrees.pas | GetDataFromGrid only exports root nodes (undocumented) |
| M26 | VirtualTrees.pas | `with` usage throughout (matches Header.pas pattern) |
| M27 | DrawTree.pas | Missing published events vs StringTree (OnEditCancelled, OnMouseEnter, etc.) |

### Modernness

| # | File | Issue |
|---|------|-------|
| M28 | Utils.pas | 32-bit alpha blend uses deprecated MMX via raw DB bytes |
| M29 | Export.pas | CF_CSV uses AnsiString, loses Unicode data |
| M30 | ClipBoard.pas | Untyped TList instead of TObjectList<T> |
| M31 | ClipBoard.pas | Hand-written QuickSort instead of TList<T>.Sort |
| M32 | VirtualTrees.pas | 75+ backward compat aliases with no deprecation annotations |
| M33 | VirtualTrees.pas | AnsiQuotedStr for CSV (legacy Ansi function) |
| M34 | BaseTree.pas | HandleIncrementalSearch uses ToAscii instead of ToUnicode |
| M35 | Export.pas | Unit-level $WARN UNSAFE_* OFF suppresses all safety checks |
| M36 | VirtualTrees.pas | Win9x/Me references in comments |

### Type Safety / Correctness

| # | File | Issue |
|---|------|-------|
| M37 | Header.pas | Stream loading: unvalidated integer casts to enums |
| M38 | Header.pas | FTag (NativeInt) written with SizeOf(Integer) -- truncation on x64 |
| M39 | Types.pas | GetData<T> has state-mutating side effect (sets vsOnFreeNodeCallRequired) |
| M40 | Header.pas | FOwner typed as TCustomControl, constantly hard-cast to TBaseVirtualTree |
| M41 | Types.pas | TVirtualNode packed record + manual Dummy padding: contradictory |
| M42 | Accessibility.pas | accHitTest passes screen coordinates to GetHitTestInfoAt (expects client) |
| M43 | Accessibility.pas | accSelect: no nil check after GetNext loop |
| M44 | Accessibility.pas | CheckState comparison misses csCheckedPressed/csCheckedDisabled |
| M45 | DragnDrop.pas | TEnumFormatEtc.Skip: off-by-one, last element unreachable |
| M46 | EditLink.pas | Potential use-after-free in WMDestroy |
| M47 | EditLink.pas | TWinControlEditLink.Destroy: PostMessage CM_RELEASE may never be processed |
| M48 | Actions.pas | SelectAll enabled without MultiSelect check |

### FMX Completeness

| # | File | Issue |
|---|------|-------|
| M49 | AncestorFMX.pas | Clipboard operations commented out with TODO |
| M50 | AncestorFMX.pas | NotifyAccessibleEvent is empty |
| M51 | BaseAncestorFMX.pas | Duplicate method implementations (CreateSystemImageSet x2) |
| M52 | FMX.pas | DrawArrow unimplemented (TODO) |
| M53 | FMX.pas | DrawEdge: 400+ lines of repetitive code |

---

## LOW Findings (30+)

| # | File | Issue |
|---|------|-------|
| L1 | Types.pas | Multiple typos in API comments (DefualtNodeHeight, avalable, aligment, etc.) |
| L2 | Types.pas | SetScrollBarStyle is no-op; sbm3D unused |
| L3 | Types.pas | Deprecated cursor constants still present |
| L4 | Types.pas | TVTEditOptions naming conflicts with set-based options |
| L5 | Header.pas | Magic numbers in splitter hit detection |
| L6 | Header.pas | FontChanged calls inherited on TPersistent (no-op) |
| L7 | Header.pas | Per-column heap allocation via TCollectionItem |
| L8 | BaseTree.pas | Inline assembly in PackArray (32-bit) could use PUREPASCAL |
| L9 | BaseTree.pas | CheckImageKind deprecated only in comment, not directive |
| L10 | BaseTree.pas | 60+ type aliases for backward compatibility in interface |
| L11 | BaseTree.pas | Missing `inline` on ~20 frequently called small methods |
| L12 | Utils.pas | Commented-out code in SetBrushOrigin |
| L13 | Utils.pas | GetRGBColor: dead clNone/clDefault branches |
| L14 | Utils.pas | Manual GetMem/FreeMem in PrtStretchDrawDIB |
| L15 | Utils.pas | Global $WARN UNSAFE_* OFF |
| L16 | Classes.pas | TBufferedString.AddNewLine checks space for 4 chars, only needs 2 |
| L17 | Classes.pas | TBufferedString uses Integer instead of NativeInt on x64 |
| L18 | DragnDrop.pas | Inconsistent field name casing (FDRagSource, fHeader, FOWner) |
| L19 | DataObject.pas | Duplicate code for CF_VTREFERENCE and CF_VTHEADERREFERENCE |
| L20 | ClipBoard.pas | Sort called on every Add (could use sorted insert) |
| L21 | ClipBoard.pas | Missing issue number in comment |
| L22 | DragImage.pas | Dead state flags disPrepared, disInDrag never set |
| L23 | VirtualTrees.pas | Misspelled alias csMixedDisable (missing 'd') |
| L24 | VirtualTrees.pas | RTLFlag constant duplicated across units |
| L25 | VirtualTrees.pas | Raw GDI DC in WMSetFont bypasses TCanvas |
| L26 | VirtualTrees.pas | TVTAncestor type alias defined in two units |
| L27 | Actions.pas | Constructor placed in published section |
| L28 | AccessibilityFactory.pas | FAccessibilityAvailable flag is meaningless dead code |
| L29 | BaseAncestorVcl.pas | Dead ConvertImageList procedure (never called) |
| L30 | HeaderPopup.pas | Menu item cleanup relies on type check |
| L31 | Colors.pas | Cracker class pattern for protected member access |

---

## Recommendations by Priority

### Immediate (Critical fixes)

1. Fix `Get_accFocus` missing begin/end (C1)
2. Fix `GetSystemMetrics` infinite recursion in FMX (C2)
3. Add thread safety to worker thread singleton (C3)
4. Add HTML entity encoding to Export (C4)
5. Fix `bmMasterAlpha` offset bug (C5)

### Short-Term (High-impact improvements)

1. **Cache theme handles** at class level (H1, H5) -- biggest paint perf win
2. **Reuse NodeBitmap** across paint cycles (H2)
3. **Replace Sleep(50)** with GdiFlush or deferred message (H3)
4. **Process 4 pixels/iteration** in SSE2 alpha blend (H4)
5. **Fix GlobalAlloc null checks** in DataObject/Export (H11, H12)
6. **Add ReleaseStgMedium** for header format in DragEnter (H13)
7. **Replace Sleep(1) busy-wait** with TEvent in worker thread (H7)
8. **Add TThread.Queue lifetime guard** for cache validation (H9)

### Medium-Term (Code quality / modernization)

1. Break up mega-methods: WMKeyDown, HandleMouseDown, PaintTree, HandleMessage
2. Eliminate `with` statements (250+ occurrences across all units)
3. Replace cracker classes with proper interfaces or visibility changes
4. Convert MMX assembly to SSE2 (32-bit path)
5. Replace TList with TObjectList<T> in clipboard
6. Add deprecation annotations to backward compat aliases
7. Fix all stream loading to validate enum ranges
8. Add DPI awareness to DrawExpandArrow

### Long-Term (Architectural)

1. Implement UIA accessibility provider alongside MSAA
2. Complete FMX support (clipboard, accessibility, DrawArrow)
3. Redesign TVirtualNode record layout for cache-line efficiency
4. Encapsulate selection management in a dedicated class
5. Implement banded printing instead of full-tree bitmap

---

## Statistics

| Category | Critical | High | Medium | Low | Total |
|----------|----------|------|--------|-----|-------|
| Performance | 1 | 6 | 14 | 2 | 23 |
| Quality | 1 | 5 | 15 | 16 | 37 |
| Thread Safety | 1 | 4 | 0 | 0 | 5 |
| Security / Memory | 1 | 5 | 5 | 0 | 11 |
| Modernness | 0 | 1 | 9 | 5 | 15 |
| Accessibility | 1 | 2 | 3 | 1 | 7 |
| FMX Completeness | 0 | 1 | 5 | 0 | 6 |
| Type Safety | 0 | 1 | 7 | 2 | 10 |
| **TOTAL** | **5** | **20** | **50+** | **30+** | **114** |
