using System.Globalization;
using Microsoft.UI.Xaml.Automation.Peers;
using CalendarDatePicker = Microsoft.UI.Xaml.Controls.CalendarDatePicker;
using NativeButton = Microsoft.UI.Xaml.Controls.Button;

namespace Repro;

public class ReproPage : ContentPage
{
	readonly VerticalStackLayout layout = new() { Padding = 40, Spacing = 12 };
	readonly Label observed = new() { Text = "Observed: press a button." };
	readonly Button bugButton;
	readonly Button workaroundButton;

	bool hasRunAutomatedCase;

	public ReproPage()
	{
		bugButton = CreateButton("Add a DatePicker with MinimumDate = DateTime.MinValue", DateTime.MinValue);
		workaroundButton = CreateButton("Workaround: the same value with DateTimeKind.Utc", DateTime.SpecifyKind(DateTime.MinValue, DateTimeKind.Utc));

		var timeZone = TimeZoneInfo.Local;
		layout.Add(new Label { Text = $"Time zone: {timeZone.Id}, UTC offset {timeZone.BaseUtcOffset}. The bug needs an offset above zero." });
		layout.Add(new Label { Text = "Expected: each button adds a DatePicker. With .NET MAUI 11.0.20 and an offset above zero, the first button closes the app." });
		layout.Add(observed);
		layout.Add(bugButton);
		layout.Add(workaroundButton);

		Content = layout;
		Loaded += RunAutomatedCase;
	}

	Button CreateButton(string text, DateTime minimumDate)
	{
		var button = new Button { Text = text, HorizontalOptions = LayoutOptions.Start };
		button.Clicked += (_, _) => AddDatePicker(minimumDate);
		return button;
	}

	void AddDatePicker(DateTime minimumDate)
	{
		ReproLog.Write(string.Create(CultureInfo.InvariantCulture, $"ADD DatePicker MinimumDate={minimumDate:yyyy-MM-dd} Kind={minimumDate.Kind}"));

		var datePicker = new DatePicker { MinimumDate = minimumDate, HorizontalOptions = LayoutOptions.Start };
		layout.Add(datePicker);

		if (datePicker.Handler?.PlatformView is CalendarDatePicker nativeDatePicker)
		{
			ReproLog.Write(string.Create(CultureInfo.InvariantCulture, $"SHOWN native MinDate={nativeDatePicker.MinDate:yyyy-MM-ddTHH:mmzzz}"));
			observed.Text = "Observed: the DatePicker is on the page and the app is still running.";
		}
	}

	// REPRO_CASE is "bug" or "workaround". The app presses that button as a user would, logs the result and quits.
	async void RunAutomatedCase(object? sender, EventArgs e)
	{
		var caseName = Environment.GetEnvironmentVariable("REPRO_CASE");
		if (caseName is null || hasRunAutomatedCase)
		{
			return;
		}

		hasRunAutomatedCase = true;
		ReproLog.WriteEnvironment();

		var button = caseName switch
		{
			"bug" => bugButton,
			"workaround" => workaroundButton,
			_ => throw new InvalidOperationException($"Unknown REPRO_CASE: {caseName}")
		};

		await Task.Delay(TimeSpan.FromSeconds(2));
		ReproLog.Write("STEP before");
		await Task.Delay(TimeSpan.FromSeconds(3));

		// Invoke raises the native Click event, so the exception takes the same route as with a mouse click
		if (button.Handler?.PlatformView is NativeButton nativeButton)
		{
			new ButtonAutomationPeer(nativeButton).Invoke();
		}

		await Task.Delay(TimeSpan.FromSeconds(3));
		ReproLog.Write("STEP after");
		await Task.Delay(TimeSpan.FromSeconds(3));
		ReproLog.Write("DONE");
		Environment.Exit(0);
	}
}
