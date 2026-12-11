# WPF Fluent evidence

A sample app, screenshots and measured values for the problems listed in [dotnet/wpf#12208](https://github.com/dotnet/wpf/issues/12208), about the Fluent theme that ships with WPF.

All of it comes from WPF on Windows, in GitHub Actions: [run 48493548419](https://github.com/lextudio/wpf-fluent-evidence/actions/runs/48493548419), Windows Server 2025, .NET 10.0.15.

## Run the sample

On Windows with the .NET 10 SDK:

```powershell
git clone https://github.com/lextudio/wpf-fluent-evidence
cd wpf-fluent-evidence
dotnet run --project app -- Dark
dotnet run --project app -- Light
dotnet run --project app -- System   # with a contrast theme switched on in Windows
```

This shows the Fluent theme of the installed .NET. The controls are in [`app/MainWindow.xaml`](app/MainWindow.xaml).

## Contrast theme

[dotnet/wpf#12200](https://github.com/dotnet/wpf/issues/12200), fix in [#12204](https://github.com/dotnet/wpf/pull/12204). Contrast theme Desert, with the ToolBar's overflow popup open.

| Now | With the fixes |
|---|---|
| ![Now](results/contrast-stock.png) | ![With the fixes](results/contrast-fixed.png) |

| | Now | With the fix | Color of the contrast theme |
|---|---|---|---|
| DataGrid, StatusBar, ToolBarTray background | `#2D3236` | `#FFFAEF` | `ButtonFace` |
| DataGrid, StatusBar text | `#FFFFFF` | `#3D3D3D` | `WindowText` |
| Overflow popup | `#FF0000` | `#FFFAEF` | `Window` |
| Disabled menu item | `#A6A6A6` | `#676767` | `GrayText` |

## Disabled DataGrid

[dotnet/wpf#12197](https://github.com/dotnet/wpf/issues/12197), fix in [#12205](https://github.com/dotnet/wpf/pull/12205).

| Now | With the fix |
|---|---|
| ![Now](results/disabled-dark-stock.png) | ![With the fix](results/disabled-dark-fixed.png) |

| Background / text | Now | With the fix |
|---|---|---|
| Light | `#FFFFFF` / `#E4000000` | `#4DF9F9F9` / `#5C000000` |
| Dark | `#FFFFFF` / `#FFFFFF` | `#0BFFFFFF` / `#5DFFFFFF` |
| Desert | `#FFFFFF` / `#FFFFFF` | `#FFFAEF` / `#676767` |

## Calendar

[dotnet/wpf#12198](https://github.com/dotnet/wpf/issues/12198), fix in [#12206](https://github.com/dotnet/wpf/pull/12206). December 15 to 18 are blackout dates.

| Now | With the fix |
|---|---|
| ![Now](results/calendar-light-stock.png) | ![With the fix](results/calendar-light-fixed.png) |

## DataGrid focus and cells

[dotnet/wpf#12199](https://github.com/dotnet/wpf/issues/12199), fix in [#12207](https://github.com/dotnet/wpf/pull/12207). The first cell has the focus.

| Now | With the fix |
|---|---|
| ![Now](results/focus-dark-stock.png) | ![With the fix](results/focus-dark-fixed.png) |

Applying `DefaultDataGridCellsPresenterStyle` to a `DataGridCellsPresenter` now fails:

```
ArgumentException: 'DataGridColumnHeadersPresenter' ControlTemplate TargetType does not match templated type 'DataGridCellsPresenter'.
```

## Panning lists with a finger

Proposed in [dotnet/wpf#12211](https://github.com/dotnet/wpf/pull/12211) ([`patches/fluent-list-panning.patch`](patches/fluent-list-panning.patch)). One finger dragged 200 pixels upward over a ListBox, a ListView and a TreeView of 60 items each ([run 48870000292](https://github.com/lextudio/wpf-fluent-evidence/actions/runs/48870000292)).

| Now | With the change |
|---|---|
| ![Now](results/pan-light-stock.png) | ![With the change](results/pan-light-fixed.png) |

| | Now | With the change |
|---|---|---|
| `ScrollViewer.PanningMode` / `Stylus.IsFlicksEnabled` | `None` / `True` | `Both` / `False` |
| ListBox | does not scroll, selects an item | scrolls 7 items, selects nothing |
| ListView | does not scroll | scrolls 8 items, selects nothing |
| TreeView | does not scroll, selects an item | scrolls 218 pixels, selects nothing |

The finger is injected with `InjectTouchInput` ([`eng/touch.ps1`](eng/touch.ps1)). The build machine has no touch digitizer, so these values come from a process started with `Switch.System.Windows.Input.Stylus.EnablePointerSupport`, where WPF reads touch from `WM_POINTER`. With the default input stack the injected finger arrives only as a mouse there, and no list scrolls with or without the change.

## ComboBox drop-down opened by touch

[dotnet/wpf#12203](https://github.com/dotnet/wpf/issues/12203) (no touch layout) and [#12202](https://github.com/dotnet/wpf/issues/12202) (the drop-down does not open over the selected item); changes in [`wpf-patches/combo-touch.patch`](wpf-patches/combo-touch.patch), three commits. One finger tapped the ComboBox ([run 48881204880](https://github.com/lextudio/wpf-fluent-evidence/actions/runs/48881204880)).

| Now | With the changes |
|---|---|
| ![Now](results/combo-touch-stock.png) | ![With the changes](results/combo-touch-patched.png) |

| Drop-down (device pixels, 100% scale) | Now | With the changes |
|---|---|---|
| Top edge relative to the ComboBox (top 330, height 32) | 363, below the box | 224, the selected item sits over the box |
| Width of the drop-down (the ComboBox is 200 wide) | 200 | 243 |
| Height of an item | 37 | 45 |
| Text offset in an item | 13 | 14 |

The changes are C# and theme XAML, so they were built into WPF: dotnet/wpf `release/10.0` (10.0.17) with the patch, built by [`wpf-build.yml`](.github/workflows/wpf-build.yml) on Windows Server 2022, then copied over a self-contained copy of the app. "Now" is the installed .NET 10.0.15 of the runner, so the two differ in more than the patch; only the ComboBox values above are compared. As with the lists, the finger is injected with `InjectTouchInput` and the process runs with `Switch.System.Windows.Input.Stylus.EnablePointerSupport`; the runner has no touch screen.

## Popups

[dotnet/wpf#12201](https://github.com/dotnet/wpf/issues/12201) (shadows) and [dotnet/wpf#12202](https://github.com/dotnet/wpf/issues/12202) (the drop-down opens below the box). No fix yet.

| ComboBox | ContextMenu | MenuItem | ToolTip |
|---|---|---|---|
| ![ComboBox](results/combo-light-stock.png) | ![ContextMenu](results/context-light-stock.png) | ![MenuItem](results/menu-light-stock.png) | ![ToolTip](results/tooltip-light-stock.png) |

## How it works

The workflow runs the app in Light, Dark and Desert, each with three themes:

| Name | Fluent theme |
|---|---|
| `stock` | the one in the installed .NET 10 ("Now" above) |
| `main` | the one in dotnet/wpf `main`; it gives the same values as `stock` |
| `fixed` | the same with all the patches in [`patches/`](patches) ("With the fix" above) |

[DevFlow](https://github.com/lextudio/ui-labs) runs inside the app. [`eng/collect.ps1`](eng/collect.ps1) uses it to open popups, move the focus and read the colors from the running controls, and
takes a screenshot of the screen after each step. [`results/`](results) holds the values as `<theme>-<source>.json` and the cropped screenshots; every run uploads its full output as an artifact.

`main` and `fixed` are added on top of the stock theme as application resources. The styles of `Window` and `DocumentViewer` are left out of them, because they use internal types of WPF.

## License

MIT. The themes are fetched from dotnet/wpf (MIT) at build time.
