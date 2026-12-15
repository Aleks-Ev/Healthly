using System.Security.Cryptography;
using System.Text;

namespace HealthlyApi.Services.Security;

// Шифрование хранимых медицинских данных (AES-256-GCM): файлы анализов на диске и чувствительные поля в базе
// (значения показателей, ответы ИИ, переписка с чатом, телефон).
//
// Ключ — Encryption:Key (32 байта в Base64) в user-secrets, в Docker — DATA_ENCRYPTION_KEY в .env; в репозиторий не попадает.
// Из одного главного ключа (HKDF) выводятся два независимых: для файлов и для полей БД.
// GCM не только скрывает данные, но и проверяет их целостность: подменённый шифротекст не расшифруется (исключение).
//
// Формат: поле БД — "enc1:" + Base64(nonce 12 | tag 16 | шифротекст); файл — "HLENC1" + nonce + tag + шифротекст.
// Данные без префикса считаются старыми незашифрованными и читаются как есть — так переход на шифрование не ломает
// существующую базу; при запуске DbInitializer дошифровывает их (EncryptExistingDataAsync).
//
// ВАЖНО: потеря ключа = потеря всех зашифрованных данных. Ключ хранить в надёжном месте отдельно от резервных копий базы.
public sealed class DataCipher
{
    public const string FieldPrefix = "enc1:";
    private static readonly byte[] FileMagic = "HLENC1"u8.ToArray();
    private const int NonceSize = 12;
    private const int TagSize = 16;

    // Текущий шифр приложения (задаётся в Program.cs). null — шифрование выключено (локальная разработка без ключа, тесты)
    public static DataCipher? Current { get; private set; }

    private readonly byte[] _fieldKey;
    private readonly byte[] _fileKey;

    public DataCipher(byte[] masterKey)
    {
        if (masterKey.Length != 32)
        {
            throw new ArgumentException("Encryption:Key must be exactly 32 bytes (Base64 of 32 random bytes).", nameof(masterKey));
        }
        _fieldKey = HKDF.DeriveKey(HashAlgorithmName.SHA256, masterKey, 32, info: "healthly-db-fields-v1"u8.ToArray());
        _fileKey = HKDF.DeriveKey(HashAlgorithmName.SHA256, masterKey, 32, info: "healthly-files-v1"u8.ToArray());
    }

    // Base64 → шифр; пустой ключ → null (шифрование выключено)
    public static DataCipher? FromBase64(string? key)
    {
        if (string.IsNullOrWhiteSpace(key))
        {
            return null;
        }
        byte[] bytes;
        try
        {
            bytes = Convert.FromBase64String(key.Trim());
        }
        catch (FormatException)
        {
            throw new InvalidOperationException("Encryption:Key is not valid Base64. Generate one with: openssl rand -base64 32");
        }
        return new DataCipher(bytes);
    }

    public static void Configure(DataCipher? cipher) => Current = cipher;

    public static string NewKey() => Convert.ToBase64String(RandomNumberGenerator.GetBytes(32));

    // ---- Поля базы данных ----

    public string EncryptField(string plain)
    {
        var data = Seal(_fieldKey, Encoding.UTF8.GetBytes(plain));
        return FieldPrefix + Convert.ToBase64String(data);
    }

    public string DecryptField(string stored) =>
        Encoding.UTF8.GetString(Open(_fieldKey, Convert.FromBase64String(stored[FieldPrefix.Length..])));

    public static bool IsEncryptedField(string? value) => value != null && value.StartsWith(FieldPrefix, StringComparison.Ordinal);

    // Для конвертера EF: шифруем, если ключ задан; читаем и зашифрованные, и старые открытые значения
    public static string Protect(string value) =>
        Current == null || string.IsNullOrEmpty(value) ? value : Current.EncryptField(value);

    public static string Unprotect(string value)
    {
        if (!IsEncryptedField(value))
        {
            return value;
        }
        if (Current == null)
        {
            throw new InvalidOperationException("The database contains encrypted data, but Encryption:Key is not configured.");
        }
        return Current.DecryptField(value);
    }

    // ---- Файлы ----

    public byte[] EncryptFile(byte[] plain)
    {
        var sealedData = Seal(_fileKey, plain);
        var result = new byte[FileMagic.Length + sealedData.Length];
        FileMagic.CopyTo(result, 0);
        sealedData.CopyTo(result, FileMagic.Length);
        return result;
    }

    public byte[] DecryptFile(byte[] stored) => Open(_fileKey, stored.AsSpan(FileMagic.Length).ToArray());

    public static bool IsEncryptedFile(ReadOnlySpan<byte> content) => content.StartsWith(FileMagic);

    // nonce | tag | шифротекст. Nonce случайный для каждой записи (одинаковые значения дают разный шифротекст)
    private static byte[] Seal(byte[] key, byte[] plain)
    {
        var result = new byte[NonceSize + TagSize + plain.Length];
        var nonce = result.AsSpan(0, NonceSize);
        RandomNumberGenerator.Fill(nonce);
        using var aes = new AesGcm(key, TagSize);
        aes.Encrypt(nonce, plain, result.AsSpan(NonceSize + TagSize), result.AsSpan(NonceSize, TagSize));
        return result;
    }

    private static byte[] Open(byte[] key, byte[] data)
    {
        if (data.Length < NonceSize + TagSize)
        {
            throw new CryptographicException("Encrypted data is too short.");
        }
        var plain = new byte[data.Length - NonceSize - TagSize];
        using var aes = new AesGcm(key, TagSize);
        aes.Decrypt(data.AsSpan(0, NonceSize), data.AsSpan(NonceSize + TagSize), data.AsSpan(NonceSize, TagSize), plain);
        return plain;
    }
}
