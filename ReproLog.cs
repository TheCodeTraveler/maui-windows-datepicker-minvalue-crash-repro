using System.Diagnostics;
using System.Reflection;

namespace Repro;

// An unpackaged Windows app has no console, so the CI script passes a file in REPRO_LOG
static class ReproLog
{
	static readonly Lock fileLock = new();

	public static void LogExceptions()
	{
		// An unhandled exception can reach the handlers below without its stack, so record where it was thrown
		AppDomain.CurrentDomain.FirstChanceException += (_, e) =>
		{
			if (e.Exception is ArgumentOutOfRangeException)
			{
				Write($"THROWN {e.Exception.GetType().FullName} {new StackTrace().ToString().ReplaceLineEndings(" | ")}");
			}
		};
		AppDomain.CurrentDomain.UnhandledException += (_, e) => WriteUnhandled($"{e.ExceptionObject}");
		Microsoft.UI.Xaml.Application.Current.UnhandledException += (_, e) => WriteUnhandled($"{e.Exception}");
	}

	public static void WriteEnvironment()
	{
		var maui = typeof(DatePicker).Assembly.GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion;
		var timeZone = TimeZoneInfo.Local;
		Write($"START maui={maui} runtime={Environment.Version} os={Environment.OSVersion.Version} timeZone={timeZone.Id} offset={timeZone.BaseUtcOffset}");
	}

	public static void Write(string message)
	{
		if (Environment.GetEnvironmentVariable("REPRO_LOG") is not string path)
		{
			return;
		}

		lock (fileLock)
		{
			File.AppendAllText(path, message + Environment.NewLine);
		}
	}

	static void WriteUnhandled(string exception) => Write($"UNHANDLED {exception.ReplaceLineEndings(" | ")}");
}
