using System.Windows;

namespace FluentEvidence;

public class Person
{
    public string Name { get; set; } = "";
    public bool Active { get; set; }
}

public partial class MainWindow : Window
{
    public static MainWindow Current { get; private set; } = null!;

    public MainWindow()
    {
        Current = this;
        InitializeComponent();
        EnabledGrid.ItemsSource = new List<Person> { new() { Name = "Ada", Active = true }, new() { Name = "Grace" } };
        DisabledGrid.ItemsSource = new List<Person> { new() { Name = "Ada", Active = true }, new() { Name = "Grace" } };
    }
}
