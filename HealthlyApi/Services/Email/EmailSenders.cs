using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Options;
using MimeKit;

namespace HealthlyApi.Services.Email;

public interface IEmailSender
{
    Task SendAsync(EmailMessage message, CancellationToken cancellationToken);
}

// Отправка через SMTP (MailKit) — любой почтовый сервис: Gmail (пароль приложения), Brevo, Mailgun, Yandex…
public class SmtpEmailSender : IEmailSender
{
    private readonly EmailOptions _options;

    public SmtpEmailSender(IOptions<EmailOptions> options)
    {
        _options = options.Value;
    }

    public async Task SendAsync(EmailMessage message, CancellationToken cancellationToken)
    {
        var mime = new MimeMessage();
        mime.From.Add(MailboxAddress.Parse(_options.From));
        mime.To.Add(MailboxAddress.Parse(message.To));
        mime.Subject = message.Subject;
        mime.Body = new BodyBuilder { HtmlBody = message.HtmlBody, TextBody = message.TextBody }.ToMessageBody();

        var smtp = _options.Smtp;
        using var client = new SmtpClient { Timeout = 20_000 };
        await client.ConnectAsync(smtp.Host, smtp.Port, smtp.UseSsl ? SecureSocketOptions.SslOnConnect : SecureSocketOptions.StartTlsWhenAvailable, cancellationToken);
        if (!string.IsNullOrEmpty(smtp.Username))
        {
            await client.AuthenticateAsync(smtp.Username, smtp.Password, cancellationToken);
        }
        await client.SendAsync(new MailKit.SendRequest(mime), cancellationToken);
        await client.DisconnectAsync(true, cancellationToken);
    }
}

// Без SMTP: письмо не уходит, а пишется в лог. Ссылка из письма — секрет (по ней можно сменить пароль),
// поэтому целиком она попадает в лог только в Development
public class LogEmailSender : IEmailSender
{
    private readonly ILogger<LogEmailSender> _logger;
    private readonly bool _isDevelopment;

    public LogEmailSender(ILogger<LogEmailSender> logger, IHostEnvironment environment)
    {
        _logger = logger;
        _isDevelopment = environment.IsDevelopment();
    }

    public Task SendAsync(EmailMessage message, CancellationToken cancellationToken)
    {
        if (_isDevelopment)
        {
            _logger.LogInformation("E-mail (SMTP not configured) to {To}: {Subject}\n{Text}", message.To, message.Subject, message.TextBody);
        }
        else
        {
            _logger.LogWarning("E-mail to {To} ({Subject}) was NOT sent: Email:Smtp:Host is not configured", message.To, message.Subject);
        }
        return Task.CompletedTask;
    }
}
