namespace Repro;

public static class MauiProgram
{
	public static MauiApp CreateMauiApp()
	{
		ReproLog.LogExceptions();
		return MauiApp.CreateBuilder().UseMauiApp<App>().Build();
	}
}

public class App : Application
{
	protected override Window CreateWindow(IActivationState? activationState) => new(new ReproPage()) { Width = 800, Height = 600 };
}
