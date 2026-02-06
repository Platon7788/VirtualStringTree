# Virtual TreeView 8.3 - Project Rules

## Project Overview

Virtual TreeView (VTV) is a high-performance Delphi/RAD Studio tree control component built from the ground up by Mike Lischke (2000), maintained by JAM Software. Version 8.3 supports RAD Studio 10 through 12 and C++ Builder. Licensed under dual MPL-1.1 / LGPL-2.1.

The key concept: the tree is **virtual** - it does not store data itself. Nodes are initialized on demand via events (OnInitNode, OnGetText), enabling handling of millions of nodes efficiently. Only visible nodes are rendered.

## Directory Structure

```
Virtual-TreeView-8.3/
├── Source/                     # 25 core library units (.pas)
├── Design/                     # Design-time IDE registration (VirtualTreesReg.pas, .dcr)
├── Packages/                   # Build packages per compiler version
│   ├── RAD Studio 10/          # VirtualTreesR.dpk (runtime) + VirtualTreesD.dpk (design-time)
│   ├── RAD Studio 10.1/
│   ├── RAD Studio 10.2/
│   ├── RAD Studio 10.3/
│   ├── RAD Studio 10.4+/      # Latest target - has compiled output in Win32/Win64
│   ├── CBuilder 10..12/       # C++ Builder packages (.cbproj)
├── Demos/
│   ├── Advanced/               # Full-featured demo (13 units, alignment, grid, speed, drawing)
│   ├── Minimal/                # Minimal starter example
│   ├── OLE/                    # OLE drag-drop demo
│   ├── Objects/                # MVC pattern demo
│   ├── Interfaces/             # Interface-based data demo
│   └── CBuilderMinimal/        # C++ Builder example
├── Tests/                      # DUnit tests (5 test units)
├── Contributions/              # Community: GenericWrapper
├── Doc/                        # Class inheritance documentation
└── Help/Source/Images/         # 100+ help documentation images
```

## Class Hierarchy

```
TCustomControl (VCL)               TRectangle (FMX)
       |                                |
TVTBaseAncestorVcl                TVTBaseAncestorFMX        - Platform-specific base
       |                                |
   TVTBaseAncestor                TVTBaseAncestor            - Alias per platform
       |                                |
TBaseVirtualTree                  TBaseVirtualTree           - Core logic (node mgmt, rendering, events)
       |                                |
TVTAncestorVcl                    TVTAncestorFMX             - Platform features (OLE, hints)
       |                                |
   TVTAncestor                    TVTAncestor                - Alias per platform
       |
  ┌────┴────────────────┐
TCustomVirtualStringTree   TCustomVirtualDrawTree
       |                          |
TVirtualStringTree         TVirtualDrawTree                  - Published components
```

## Core Source Units (Source/)

### Foundation
| Unit | Role |
|------|------|
| `VirtualTrees.Types` | ALL type definitions, enums, constants, records (TVirtualNode, option sets, states) |
| `VirtualTrees.Classes` | Helper classes (TBufferedString, TBufferedRawByteString) |
| `VirtualTrees.Colors` | TVTColors - theme/color management for tree elements |
| `VirtualTrees.Utils` | Utility functions: alpha blending, string shortening, image drawing |

### Core Engine
| Unit | Role |
|------|------|
| `VirtualTrees.BaseTree` | **TBaseVirtualTree** - the heart: node CRUD, rendering pipeline, state machine, events, caching, scrolling, selection |
| `VirtualTrees.Header` | TVTHeader, TVirtualTreeColumn, TVirtualTreeColumns - column system |
| `VirtualTrees.pas` | **Main unit**: TCustomVirtualStringTree, TVirtualStringTree + backward-compatibility aliases |
| `VirtualTrees.DrawTree` | TVirtualDrawTree - owner-draw variant |

### Platform Layer
| Unit | Role |
|------|------|
| `VirtualTrees.BaseAncestorVcl` | VCL base (TCustomControl descendant) |
| `VirtualTrees.BaseAncestorFMX` | FMX base (TRectangle descendant) |
| `VirtualTrees.AncestorVcl` | VCL-specific: OLE rendering, clipboard, hint window |
| `VirtualTrees.AncestorFMX` | FMX-specific features |

### Features
| Unit | Role |
|------|------|
| `VirtualTrees.EditLink` | IVTEditLink interface, TVTEdit, TStringEditLink - in-place editing |
| `VirtualTrees.DragnDrop` | TVTDragManager, IDropSource/IDropTarget - OLE drag-drop |
| `VirtualTrees.DataObject` | OLE data object for clipboard/drag |
| `VirtualTrees.ClipBoard` | Clipboard format registration (CFSTR_VIRTUALTREE, HTML, RTF, CSV) |
| `VirtualTrees.DragImage` | TVTDragImage - visual drag feedback |
| `VirtualTrees.Export` | Export to HTML, RTF, CSV, Text formats |
| `VirtualTrees.Accessibility` | MSAA/UIAutomation: TVirtualTreeAccessibility, IAccessible |
| `VirtualTrees.AccessibilityFactory` | Accessibility provider factory |
| `VirtualTrees.Actions` | Standard TAction descendants for tree operations |
| `VirtualTrees.StyleHooks` | TVirtualTreeStyleHook - VCL Styles/Themes integration |
| `VirtualTrees.HeaderPopup` | TVTHeaderPopupMenu - header context menu component |
| `VirtualTrees.WorkerThread` | Background worker thread for async operations |
| `VirtualTrees.FMX` | FireMonkey tree component |

## Key Data Structures

### TVirtualNode (record in VirtualTrees.Types)
```
Core fields: States, CheckState, CheckType, TotalCount, TotalHeight
Navigation: Parent, PrevSibling, NextSibling, FirstChild, LastChild
User data: Data (record end - placeholder, accessed via GetNodeData<T>)
```
Nodes are allocated internally. Access via `PVirtualNode` pointer. User data stored inline after the record via `NodeDataSize` property or generic `AddChild<T>` / `GetNodeData<T>`.

### Key Interfaces
- **IVTEditLink** - pluggable in-place editors (BeginEdit, EndEdit, PrepareEdit, ProcessMessage, SetBounds)
- **IVTDragManager** - drag manager abstraction
- **IDropSource / IDropTarget** - OLE drag-drop

## Event-Driven Architecture

VTV is heavily event-driven. Key event groups:

**Data events** (mandatory for string tree):
- `OnGetText` - provide text for a cell (called during paint)
- `OnInitNode` - initialize node data on first access (lazy init)
- `OnInitChildren` - specify child count
- `OnFreeNode` - cleanup node data

**Painting events**:
- `OnBeforePaint/OnAfterPaint` - whole tree
- `OnBeforeCellPaint/OnAfterCellPaint` - per cell
- `OnPaintText` - customize font before text rendering
- `OnDrawNode` (DrawTree only) - complete custom drawing

**Editing**: `OnCreateEditor, OnEditing, OnEdited, OnEditCancelled, OnNewText`
**Selection**: `OnChange, OnFocusChanged, OnAddToSelection, OnRemoveFromSelection`
**Drag-Drop**: `OnDragAllowed, OnDragOver, OnDragDrop`
**Header**: `OnHeaderClick, OnColumnClick, OnColumnResize`
**Comparison**: `OnCompareNodes` (for sorting)

## Option Sets (in VirtualTrees.Types)

Tree behavior is controlled via `TreeOptions` sub-properties:
- **PaintOptions** (`TVTPaintOptions`): toShowButtons, toShowTreeLines, toShowRoot, toThemeAware, toHotTrack
- **AutoOptions** (`TVTAutoOptions`): toAutoSort, toAutoExpand, toAutoScroll, toAutoSpanColumns
- **SelectionOptions** (`TVTSelectionOptions`): toMultiSelect, toFullRowSelect, toExtendedFocus
- **MiscOptions** (`TVTMiscOptions`): toCheckSupport, toEditable, toAcceptOLEDrop, toToggleOnDblClick
- **StringOptions** (`TVTStringOptions`): toSaveCaptions, toAutoAcceptEditChange

## Key Constants
```pascal
CacheThreshold = 2000;              // Min nodes to enable position caching
cInitialDefaultNodeHeight = 18;     // Default node height in pixels
VTTreeStreamVersion = 3;            // Stream format version
VTHeaderStreamVersion = 6;          // Header stream version
NoColumn = -1;                      // No column
InvalidColumn = -2;                 // Invalid column
```

## Build System

### Package structure per compiler version:
- `VirtualTreesR.dpk` - **Runtime** package (contains all 22 source units)
- `VirtualTreesD.dpk` - **Design-time** package (contains VirtualTreesReg.pas, requires VirtualTreesR)
- `VirtualTreeView.groupproj` - Group project combining both

### Registered components (in VirtualTreesReg.pas):
- `TVirtualStringTree` - palette: "Virtual Controls"
- `TVirtualDrawTree` - palette: "Virtual Controls"
- `TVTHeaderPopupMenu` - palette: "Virtual Controls"

### Dependencies: `vcl`, `vclx` (standard VCL packages only)

## Design Patterns

1. **Virtual/Lazy Init** - nodes initialized on demand (OnInitNode), not upfront
2. **Observer** - event system for all UI/data interactions
3. **Strategy** - IVTEditLink for pluggable editors, TVTDragManager for drag
4. **Composite** - TVirtualNode tree structure (parent/child/sibling pointers)
5. **Template Method** - Do* virtual methods (DoChange, DoPaintNode) in base class
6. **State Machine** - TVirtualTreeStates (40+ flags) control tree behavior
7. **Cache** - FPositionCache for fast scroll position lookups (>2000 nodes)
8. **Platform Adapter** - VCL/FMX split via conditional compilation ({$IFDEF VT_FMX})

## Common Tasks

### Adding a node programmatically:
```pascal
var Node: PVirtualNode;
Node := Tree.AddChild(nil);  // root node
// or with typed data:
// Node := Tree.AddChild(nil, TMyData.Create);
```

### Accessing node data:
```pascal
var Data: PMyRecord;
Data := Tree.GetNodeData(Node);
// or generic: Data := Tree.GetNodeData<TMyRecord>(Node);
```

### Column setup:
```pascal
Tree.Header.Columns.Add;  // adds column
Tree.Header.Options := Tree.Header.Options + [hoVisible];
```

## Testing
Tests are in `Tests/` directory using DUnit framework:
- `VirtualTreeTests.pas` - core tree operations
- `VirtualStringTreeTests.pas` - string tree specific
- `VTOnDrawTextTests.pas` - text drawing
- `VTOnEditCancelledTests.pas` - edit cancellation
- `VTWorkerThreadIssue1001Tests.pas` - worker thread regression

## Important Notes for Development

1. **Never modify VirtualTrees.Types directly** without understanding cascading effects - nearly every unit depends on it
2. **TBaseVirtualTree in VirtualTrees.BaseTree.pas** is the largest and most critical unit (~15000+ lines)
3. **Backward compatibility aliases** are maintained in `VirtualTrees.pas` for V7 migration
4. **Platform conditional**: `{$IFDEF VT_FMX}` switches between VCL and FMX code paths
5. **C++ Builder support**: `.hpp` headers are auto-generated; `{$HPPEMIT}` directives in BaseTree
6. The tree uses **Windows timers** (not TTimer) for efficiency: ExpandTimer, EditTimer, ScrollTimer, etc.
7. **Node memory layout**: TVirtualNode record followed by user data inline (NodeDataSize bytes)
8. **OLE integration** is deep - clipboard, drag-drop, data objects are all COM-based
