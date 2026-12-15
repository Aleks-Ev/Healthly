namespace HealthlyApi.Services.Email;

// Настройки почты (секция Email). Пароль SMTP — в user-secrets, в Docker — SMTP_PASSWORD в .env.
// Без Smtp:Host письма не отправляются, а пишутся в лог (LogEmailSender) — удобно для локальной разработки.
public class EmailOptions
{
    public string From { get; set; } = "Healthly <no-reply@healthly.local>";
    public SmtpOptions Smtp { get; set; } = new();

    public class SmtpOptions
    {
        public string Host { get; set; } = string.Empty;
        public int Port { get; set; } = 587;
        public string Username { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
        // 587 — STARTTLS (Gmail, Brevo, Mailgun…); 465 — сразу TLS
        public bool UseSsl { get; set; }

        public bool IsConfigured => !string.IsNullOrWhiteSpace(Host);
    }
}

public record EmailMessage(string To, string Subject, string HtmlBody, string TextBody);
