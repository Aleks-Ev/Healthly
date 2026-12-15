using System.Security.Cryptography;
using HealthlyApi.Controllers;
using HealthlyApi.Data;
using HealthlyApi.Dtos;
using HealthlyApi.Models;
using HealthlyApi.Services;
using HealthlyApi.Services.Email;
using HealthlyApi.Services.Reports;
using HealthlyApi.Services.Security;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;

namespace HealthlyApi.Tests;

// Этап 9: шифрование хранения, письма (сброс пароля, подтверждение e-mail), PDF-отчёт и пояснения к показателям

public class DataCipherTests
{
    private static DataCipher NewCipher() => DataCipher.FromBase64(DataCipher.NewKey())!;

    [Fact]
    public void Field_round_trip_and_random_nonce()
    {
        var cipher = NewCipher();
        var first = cipher.EncryptField("5.4");
        var second = cipher.EncryptField("5.4");

        Assert.StartsWith(DataCipher.FieldPrefix, first);
        Assert.NotEqual(first, second); // одинаковые значения — разный шифротекст (по нему нельзя угадать значение)
        Assert.Equal("5.4", cipher.DecryptField(first));
        Assert.Equal("Привет, İstanbul ş ğ", cipher.DecryptField(cipher.EncryptField("Привет, İstanbul ş ğ")));
    }

    [Fact]
    public void Tampered_or_foreign_data_does_not_decrypt()
    {
        var cipher = NewCipher();
        var stored = cipher.EncryptField("128");
        var bytes = Convert.FromBase64String(stored[DataCipher.FieldPrefix.Length..]);
        bytes[^1] ^= 0x01;
        var tampered = DataCipher.FieldPrefix + Convert.ToBase64String(bytes);

        Assert.ThrowsAny<CryptographicException>(() => cipher.DecryptField(tampered));
        Assert.ThrowsAny<CryptographicException>(() => NewCipher().DecryptField(stored)); // чужой ключ
    }

    [Fact]
    public void File_round_trip_and_marker()
    {
        var cipher = NewCipher();
        var pdf = "%PDF-1.4 test"u8.ToArray();
        var stored = cipher.EncryptFile(pdf);

        Assert.True(DataCipher.IsEncryptedFile(stored));
        Assert.False(DataCipher.IsEncryptedFile(pdf));
        Assert.DoesNotContain((byte)'%', stored.Skip(6).Take(4)); // содержимое не видно открытым текстом
        Assert.Equal(pdf, cipher.DecryptFile(stored));
    }

    [Theory]
    [InlineData("")]
    [InlineData("not base64 !!!")]
    public void Bad_keys_are_rejected(string key)
    {
        if (key.Length == 0)
        {
            Assert.Null(DataCipher.FromBase64(key)); // пустой — шифрование выключено
            return;
        }
        Assert.Throws<InvalidOperationException>(() => DataCipher.FromBase64(key));
    }

    [Fact]
    public void Key_must_be_32_bytes() =>
        Assert.Throws<ArgumentException>(() => new DataCipher(new byte[16]));
}

// Тесты, которые включают шифрование для всего приложения (DataCipher.Current — общий),
// выполняются отдельно от остальных, чтобы не мешать параллельным тестам
[CollectionDefinition(Name, DisableParallelization = true)]
public class EncryptionCollection
{
    public const string Name = "Global encryption";
}

[Collection(EncryptionCollection.Name)]
public class StorageEncryptionTests : IDisposable
{
    private readonly string _uploads = Path.Combine(Path.GetTempPath(), "healthly-enc-tests-" + Guid.NewGuid().ToString("N"));

    public StorageEncryptionTests() => DataCipher.Configure(DataCipher.FromBase64(DataCipher.NewKey()));

    public void Dispose()
    {
        DataCipher.Configure(null);
        if (Directory.Exists(_uploads))
        {
            Directory.Delete(_uploads, recursive: true);
        }
    }

    [Fact]
    public async Task Database_fields_are_encrypted_and_old_plain_values_still_read()
    {
        using var database = new ChatTestDatabase();
        int userId;
        await using (var db = database.CreateContext())
        {
            var user = new User { Email = "enc@example.com", FullName = "Enc Test", PhoneNumber = "+905551112233" };
            var document = new MedicalDocument { User = user, OriginalFileName = "a.pdf", FilePath = "a.pdf", ContentType = "application/pdf" };
            document.TestResults.Add(new TestResult { TestName = "Glucose", Value = "5.4", Unit = "mmol/L", ReferenceRange = "3.9-5.6" });
            db.MedicalDocuments.Add(document);
            db.ChatMessages.Add(new ChatMessage { User = user, Role = "user", Content = "My glucose is 5.4" });
            await db.SaveChangesAsync();
            userId = user.Id;
        }

        await using (var db = database.CreateContext())
        {
            // В самой базе — шифротекст
            var rawValue = await db.Database.SqlQueryRaw<string>("SELECT \"Value\" AS \"Value\" FROM \"TestResults\"").SingleAsync();
            var rawPhone = await db.Database.SqlQueryRaw<string>("SELECT \"PhoneNumber\" AS \"Value\" FROM \"Users\"").SingleAsync();
            var rawChat = await db.Database.SqlQueryRaw<string>("SELECT \"Content\" AS \"Value\" FROM \"ChatMessages\"").SingleAsync();
            Assert.All(new[] { rawValue, rawPhone, rawChat }, raw => Assert.StartsWith(DataCipher.FieldPrefix, raw));
            Assert.DoesNotContain("5.4", rawValue);

            // В коде — обычные значения
            Assert.Equal("5.4", (await db.TestResults.SingleAsync()).Value);
            Assert.Equal("+905551112233", (await db.Users.SingleAsync(u => u.Id == userId)).PhoneNumber);
            Assert.Equal("My glucose is 5.4", (await db.ChatMessages.SingleAsync()).Content);

            // Строка, сохранённая до включения шифрования, читается как есть
            await db.Database.ExecuteSqlRawAsync("UPDATE \"TestResults\" SET \"Value\" = '6.1'");
        }
        await using (var db = database.CreateContext())
        {
            Assert.Equal("6.1", (await db.TestResults.SingleAsync()).Value);
        }
    }

    [Fact]
    public async Task Startup_check_rejects_a_wrong_or_missing_key()
    {
        using var database = new ChatTestDatabase();
        await using (var db = database.CreateContext())
        {
            await DbInitializer.VerifyEncryptionKeyAsync(db); // данных нет — проверять нечего
            db.Users.Add(new User { Email = "k@example.com", FullName = "Key Test", PhoneNumber = "+905550000000" });
            await db.SaveChangesAsync();
            await DbInitializer.VerifyEncryptionKeyAsync(db); // правильный ключ
        }

        await using (var db = database.CreateContext())
        {
            DataCipher.Configure(DataCipher.FromBase64(DataCipher.NewKey()));
            var wrong = await Assert.ThrowsAsync<InvalidOperationException>(() => DbInitializer.VerifyEncryptionKeyAsync(db));
            Assert.Contains("does not match", wrong.Message);

            DataCipher.Configure(null);
            var missing = await Assert.ThrowsAsync<InvalidOperationException>(() => DbInitializer.VerifyEncryptionKeyAsync(db));
            Assert.Contains("is not set", missing.Message);
        }
    }

    [Fact]
    public async Task Files_are_encrypted_on_disk_and_plain_old_files_are_encrypted_later()
    {
        var storage = Storage();
        var content = "%PDF-1.4 lab report"u8.ToArray();
        var stored = await storage.SaveAsync(content, ".pdf");

        var onDisk = await File.ReadAllBytesAsync(Path.Combine(_uploads, stored));
        Assert.True(DataCipher.IsEncryptedFile(onDisk));
        Assert.Equal(content, ReadAll(storage.OpenRead(stored)!));

        // Старый открытый файл: читается, а при запуске шифруется
        await File.WriteAllBytesAsync(Path.Combine(_uploads, "old.pdf"), content);
        Assert.Equal(content, ReadAll(storage.OpenRead("old.pdf")!));
        Assert.Equal(1, await storage.EncryptPlaintextFilesAsync());
        Assert.True(DataCipher.IsEncryptedFile(await File.ReadAllBytesAsync(Path.Combine(_uploads, "old.pdf"))));
        Assert.Equal(content, ReadAll(storage.OpenRead("old.pdf")!));
        Assert.Equal(0, await storage.EncryptPlaintextFilesAsync()); // повторно — нечего шифровать
    }

    private FileStorageService Storage()
    {
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Storage:UploadsPath"] = _uploads }).Build();
        return new FileStorageService(configuration, new TempEnvironment());
    }

    private static byte[] ReadAll(Stream stream)
    {
        using var buffer = new MemoryStream();
        stream.CopyTo(buffer);
        stream.Dispose();
        return buffer.ToArray();
    }

    private sealed class TempEnvironment : IWebHostEnvironment
    {
        public string WebRootPath { get; set; } = Path.GetTempPath();
        public IFileProvider WebRootFileProvider { get; set; } = new NullFileProvider();
        public string ApplicationName { get; set; } = "HealthlyApi.Tests";
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
        public string ContentRootPath { get; set; } = Path.GetTempPath();
        public string EnvironmentName { get; set; } = "Production";
    }
}

public class EmailLinkTests
{
    private const string Email = "selin@example.com";
    private const string Password = "Old-Password-1";

    private sealed record Setup(ChatTestDatabase Database, EmailQueue Emails) : IDisposable
    {
        public void Dispose() => Database.Dispose();
    }

    private static Setup Create(bool confirmed = true)
    {
        var database = new ChatTestDatabase();
        var user = new User { Email = Email, FullName = "Selin Yildiz", Role = Roles.Patient, EmailConfirmedAt = confirmed ? DateTime.UtcNow : null };
        user.PasswordHash = new PasswordService().Hash(user, Password);
        database.AddUser(user);
        return new Setup(database, new EmailQueue());
    }

    private static AuthController Controller(AppDbContext db, EmailQueue emails, bool requireConfirmed = false)
    {
        var jwt = Options.Create(new JwtOptions { Issuer = "test", Audience = "test", Key = new string('k', 64) });
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["App:PublicUrl"] = "https://site.example",
            ["Auth:RequireConfirmedEmail"] = requireConfirmed ? "true" : "false",
        }).Build();
        var services = new ServiceCollection().AddLogging().AddMvcCore().Services.BuildServiceProvider();
        return new AuthController(db, new PasswordService(), new TokenService(jwt), new RefreshTokenService(db, jwt, NullLogger<RefreshTokenService>.Instance),
            new UserTokenService(db), emails, configuration)
        {
            ControllerContext = new ControllerContext { HttpContext = new DefaultHttpContext { RequestServices = services } },
        };
    }

    private static string TokenFrom(EmailMessage message)
    {
        var start = message.TextBody.IndexOf("token=", StringComparison.Ordinal) + "token=".Length;
        var end = message.TextBody.IndexOfAny(['\n', ' '], start);
        return Uri.UnescapeDataString(message.TextBody[start..end]);
    }

    [Fact]
    public async Task Forgot_password_answers_the_same_for_unknown_email_and_sends_nothing()
    {
        using var setup = Create();
        await using var db = setup.Database.CreateContext();

        var result = await Controller(db, setup.Emails).ForgotPassword(new ForgotPasswordRequest { Email = "nobody@example.com" });

        Assert.IsType<AcceptedResult>(result);
        Assert.False(setup.Emails.TryRead(out _));
    }

    [Fact]
    public async Task Reset_link_changes_the_password_once()
    {
        using var setup = Create();
        await using (var db = setup.Database.CreateContext())
        {
            Assert.IsType<AcceptedResult>(await Controller(db, setup.Emails).ForgotPassword(new ForgotPasswordRequest { Email = Email.ToUpperInvariant() }));
        }
        Assert.True(setup.Emails.TryRead(out var email));
        Assert.Equal(Email, email.To);
        Assert.Contains("https://site.example/reset-password?token=", email.TextBody);
        var token = TokenFrom(email);

        await using (var db = setup.Database.CreateContext())
        {
            Assert.IsType<NoContentResult>(await Controller(db, setup.Emails).ResetPassword(new ResetPasswordRequest { Token = token, NewPassword = "New-Password-2" }));
        }
        await using (var db = setup.Database.CreateContext())
        {
            var user = await db.Users.SingleAsync();
            Assert.True(new PasswordService().Verify(user, "New-Password-2"));
            Assert.False(new PasswordService().Verify(user, Password));

            // Ссылка одноразовая
            var again = await Controller(db, setup.Emails).ResetPassword(new ResetPasswordRequest { Token = token, NewPassword = "Third-Password-3" });
            Assert.Equal(StatusCodes.Status400BadRequest, Assert.IsAssignableFrom<ObjectResult>(again).StatusCode);
        }
    }

    [Fact]
    public async Task Expired_or_replaced_tokens_do_not_work()
    {
        using var setup = Create();
        await using var db = setup.Database.CreateContext();
        var tokens = new UserTokenService(db);
        var user = await db.Users.SingleAsync();

        var first = await tokens.CreateAsync(user, UserTokenPurposes.ResetPassword);
        var second = await tokens.CreateAsync(user, UserTokenPurposes.ResetPassword);
        Assert.Null(await tokens.ConsumeAsync(first, UserTokenPurposes.ResetPassword)); // новый токен отменил старый
        Assert.Null(await tokens.ConsumeAsync(second, UserTokenPurposes.ConfirmEmail));  // другое назначение

        await db.UserTokens.ExecuteUpdateAsync(t => t.SetProperty(x => x.ExpiresAt, DateTime.UtcNow.AddMinutes(-1)));
        await using var fresh = setup.Database.CreateContext(); // ExecuteUpdate не обновляет уже загруженные объекты
        Assert.Null(await new UserTokenService(fresh).ConsumeAsync(second, UserTokenPurposes.ResetPassword)); // истёк
        Assert.Null(await tokens.ConsumeAsync("garbage", UserTokenPurposes.ResetPassword));
    }

    [Fact]
    public async Task Tokens_are_stored_only_as_hashes()
    {
        using var setup = Create();
        await using var db = setup.Database.CreateContext();
        var token = await new UserTokenService(db).CreateAsync(await db.Users.SingleAsync(), UserTokenPurposes.ConfirmEmail);

        var stored = await db.UserTokens.SingleAsync();
        Assert.NotEqual(token, stored.TokenHash);
        Assert.Equal(UserTokenService.Hash(token), stored.TokenHash);
    }

    [Fact]
    public async Task Confirmation_link_confirms_the_email()
    {
        using var setup = Create(confirmed: false);
        string token;
        await using (var db = setup.Database.CreateContext())
        {
            token = await new UserTokenService(db).CreateAsync(await db.Users.SingleAsync(), UserTokenPurposes.ConfirmEmail);
            Assert.False((await db.Users.SingleAsync()).ToResponse().EmailConfirmed);
        }
        await using (var db = setup.Database.CreateContext())
        {
            Assert.IsType<NoContentResult>(await Controller(db, setup.Emails).ConfirmEmail(new ConfirmEmailRequest { Token = token }));
        }
        await using (var db = setup.Database.CreateContext())
        {
            Assert.True((await db.Users.SingleAsync()).ToResponse().EmailConfirmed);
        }
    }

    [Fact]
    public async Task Strict_mode_blocks_login_until_confirmed_and_sends_a_new_link()
    {
        using var setup = Create(confirmed: false);
        await using var db = setup.Database.CreateContext();

        var result = await Controller(db, setup.Emails, requireConfirmed: true).Login(new LoginRequest { Email = Email, Password = Password });

        Assert.Equal(StatusCodes.Status403Forbidden, Assert.IsAssignableFrom<ObjectResult>(result.Result).StatusCode);
        Assert.True(setup.Emails.TryRead(out var email));
        Assert.Contains("/verify-email?token=", email.TextBody);
    }

    [Fact]
    public async Task Default_mode_lets_unconfirmed_users_log_in()
    {
        using var setup = Create(confirmed: false);
        await using var db = setup.Database.CreateContext();

        var result = await Controller(db, setup.Emails).Login(new LoginRequest { Email = Email, Password = Password });

        Assert.False(Assert.IsType<AuthResponse>(result.Value).User.EmailConfirmed);
    }

    [Fact]
    public void Email_templates_escape_names()
    {
        var message = EmailTemplates.ResetPassword("a@example.com", "<script>", "https://x/reset-password?token=abc", UserTokenService.ResetPasswordLifetime);
        Assert.DoesNotContain("<script>", message.HtmlBody);
        Assert.Contains("30 minutes", message.TextBody);
    }
}

public class HealthReportPdfTests
{
    static HealthReportPdfTests() => QuestPDF.Settings.License = QuestPDF.Infrastructure.LicenseType.Community;

    private static IndicatorTrend Trend(params (int Day, double Value, bool Abnormal)[] points) => new(
        "Glucose", "mmol/L", "3.9-5.6", 3.9, 5.6,
        points.Select((p, i) => new TrendPoint(i, new DateTime(2026, 1, 1).AddDays(p.Day), p.Value, p.Abnormal, false)).ToList(),
        "Blood sugar.");

    [Fact]
    public void Generates_a_pdf_with_table_and_charts()
    {
        var user = new User { Id = 1, Email = "p@example.com", FullName = "Selin Yıldız", Gender = Genders.Female, DateOfBirth = new DateOnly(1985, 3, 14), PatientCode = "HL-ABC123" };
        var report = new UserReportResponse(user.ToResponse(), 2, 2, 1, new DateTime(2026, 12, 1),
        [
            new ReportIndicator("Glucose", "6.1", "mmol/L", "3.9-5.6", true, false, new DateTime(2026, 12, 1), 2, 1, "Blood sugar."),
        ]);

        var pdf = HealthReportPdf.Generate(report, [Trend((0, 5.2, false), (60, 6.1, true))], new DateTime(2026, 12, 15));

        Assert.True(pdf.Length > 1000);
        Assert.Equal("%PDF", System.Text.Encoding.ASCII.GetString(pdf, 0, 4));
    }

    [Fact]
    public void Empty_report_still_renders()
    {
        var user = new User { Id = 1, Email = "p@example.com", FullName = "New Patient" };
        var report = new UserReportResponse(user.ToResponse(), 0, 0, 0, null, []);
        Assert.Equal("%PDF", System.Text.Encoding.ASCII.GetString(HealthReportPdf.Generate(report, [], DateTime.UtcNow), 0, 4));
    }

    [Fact]
    public void Sparkline_marks_out_of_range_points_and_draws_the_band()
    {
        var svg = HealthReportPdf.Sparkline(Trend((0, 5.0, false), (30, 7.0, true), (60, 5.5, false)));

        Assert.Contains("<polyline", svg);
        Assert.Contains("<rect", svg);
        Assert.Contains("#b4643c", svg); // точка вне нормы
        Assert.Equal(3, svg.Split("<circle").Length - 1);
    }
}

public class ReferenceDescriptionTests
{
    [Fact]
    public void Every_reference_row_has_a_plain_language_description_without_numbers()
    {
        var rows = ReferenceValuesCsv.Load(Path.Combine(AppContext.BaseDirectory, "Data", "reference-values.csv"));
        Assert.All(rows, row =>
        {
            Assert.False(string.IsNullOrWhiteSpace(row.Description), row.MetricName);
            Assert.True(row.Description.Length <= 1000, row.MetricName);
            // Числа норм живут только в Min/Max — в пояснении их быть не должно (кроме названий вроде T4, B12, HbA1c)
            Assert.DoesNotMatch(@"\d+(\.\d+)?\s*(mmol|mg|g/|%|U/L|ng|pg|fL)", row.Description);
        });
    }

    [Fact]
    public void Files_without_the_description_column_still_load()
    {
        var csv = "Metric,Aliases,Sex,AgeFrom,AgeTo,Min,Max,CriticalLow,CriticalHigh,Unit,Category,Specialty,Source,ReviewedBy,ReviewedAt\n" +
                  "Glucose,GLU,Any,18,,3.9,5.6,,,mmol/L,Biochemistry,Endocrinologist,test,,\n";
        var row = Assert.Single(ReferenceValuesCsv.Parse(csv));
        Assert.Equal(string.Empty, row.Description);
    }
}
