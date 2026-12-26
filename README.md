# .NET MAUI: `MinimumDate = DateTime.MinValue` crashes a Windows app ahead of UTC

```csharp
var datePicker = new DatePicker { MinimumDate = DateTime.MinValue };
// Windows, time zone ahead of UTC: showing it ends the app with ArgumentOutOfRangeException
```

Issue: https://github.com/dotnet/maui/issues/42468

## Run it

On Windows, with the .NET 11.0.100 SDK:

```sh
dotnet workload install maui-windows --version 11.0.100.1
dotnet run
```

The page shows your time zone. The bug needs one ahead of UTC (Europe, Asia, Africa, Australia). To change it, run `tzutil /s "W. Europe Standard Time"` before starting the app. `tzutil /g` shows the current one, so you can set it back.

Press **Add a DatePicker with MinimumDate = DateTime.MinValue**.

## Expected and actual

| Time zone | `MinimumDate` | Expected | Actual |
| --- | --- | --- | --- |
| Ahead of UTC | `DateTime.MinValue` | A DatePicker | The app crashes |
| UTC | `DateTime.MinValue` | A DatePicker | A DatePicker |
| Ahead of UTC | `DateTime.MinValue` with `DateTimeKind.Utc` | A DatePicker | A DatePicker |

## Workaround

```csharp
datePicker.MinimumDate = DateTime.SpecifyKind(DateTime.MinValue, DateTimeKind.Utc);
```

A bound `DateTime` property that has no value yet is also `DateTime.MinValue`. Give it this value or another real date before the page shows.

## Automated run

[The workflow](.github/workflows/repro.yml) runs the three rows of the table on `windows-latest`, with W. Europe Standard Time as the time zone ahead of UTC. It is green only when:

- the first row crashes with `ArgumentOutOfRangeException` from `DatePickerExtensions.UpdateMinimumDate`, and
- the other two rows show the DatePicker and exit cleanly.

The logs and pictures of each run are in its `windows` artifact.

`ci/run.ps1` changes the time zone and culture of the machine and sets both back. It is meant for a CI runner.

## Versions

- .NET SDK 11.0.100, workload set 11.0.100.1. The workflow run linked in the issue used SDK 11.0.101, because `global.json` accepts later patches.
- Microsoft.Maui.Controls 11.0.20
- GitHub's `windows-latest` runner
