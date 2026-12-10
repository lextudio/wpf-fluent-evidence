# WPF Fluent evidence

Shows and measures problems of the Fluent theme that ships with WPF, on stock WPF on Windows, in GitHub Actions.

One small WPF app runs in Light, Dark and a contrast theme, each with three themes:

| Name | Fluent theme |
|---|---|
| `stock` | the one in the installed .NET 10 |
| `main` | the one in dotnet/wpf `main` |
| `fixed` | the same with the patches in [`patches/`](patches) |

[DevFlow](https://github.com/lextudio/ui-labs) runs inside the app. `eng/collect.ps1` uses it to open popups, move the focus and read the colors from the running controls, and
takes a screenshot of the screen after each step. `results/` holds the measured values and cropped screenshots of [run 48493548419](https://github.com/lextudio/wpf-fluent-evidence/actions/runs/48493548419) (Windows Server 2025, .NET 10.0.15); every run uploads its full output as an artifact.
The names there are `<theme>-<source>`; `Contrast` is the contrast theme "High Contrast White", which Windows 11 calls Desert.

`main` and `fixed` are added on top of the stock theme as application resources. The styles of `Window` and `DocumentViewer` are left out of them, because they use internal types of WPF.

## License

MIT. The themes are fetched from dotnet/wpf (MIT) at build time.
