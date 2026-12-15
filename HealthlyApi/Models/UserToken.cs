namespace HealthlyApi.Models;

// Одноразовый токен из письма: подтверждение e-mail или сброс пароля.
// В базе — только SHA-256 хеш (как у refresh-токенов): утечка базы не даёт рабочих ссылок.
// Токен действует до ExpiresAt и один раз (UsedAt); новый токен того же назначения отменяет прежние.
public class UserToken
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public User? User { get; set; }
    public string Purpose { get; set; } = string.Empty;   // UserTokenPurposes
    public string TokenHash { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime ExpiresAt { get; set; }
    public DateTime? UsedAt { get; set; }
}

public static class UserTokenPurposes
{
    public const string ConfirmEmail = "ConfirmEmail";
    public const string ResetPassword = "ResetPassword";
}
