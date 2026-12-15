using System.Security.Cryptography;
using System.Text;
using HealthlyApi.Data;
using HealthlyApi.Models;
using Microsoft.EntityFrameworkCore;

namespace HealthlyApi.Services;

// Одноразовые токены для ссылок из писем (UserToken): создать и «погасить».
// Токен — 32 случайных байта (Base64Url) в ссылке; в базе только его SHA-256 хеш
public class UserTokenService
{
    public static readonly TimeSpan ConfirmEmailLifetime = TimeSpan.FromHours(48);
    public static readonly TimeSpan ResetPasswordLifetime = TimeSpan.FromMinutes(30);

    private readonly AppDbContext _context;

    public UserTokenService(AppDbContext context)
    {
        _context = context;
    }

    public static TimeSpan LifetimeOf(string purpose) =>
        purpose == UserTokenPurposes.ResetPassword ? ResetPasswordLifetime : ConfirmEmailLifetime;

    // Новый токен; прежние неиспользованные токены того же назначения перестают работать (старое письмо — недействительно)
    public async Task<string> CreateAsync(User user, string purpose, CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;
        // Загружаем и помечаем через трекинг (а не ExecuteUpdate): так изменение видно и уже загруженным объектам контекста
        var previous = await _context.UserTokens
            .Where(t => t.UserId == user.Id && t.Purpose == purpose && t.UsedAt == null)
            .ToListAsync(cancellationToken);
        previous.ForEach(t => t.UsedAt = now);

        var token = Base64UrlEncode(RandomNumberGenerator.GetBytes(32));
        _context.UserTokens.Add(new UserToken
        {
            UserId = user.Id,
            Purpose = purpose,
            TokenHash = Hash(token),
            CreatedAt = now,
            ExpiresAt = now + LifetimeOf(purpose),
        });
        await _context.SaveChangesAsync(cancellationToken);
        return token;
    }

    // Когда для пользователя последний раз создавался токен этого назначения (защита от «спама» письмами)
    public Task<DateTime?> LastCreatedAtAsync(int userId, string purpose, CancellationToken cancellationToken = default) =>
        _context.UserTokens.Where(t => t.UserId == userId && t.Purpose == purpose)
            .MaxAsync(t => (DateTime?)t.CreatedAt, cancellationToken);

    // Пользователь, если токен существует, не истёк и не использован; токен сразу помечается использованным.
    // Изменения сохраняет вызывающий код (вместе со сменой пароля / подтверждением — одной транзакцией)
    public async Task<User?> ConsumeAsync(string? token, string purpose, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(token) || token.Length > 200)
        {
            return null;
        }
        var hash = Hash(token.Trim());
        var stored = await _context.UserTokens.Include(t => t.User)
            .FirstOrDefaultAsync(t => t.TokenHash == hash && t.Purpose == purpose, cancellationToken);
        var now = DateTime.UtcNow;
        if (stored?.User == null || stored.UsedAt != null || stored.ExpiresAt <= now)
        {
            return null;
        }
        stored.UsedAt = now;
        return stored.User;
    }

    public static string Hash(string token) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token))).ToLowerInvariant();

    private static string Base64UrlEncode(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');
}
