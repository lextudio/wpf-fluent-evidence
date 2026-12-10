using System.IO;
using System.Windows;
using LeXtudio.DevFlow.Agent.Wpf;
using Microsoft.Maui.DevFlow.Agent.Core;

namespace FluentEvidence;

/// <summary>
/// FluentEvidence.exe [Light|Dark|System] [stock|main|fixed]
/// stock: the Fluent theme of the installed .NET. main, fixed: the same, with the theme of dotnet/wpf main, without or with the
/// patches in /patches, on top of it as application resources. Use System with a Windows contrast theme.
/// </summary>
public partial class App : Application
{
    public static string Theme { get; private set; } = "Light";
    public static string Source { get; private set; } = "stock";

    protected override void OnStartup(StartupEventArgs e)
    {
        if (e.Args.Length > 0) Theme = e.Args[0];
        if (e.Args.Length > 1) Source = e.Args[1];
        DispatcherUnhandledException += (_, a) => { File.WriteAllText("crash.txt", a.Exception.ToString()); Environment.Exit(3); };
        ThemeMode = new ThemeMode(Theme);
        if (Source != "stock")
        {
            string file = SystemParameters.HighContrast ? "HC" : Theme;
            Resources.MergedDictionaries.Add(new ResourceDictionary { Source = new Uri($"pack://application:,,,/Theme/{Source}/Fluent.{file}.xaml") });
        }
        base.OnStartup(e);
        this.AddWpfDevFlowAgent(new AgentOptions { Port = 9223, RequireMutationLease = false });
    }
}
