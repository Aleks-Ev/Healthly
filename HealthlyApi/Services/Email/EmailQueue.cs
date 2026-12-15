using System.Threading.Channels;

namespace HealthlyApi.Services.Email;

// Письма отправляются в фоне: запрос (регистрация, «забыли пароль») не ждёт почтовый сервер.
// Заодно ответ «забыли пароль» приходит за одинаковое время для существующего и несуществующего e-mail —
// по времени нельзя узнать, зарегистрирован ли адрес
public class EmailQueue
{
    private readonly Channel<EmailMessage> _channel = Channel.CreateBounded<EmailMessage>(
        new BoundedChannelOptions(500) { FullMode = BoundedChannelFullMode.DropOldest });

    public void Enqueue(EmailMessage message) => _channel.Writer.TryWrite(message);

    // Для тестов: забрать письмо из очереди без ожидания
    public bool TryRead(out EmailMessage message) => _channel.Reader.TryRead(out message!);

    public IAsyncEnumerable<EmailMessage> ReadAllAsync(CancellationToken cancellationToken) => _channel.Reader.ReadAllAsync(cancellationToken);
}

public class EmailBackgroundService : BackgroundService
{
    private readonly EmailQueue _queue;
    private readonly IEmailSender _sender;
    private readonly ILogger<EmailBackgroundService> _logger;

    public EmailBackgroundService(EmailQueue queue, IEmailSender sender, ILogger<EmailBackgroundService> logger)
    {
        _queue = queue;
        _sender = sender;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await foreach (var message in _queue.ReadAllAsync(stoppingToken))
        {
            try
            {
                await _sender.SendAsync(message, stoppingToken);
            }
            catch (Exception exception) when (exception is not OperationCanceledException)
            {
                // Адрес — в лог (нужен для разбора), содержимое — нет: в нём одноразовая ссылка
                _logger.LogError(exception, "Failed to send e-mail \"{Subject}\" to {To}", message.Subject, message.To);
            }
        }
    }
}
