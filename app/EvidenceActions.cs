using System.Text.Json;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using System.Windows.Media.Effects;
using Microsoft.Maui.DevFlow.Agent.Core;

namespace FluentEvidence;

/// <summary>What eng/collect.ps1 calls through DevFlow. Every value is read from the running controls.</summary>
public static class EvidenceActions
{
    static MainWindow W => MainWindow.Current;

    /// <summary>DevFlow calls static actions on a thread of its own.</summary>
    static string Ui(Func<string> action) => Application.Current.Dispatcher.Invoke(action);

    [DevFlowAction("evidence.open", Description = "Open one of: combo, context, menu, tooltip, overflow; close the others")]
    public static string Open(string name) => Ui(() => OpenCore(name));

    static string OpenCore(string name)
    {
        W.Combo.IsDropDownOpen = name is "combo" or "combo-flipped";
        W.Context.PlacementTarget = W.Box;
        W.Context.IsOpen = name == "context";
        W.Tip.PlacementTarget = W.TipButton;
        W.Tip.IsOpen = name == "tooltip";
        W.FileItem.IsSubmenuOpen = name == "menu";
        W.Tools.IsOverflowOpen = name == "overflow";
        if (name == "menu") { W.UpdateLayout(); W.NestedItem.IsSubmenuOpen = true; }
        return name;
    }

    [DevFlowAction("evidence.move", Description = "Move the window's top edge, to leave no room below the ComboBox")]
    public static string Move(double top) => Ui(() => MoveCore(top));

    static string MoveCore(double top) { W.Top = top; return top.ToString(); }

    [DevFlowAction("evidence.focus-cell", Description = "Focus the first cell of the enabled DataGrid")]
    public static string FocusCell() => Ui(() => FocusCellCore());

    static string FocusCellCore()
    {
        W.Activate();
        W.EnabledGrid.UpdateLayout();
        var cell = Find<DataGridCell>(W.EnabledGrid).First();
        bool focused = cell.Focus();
        W.UpdateLayout();
        return Json(new { focused, border = C(Part<Border>(cell, "Border")?.BorderBrush), thickness = Part<Border>(cell, "Border")?.BorderThickness.ToString(), brushKey = C(W.TryFindResource(DataGrid.FocusBorderBrushKey)) });
    }

    [DevFlowAction("evidence.select-cell", Description = "Select the row of the focused first cell, as a click does")]
    public static string SelectCell() => Ui(() => SelectCellCore());

    static string SelectCellCore()
    {
        W.EnabledGrid.SelectedIndex = 0;
        var cell = Find<DataGridCell>(W.EnabledGrid).First();
        bool focused = cell.Focus();
        W.UpdateLayout();
        var border = Part<Border>(cell, "Border");
        return Json(new { focused, selected = cell.IsSelected, border = C(border?.BorderBrush), background = C(border?.Background), text = C(cell.Foreground) });
    }

    [DevFlowAction("evidence.disabled-app-style", Description = "Text color of disabled controls whose app style sets a red Foreground")]
    public static string DisabledAppStyle() => Ui(() => DisabledAppStyleCore());

    static string DisabledAppStyleCore()
    {
        var host = new StackPanel();
        foreach (var control in new Control[] { new DataGrid(), new CheckBox(), new DatePicker(), new RadioButton() })
        {
            control.Style = new Style(control.GetType(), (Style)Application.Current.FindResource(control.GetType())) { Setters = { new Setter(Control.ForegroundProperty, Brushes.Red) } };
            control.IsEnabled = false;
            host.Children.Add(control);
        }
        W.CalendarPanel.Children.Add(host);
        W.UpdateLayout();
        var colors = host.Children.Cast<Control>().ToDictionary(c => c.GetType().Name, c => C(c.Foreground));
        W.CalendarPanel.Children.Remove(host);
        return Json(colors);
    }

    [DevFlowAction("evidence.cells-presenter-style", Description = "Apply DefaultDataGridCellsPresenterStyle to a DataGridCellsPresenter")]
    public static string CellsPresenterStyle() => Ui(() => CellsPresenterStyleCore());

    static string CellsPresenterStyleCore()
    {
        bool implicitStyle = Application.Current.TryFindResource(typeof(DataGridCellsPresenter)) is not null;
        try
        {
            if (Application.Current.TryFindResource("DefaultDataGridCellsPresenterStyle") is not Style style) return Json(new { implicitStyle, result = "style not found" });
            var presenter = new DataGridCellsPresenter { Style = style };
            presenter.ApplyTemplate();
            return Json(new { implicitStyle, result = "applied" });
        }
        catch (Exception e) { return Json(new { implicitStyle, result = e.GetType().Name + ": " + e.Message }); }
    }

    [DevFlowAction("evidence.data", Description = "Colors of the controls on the window")]
    public static string Data() => Ui(() => DataCore());

    static string DataCore() => Json(new
    {
        os = Environment.OSVersion.ToString(),
        dotnet = Environment.Version.ToString(),
        wpf = System.Diagnostics.FileVersionInfo.GetVersionInfo(typeof(Window).Assembly.Location).ProductVersion,
        theme = App.Theme, source = App.Source, highContrast = SystemParameters.HighContrast,
        system = new { window = SystemColors.WindowColor.ToString(), windowText = SystemColors.WindowTextColor.ToString(), buttonFace = SystemColors.ControlColor.ToString(), grayText = SystemColors.GrayTextColor.ToString(), hotTrack = SystemColors.HotTrackColor.ToString() },
        enabledGrid = new { background = C(Find<Border>(W.EnabledGrid).First().Background), text = C(W.EnabledGrid.Foreground) },
        disabledGrid = new { background = C(Find<Border>(W.DisabledGrid).First().Background), text = C(W.DisabledGrid.Foreground), cellText = C(Find<TextBlock>(Find<DataGridCell>(W.DisabledGrid).First()).First().Foreground) },
        statusBar = new { background = C(W.Status.Background), text = C(W.Status.Foreground) },
        toolBarTray = C(W.Tray.Background),
        disabledMenuItem = C(W.DisabledItem.Foreground),
        overflowButton = C(Find<ToggleButton>(W.Tools).FirstOrDefault()?.Foreground),
        calendar = $"{W.Days.ActualWidth:0.#}x{W.Days.ActualHeight:0.#}",
        days = Find<CalendarDayButton>(W.Days).Where(d => d.DataContext is DateTime t && (t == new DateTime(2026, 12, 8) || t == new DateTime(2026, 12, 16) || t == new DateTime(2027, 1, 5)))
            .Select(d => new { day = ((DateTime)d.DataContext).ToString("yyyy-MM-dd"), size = $"{d.ActualWidth:0.#}x{d.ActualHeight:0.#}", otherMonth = d.IsInactive, blackout = d.IsBlackedOut, text = C(TextBlock.GetForeground(Part<ContentPresenter>(d, "NormalText")!)), strike = Part<FrameworkElement>(d, "BlackoutStrikethrough")?.Opacity, focusStroke = C(Part<System.Windows.Shapes.Rectangle>(d, "DayButtonFocusVisual")?.Stroke) }),
    });

    [DevFlowAction("evidence.popup", Description = "Geometry, border and shadow of the open popup")]
    public static string PopupData(string name) => Ui(() => PopupDataCore(name));

    static string PopupDataCore(string name)
    {
        FrameworkElement owner = name switch { "combo" or "combo-flipped" => W.Combo, "context" => W.Box, "tooltip" => W.TipButton, "overflow" => W.Tools, _ => W.FileItem };
        var all = PresentationSource.CurrentSources.OfType<PresentationSource>().Select(s => s.RootVisual).OfType<FrameworkElement>().Where(r => r is not Window && r.IsVisible);
        var own = owner.PointToScreen(new Point());
        return Json(new
        {
            owner = new { left = own.X, top = own.Y, right = own.X + owner.ActualWidth, bottom = own.Y + owner.ActualHeight },
            popups = all.Select(root =>
            {
                var p = root.PointToScreen(new Point());
                var borders = Find<Border>(root).Where(b => b.Background is not null && b.ActualWidth > 20 && b.ActualHeight > 10).ToList();
                var b = borders.FirstOrDefault(x => x.Effect is not null) ?? borders.FirstOrDefault();
                var q = b?.PointToScreen(new Point());
                return new
                {
                    window = $"{p.X:0},{p.Y:0} {root.ActualWidth:0}x{root.ActualHeight:0}",
                    border = b is null ? null : $"{q!.Value.X:0},{q.Value.Y:0} {b.ActualWidth:0}x{b.ActualHeight:0}", name = b?.Name, background = C(b?.Background),
                    thickness = b?.BorderThickness.ToString(), padding = b?.Padding.ToString(), margin = b?.Margin.ToString(),
                    shadow = b?.Effect is DropShadowEffect s ? $"blur {s.BlurRadius} depth {s.ShadowDepth} opacity {s.Opacity}" : "none",
                };
            }),
        });
    }

    static string C(object? brush) => brush is SolidColorBrush s ? s.Opacity == 1 ? s.Color.ToString() : $"{s.Color} opacity {s.Opacity}" : brush?.GetType().Name ?? "none";
    static string Json(object value) => JsonSerializer.Serialize(value);
    static T? Part<T>(Control owner, string name) where T : class => owner.Template?.FindName(name, owner) as T;

    static IEnumerable<T> Find<T>(DependencyObject root) where T : DependencyObject
    {
        for (int i = 0; i < VisualTreeHelper.GetChildrenCount(root); i++)
        {
            var child = VisualTreeHelper.GetChild(root, i);
            if (child is T t) yield return t;
            foreach (var deeper in Find<T>(child)) yield return deeper;
        }
    }
}
