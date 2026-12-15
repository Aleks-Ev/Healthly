using System.Net;

namespace HealthlyApi.Services.Email;

// Тексты писем (английский — как весь интерфейс). HTML простой, со встроенными стилями: почтовые клиенты не любят CSS-файлы
public static class EmailTemplates
{
    public static EmailMessage ConfirmEmail(string to, string name, string link, TimeSpan validFor) => Build(
        to,
        "Confirm your e-mail for Healthly",
        name,
        "Please confirm that this is your e-mail address. It lets us send you a link if you ever forget your password.",
        "Confirm e-mail",
        link,
        $"The link is valid for {Hours(validFor)}. If you did not create a Healthly account, just ignore this e-mail.");

    public static EmailMessage ResetPassword(string to, string name, string link, TimeSpan validFor) => Build(
        to,
        "Reset your Healthly password",
        name,
        "We received a request to reset your password. Choose a new one with the button below.",
        "Choose a new password",
        link,
        $"The link works once and is valid for {Minutes(validFor)}. If you did not ask to reset your password, ignore this e-mail — your password stays the same.");

    private static string Hours(TimeSpan span) => $"{(int)span.TotalHours} hours";
    private static string Minutes(TimeSpan span) => $"{(int)span.TotalMinutes} minutes";

    private static EmailMessage Build(string to, string subject, string name, string intro, string button, string link, string footer)
    {
        var safeName = WebUtility.HtmlEncode(name);
        var safeLink = WebUtility.HtmlEncode(link);
        var html = $"""
            <div style="font-family:Arial,Helvetica,sans-serif;max-width:520px;margin:0 auto;padding:32px 24px;color:#2a302b;background:#f7f7f2">
              <div style="font-size:20px;font-weight:bold;margin-bottom:24px">✚ Healthly</div>
              <p style="font-size:15px">Hello, {safeName}!</p>
              <p style="font-size:15px;line-height:1.5">{WebUtility.HtmlEncode(intro)}</p>
              <p style="margin:28px 0"><a href="{safeLink}" style="background:#737f69;color:#ffffff;text-decoration:none;padding:12px 24px;border-radius:999px;font-size:14px">{WebUtility.HtmlEncode(button)}</a></p>
              <p style="font-size:12px;color:#6c736c;line-height:1.5">If the button does not work, copy this link into your browser:<br><a href="{safeLink}" style="color:#5f6b57;word-break:break-all">{safeLink}</a></p>
              <p style="font-size:12px;color:#6c736c;line-height:1.5">{WebUtility.HtmlEncode(footer)}</p>
            </div>
            """;
        var text = $"Hello, {name}!\n\n{intro}\n\n{button}: {link}\n\n{footer}\n\nHealthly";
        return new EmailMessage(to, subject, html, text);
    }
}
