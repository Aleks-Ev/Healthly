using System.Text;
using Microsoft.EntityFrameworkCore;
using HealthlyApi.Dtos;
using HealthlyApi.Models;
using HealthlyApi.Services;

namespace HealthlyApi.Data;

// Подготовка базы при запуске API (вызывается из Program.cs):
// 1. Database:MigrateOnStartup = true → применить миграции (включено в Docker; локально — dotnet ef database update).
// 2. Во всех окружениях: администратор из SeedAdmin:Email / SeedAdmin:Password (user-secrets, в Docker — .env),
//    если его ещё нет. Так у публичного демо-сервера (Production, без демо-аккаунтов) появляется первый админ.
//    ShowcaseData:Enabled + ShowcaseData:Password → витринные врачи, лаборатории и пациенты с историей (ShowcaseDataSeeder).
// 3. Только в Development:
//    - DemoData:Enabled = true → три демо-аккаунта с историей анализов за последние 6 месяцев
//      (глюкоза, холестерин, гемоглобин), чтобы графики Health Trends сразу показывали динамику.
//
// Правила для демо-данных (ничего не ломаем):
//    - аккаунт создаётся, только если email свободен; пароль существующего аккаунта не меняется;
//    - история добавляется, только если у аккаунта нет ни одного документа;
//    - DemoData:ResetHistory = true → удалить документы демо-аккаунтов и создать историю заново
//      (даты считаются от сегодняшнего дня, поэтому так можно «освежить» графики).
public static class DbInitializer
{
    // Пароли демо-аккаунтов — только для локальной разработки (в Production сидинг не запускается)
    public const string PatientEmail = "patient@healthly.com";
    public const string PatientPassword = "Patient123!";
    public const string DoctorEmail = "doctor@healthly.com";
    public const string DoctorPassword = "Doctor123!";
    public const string AdminEmail = "admin@healthly.com";
    public const string AdminPassword = "Admin123!";
    public const string LabStaffEmail = "lab@healthly.com";
    public const string LabStaffPassword = "Lab123!";
    private const string DemoLaboratoryName = "Healthly Partner Lab — Istanbul";

    // Сколько месяцев истории и сколько дней назад был последний анализ
    private const int HistoryMonths = 6;
    private const int LatestVisitDaysAgo = 7;

    // Референсные диапазоны показателей (взрослые)
    private const string GlucoseRange = "3.9-5.6";       // ммоль/л, натощак
    private const string CholesterolRange = "<5.2";      // ммоль/л, общий
    private const string HemoglobinFemaleRange = "120-150";
    private const string HemoglobinMaleRange = "130-170"; // г/л

    // Профиль демо-аккаунта и его анализы: значения от самого старого к самому свежему (по одному в месяц)
    private record DemoAccount(
        User User,
        string Password,
        decimal[] Glucose,
        decimal[] Cholesterol,
        decimal[] Hemoglobin,
        string HemoglobinRange,
        bool AddPendingDocument);

    public static async Task InitializeAsync(WebApplication app)
    {
        using var scope = app.Services.CreateScope();
        var services = scope.ServiceProvider;
        var context = services.GetRequiredService<AppDbContext>();

        if (app.Configuration.GetValue<bool>("Database:MigrateOnStartup"))
        {
            await context.Database.MigrateAsync();
        }

        await SyncReferenceValuesAsync(app, context);

        // Шифрование хранимых данных: сначала проверить, что ключ тот же, которым данные уже зашифрованы,
        // затем дошифровать то, что было сохранено до включения ключа
        await VerifyEncryptionKeyAsync(context);
        if (HealthlyApi.Services.Security.DataCipher.Current != null)
        {
            await EncryptExistingDataAsync(app.Logger, context, services.GetRequiredService<FileStorageService>());
        }
        else
        {
            app.Logger.LogWarning("Encryption:Key is not set: medical files and fields are stored WITHOUT encryption (fine for local development only)");
        }
        // Пациентам, зарегистрированным до появления Healthly ID, — выдать код (во всех окружениях)
        await PatientCodes.AssignMissingAsync(context);

        var passwords = services.GetRequiredService<PasswordService>();
        await SeedAdminFromSecretsAsync(app, context, passwords);

        // Витринные данные для показа проекта (в любом окружении, только если явно включены) — см. ShowcaseDataSeeder
        if (app.Configuration.GetValue<bool>("ShowcaseData:Enabled"))
        {
            var showcasePassword = app.Configuration["ShowcaseData:Password"];
            if (string.IsNullOrWhiteSpace(showcasePassword) || showcasePassword.Length < 8)
            {
                app.Logger.LogWarning("ShowcaseData:Enabled is true, but ShowcaseData:Password is missing or shorter than 8 characters; showcase data skipped");
            }
            else
            {
                await ShowcaseDataSeeder.SeedAsync(app.Logger, context, passwords, services.GetRequiredService<FileStorageService>(), showcasePassword);
            }
        }

        if (!app.Environment.IsDevelopment())
        {
            return;
        }

        if (app.Configuration.GetValue<bool>("DemoData:Enabled"))
        {
            var storage = services.GetRequiredService<FileStorageService>();
            var resetHistory = app.Configuration.GetValue<bool>("DemoData:ResetHistory");
            await SeedDemoAccountsAsync(app.Logger, context, passwords, storage, resetHistory);
            await SeedDemoLaboratoryAsync(app.Logger, context, passwords);
            await PatientCodes.AssignMissingAsync(context);
            await SeedCareDemoAsync(app.Logger, context, passwords);
        }
    }

    // Демо-лаборатория и её сотрудник — чтобы рабочее место /lab можно было открыть сразу (только Development).
    // Ничего не меняет, если аккаунт уже есть
    private static async Task SeedDemoLaboratoryAsync(ILogger logger, AppDbContext context, PasswordService passwords)
    {
        if (await context.Users.AnyAsync(u => u.Email == LabStaffEmail))
        {
            return;
        }

        var laboratory = await context.Laboratories.FirstOrDefaultAsync(l => l.Name == DemoLaboratoryName);
        if (laboratory == null)
        {
            laboratory = new Laboratory { Name = DemoLaboratoryName, City = TestingCities.Istanbul, Address = "Demo street 1, Istanbul" };
            context.Laboratories.Add(laboratory);
            await context.SaveChangesAsync();
        }

        var staff = new User
        {
            Email = LabStaffEmail,
            FullName = "Deniz Lab",
            Role = Roles.LabStaff,
            LaboratoryId = laboratory.Id,
            EmailConfirmedAt = DateTime.UtcNow,
        };
        staff.PasswordHash = passwords.Hash(staff, LabStaffPassword);
        context.Users.Add(staff);
        await context.SaveChangesAsync();
        logger.LogInformation("Demo laboratory staff account created: {Email}", LabStaffEmail);
    }

    // Демо для «команды здоровья» (только Development): профиль демо-врача, ещё несколько врачей и лабораторий
    // в разных городах (чтобы пациенту было из чего выбирать) и активные связи patient@ ↔ doctor@ и patient@ ↔ демо-лаборатория
    // (иначе демо-врач после введения связей не видел бы ни одного пациента). Ничего не перезаписывает:
    // профиль заполняется, только если пуст; аккаунты, лаборатории и связи создаются, только если их нет.
    private static async Task SeedCareDemoAsync(ILogger logger, AppDbContext context, PasswordService passwords)
    {
        var demoDoctor = await context.Users.FirstOrDefaultAsync(u => u.Email == DoctorEmail);
        if (demoDoctor != null && string.IsNullOrEmpty(demoDoctor.Specialty))
        {
            demoDoctor.Specialty = "Internal medicine";
            demoDoctor.Workplace = "Çankaya Health Center";
            demoDoctor.Bio = "Internist with 15 years of practice. Helps patients make sense of routine blood tests and long-term trends.";
            demoDoctor.Languages = "Turkish, English";
        }

        (string Email, string Name, string Gender, string City, string Specialty, string Workplace, string Bio, string Languages)[] doctors =
        [
            ("ayse.demir@healthly.com", "Dr. Ayşe Demir", Genders.Female, TestingCities.Istanbul, "Endocrinologist", "Moda Medical Center",
                "Focuses on diabetes, thyroid and metabolic health. Prefers clear plans and regular check-ins.", "Turkish, English"),
            ("can.ozturk@healthly.com", "Dr. Can Öztürk", Genders.Male, TestingCities.Istanbul, "Cardiologist", "Bosphorus Heart Clinic",
                "Heart health and cholesterol. Believes small, steady changes beat dramatic ones.", "Turkish, English, German"),
            ("zeynep.arslan@healthly.com", "Dr. Zeynep Arslan", Genders.Female, TestingCities.Istanbul, "Family medicine", "Kadıköy Family Practice",
                "Family doctor for adults of all ages; the first stop for any question about your results.", "Turkish"),
            ("emre.sahin@healthly.com", "Dr. Emre Şahin", Genders.Male, TestingCities.Izmir, "Hematologist", "Alsancak Hematology Center",
                "Anaemia, iron and blood count questions. Explains every number in plain words.", "Turkish, English"),
        ];
        foreach (var doctor in doctors)
        {
            if (await context.Users.AnyAsync(u => u.Email == doctor.Email))
            {
                continue;
            }
            var user = new User
            {
                Email = doctor.Email,
                FullName = doctor.Name,
                Role = Roles.Doctor,
                Gender = doctor.Gender,
                City = doctor.City,
                Specialty = doctor.Specialty,
                Workplace = doctor.Workplace,
                Bio = doctor.Bio,
                Languages = doctor.Languages,
                EmailConfirmedAt = DateTime.UtcNow,
            };
            user.PasswordHash = passwords.Hash(user, DoctorPassword);
            context.Users.Add(user);
            logger.LogInformation("Demo doctor created: {Email}", doctor.Email);
        }

        var partnerLab = await context.Laboratories.FirstOrDefaultAsync(l => l.Name == DemoLaboratoryName);
        if (partnerLab != null && string.IsNullOrEmpty(partnerLab.Description))
        {
            partnerLab.Description = "Full blood panels, biochemistry and vitamins. Results usually within 24 hours; no appointment needed in the morning.";
            partnerLab.OpeningHours = "Mon–Sat 07:30–18:00";
            partnerLab.Phone = "+902125550101";
        }

        (string Name, string City, string Address, string Description, string Hours, string Phone)[] laboratories =
        [
            ("Bosphorus Diagnostics", TestingCities.Istanbul, "Barbaros Blvd. 45, Beşiktaş",
                "Hormone, thyroid and cardiac panels with home sample collection on request.", "Mon–Fri 07:00–19:00, Sat 08:00–14:00", "+902125550202"),
            ("Anatolia Lab Center", TestingCities.Ankara, "Atatürk Blvd. 120, Çankaya",
                "Routine and extended blood tests; quiet morning slots for fasting tests.", "Mon–Sat 07:30–17:30", "+903125550303"),
            ("Aegean Lab", TestingCities.Izmir, "Kıbrıs Şehitleri St. 18, Alsancak",
                "Blood count, biochemistry and allergy tests close to the seafront.", "Mon–Sat 08:00–18:00", "+902325550404"),
        ];
        foreach (var laboratory in laboratories)
        {
            if (await context.Laboratories.AnyAsync(l => l.Name == laboratory.Name))
            {
                continue;
            }
            context.Laboratories.Add(new Laboratory
            {
                Name = laboratory.Name,
                City = laboratory.City,
                Address = laboratory.Address,
                Description = laboratory.Description,
                OpeningHours = laboratory.Hours,
                Phone = laboratory.Phone,
            });
        }
        await context.SaveChangesAsync();

        // Связи демо-пациентки — только если у неё ещё нет ни одной (не трогаем то, что сделали руками)
        var patient = await context.Users.FirstOrDefaultAsync(u => u.Email == PatientEmail);
        if (patient == null || demoDoctor == null || await context.CareConnections.AnyAsync(c => c.PatientId == patient.Id))
        {
            return;
        }
        var now = DateTime.UtcNow;
        context.CareConnections.Add(new CareConnection
        {
            PatientId = patient.Id,
            ProviderType = CareProviderTypes.Doctor,
            DoctorId = demoDoctor.Id,
            Status = CareConnectionStatuses.Active,
            RequestedAt = now, RespondedAt = now, ConfirmedAt = now, RespondedByUserId = demoDoctor.Id,
        });
        if (partnerLab != null)
        {
            context.CareConnections.Add(new CareConnection
            {
                PatientId = patient.Id,
                ProviderType = CareProviderTypes.Laboratory,
                LaboratoryId = partnerLab.Id,
                Status = CareConnectionStatuses.Active,
                RequestedAt = now, RespondedAt = now, ConfirmedAt = now,
            });
        }
        await context.SaveChangesAsync();
        logger.LogInformation("Demo care connections created for {Email}", PatientEmail);
    }

    // Включили шифрование на базе, где уже есть данные: шифруем старые открытые значения и файлы.
    // Ищем строки без префикса "enc1:" обычным SQL и пересохраняем через EF — конвертер (AppDbContext.Encrypted) шифрует при записи.
    // Повторный запуск ничего не делает: всё уже зашифровано
    // Понятная ошибка при старте вместо AuthenticationTagMismatchException посреди запроса:
    // в базе уже есть зашифрованные значения, а ключа нет или он другой (перепутали .env, потеряли ключ)
    public static async Task VerifyEncryptionKeyAsync(AppDbContext context)
    {
        var sample = await context.Database
            .SqlQueryRaw<string>("SELECT \"Value\" AS \"Value\" FROM \"TestResults\" WHERE \"Value\" LIKE 'enc1:%' " +
                                 "UNION ALL SELECT \"PhoneNumber\" FROM \"Users\" WHERE \"PhoneNumber\" LIKE 'enc1:%' LIMIT 1")
            .FirstOrDefaultAsync();
        if (sample == null)
        {
            return;
        }

        var cipher = HealthlyApi.Services.Security.DataCipher.Current
            ?? throw new InvalidOperationException(
                "The database contains encrypted medical data, but Encryption:Key (DATA_ENCRYPTION_KEY) is not set. Set the key the data was encrypted with.");
        try
        {
            cipher.DecryptField(sample);
        }
        catch (System.Security.Cryptography.CryptographicException)
        {
            throw new InvalidOperationException(
                "Encryption:Key (DATA_ENCRYPTION_KEY) does not match the key the medical data was encrypted with. " +
                "Restore the original key from your backup — with another key the data cannot be read.");
        }
    }

    private static async Task EncryptExistingDataAsync(ILogger logger, AppDbContext context, FileStorageService storage)
    {
        var rows = 0;
        rows += await EncryptColumnsAsync<TestResult>(context, "TestResults", ["Value"]);
        rows += await EncryptColumnsAsync<User>(context, "Users", ["PhoneNumber"]);
        rows += await EncryptColumnsAsync<ChatMessage>(context, "ChatMessages", ["Content"]);
        rows += await EncryptColumnsAsync<DocumentAnalysis>(context, "DocumentAnalyses", ["Summary", "AnonymizedText", "Indicators"]);
        var files = await storage.EncryptPlaintextFilesAsync();
        if (rows > 0 || files > 0)
        {
            logger.LogInformation("Encrypted existing data: {Rows} database rows, {Files} files", rows, files);
        }
    }

    private static async Task<int> EncryptColumnsAsync<T>(AppDbContext context, string table, string[] columns) where T : class
    {
        // Имена таблиц и колонок — константы из кода выше, не ввод пользователя
        var condition = string.Join(" OR ", columns.Select(c => $"(\"{c}\" <> '' AND \"{c}\" NOT LIKE '{HealthlyApi.Services.Security.DataCipher.FieldPrefix}%')"));
#pragma warning disable EF1002
        var ids = await context.Database.SqlQueryRaw<int>($"SELECT \"Id\" AS \"Value\" FROM \"{table}\" WHERE {condition}").ToListAsync();
#pragma warning restore EF1002
        foreach (var chunk in ids.Chunk(500))
        {
            var entities = await context.Set<T>().Where(e => chunk.Contains(EF.Property<int>(e, "Id"))).ToListAsync();
            foreach (var entity in entities)
            {
                foreach (var column in columns)
                {
                    context.Entry(entity).Property(column).IsModified = true;
                }
            }
            await context.SaveChangesAsync();
            context.ChangeTracker.Clear();
        }
        return ids.Count;
    }

    // Справочник норм: Data/reference-values.csv → таблица ReferenceMedicalValues (во всех окружениях, при каждом запуске).
    // Таблица целиком заменяется содержимым файла в одной транзакции: файл — единственный источник норм,
    // на строки справочника ничего не ссылается. Ошибка в файле останавливает запуск (см. ReferenceValuesCsv)
    private static async Task SyncReferenceValuesAsync(WebApplication app, AppDbContext context)
    {
        var path = app.Configuration["ReferenceValues:Path"] is { Length: > 0 } configured
            ? configured
            : Path.Combine(AppContext.BaseDirectory, "Data", "reference-values.csv");
        var values = ReferenceValuesCsv.Load(path);

        await using var transaction = await context.Database.BeginTransactionAsync();
        await context.ReferenceMedicalValues.ExecuteDeleteAsync();
        context.ReferenceMedicalValues.AddRange(values);
        await context.SaveChangesAsync();
        await transaction.CommitAsync();

        var drafts = values.Count(v => string.IsNullOrWhiteSpace(v.ReviewedBy));
        app.Logger.LogInformation("Reference values loaded from {Path}: {Count} rows", path, values.Count);
        if (drafts > 0)
        {
            app.Logger.LogWarning(
                "{Drafts} of {Count} reference value rows are DRAFTS not yet reviewed by a medical advisor (empty ReviewedBy). See Data/REFERENCE_VALUES.md",
                drafts, values.Count);
        }
    }

    private static async Task SeedAdminFromSecretsAsync(WebApplication app, AppDbContext context, PasswordService passwords)
    {
        var email = app.Configuration["SeedAdmin:Email"];
        var password = app.Configuration["SeedAdmin:Password"];

        if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password))
        {
            return;
        }

        email = UserMappings.NormalizeEmail(email);

        if (await context.Users.AnyAsync(u => u.Email == email))
        {
            return;
        }

        var admin = new User { Email = email, FullName = "Administrator", Role = Roles.Admin, EmailConfirmedAt = DateTime.UtcNow };
        admin.PasswordHash = passwords.Hash(admin, password);

        context.Users.Add(admin);
        await context.SaveChangesAsync();

        app.Logger.LogInformation("Admin user created: {Email}", email);
    }

    private static async Task SeedDemoAccountsAsync(
        ILogger logger, AppDbContext context, PasswordService passwords, FileStorageService storage, bool resetHistory)
    {
        DemoAccount[] accounts =
        [
            // Пациентка: сахар и холестерин выше нормы, гемоглобин ниже — к последнему анализу всё приходит в норму
            new(
                new User
                {
                    Email = PatientEmail,
                    FullName = "Elif Kaya",
                    Role = Roles.Patient,
                    Gender = Genders.Female,
                    Height = 165,
                    Weight = 60,
                    PhoneNumber = "+905321112233",
                    DateOfBirth = new DateOnly(1992, 4, 18),
                    City = TestingCities.Istanbul,
                    ConsentsAcceptedAt = DateTime.UtcNow,
                    EmailConfirmedAt = DateTime.UtcNow,
                },
                PatientPassword,
                Glucose: [6.3m, 6.0m, 6.1m, 5.7m, 5.3m, 5.0m],
                Cholesterol: [6.2m, 6.0m, 5.7m, 5.5m, 5.3m, 4.9m],
                Hemoglobin: [116m, 121m, 119m, 127m, 131m, 136m],
                HemoglobinFemaleRange,
                AddPendingDocument: true),

            // Врач: стабильные показатели в пределах нормы
            new(
                new User
                {
                    Email = DoctorEmail,
                    FullName = "Dr. Mehmet Yilmaz",
                    Role = Roles.Doctor,
                    Gender = Genders.Male,
                    Height = 180,
                    Weight = 82,
                    PhoneNumber = "+905332223344",
                    DateOfBirth = new DateOnly(1981, 9, 3),
                    City = TestingCities.Ankara,
                    ConsentsAcceptedAt = DateTime.UtcNow,
                    EmailConfirmedAt = DateTime.UtcNow,
                },
                DoctorPassword,
                Glucose: [4.9m, 5.1m, 4.8m, 5.0m, 5.2m, 4.9m],
                Cholesterol: [4.6m, 4.8m, 4.7m, 4.5m, 4.9m, 4.7m],
                Hemoglobin: [148m, 151m, 146m, 150m, 149m, 152m],
                HemoglobinMaleRange,
                AddPendingDocument: false),

            // Администратор: холестерин постепенно растёт и выходит за норму — пример ухудшения
            new(
                new User
                {
                    Email = AdminEmail,
                    FullName = "Healthly Admin",
                    Role = Roles.Admin,
                    Gender = Genders.Other,
                    PhoneNumber = "+905344445566",
                    DateOfBirth = new DateOnly(1988, 12, 11),
                    City = TestingCities.Izmir,
                    ConsentsAcceptedAt = DateTime.UtcNow,
                    EmailConfirmedAt = DateTime.UtcNow,
                },
                AdminPassword,
                Glucose: [5.2m, 5.4m, 5.3m, 5.6m, 5.8m, 5.9m],
                Cholesterol: [4.8m, 5.0m, 5.1m, 5.4m, 5.6m, 5.9m],
                Hemoglobin: [138m, 140m, 137m, 139m, 141m, 138m],
                HemoglobinMaleRange,
                AddPendingDocument: false),
        ];

        var seeded = new List<string>();
        var filesToDelete = new List<string>();

        foreach (var account in accounts)
        {
            var user = await context.Users.FirstOrDefaultAsync(u => u.Email == account.User.Email);
            var documents = user == null
                ? []
                : await context.MedicalDocuments.Where(d => d.UserId == user.Id).ToListAsync();

            if (user == null)
            {
                user = account.User;
                user.PasswordHash = passwords.Hash(user, account.Password);
                context.Users.Add(user);
            }
            else if (resetHistory && documents.Count > 0)
            {
                // Показатели удаляются каскадно вместе с документами; файлы с диска — после успешного сохранения
                filesToDelete.AddRange(documents.Select(d => d.FilePath));
                context.MedicalDocuments.RemoveRange(documents);
                documents.Clear();
            }

            if (documents.Count == 0)
            {
                await AddHistoryAsync(context, storage, user, account);
                seeded.Add(user.Email);
            }
        }

        await context.SaveChangesAsync();

        foreach (var file in filesToDelete)
        {
            storage.Delete(file);
        }

        if (seeded.Count > 0)
        {
            logger.LogInformation("Demo lab history created for: {Emails}", string.Join(", ", seeded));
        }
    }

    // Один документ (бланк анализов) в месяц: самый свежий — LatestVisitDaysAgo дней назад
    private static async Task AddHistoryAsync(AppDbContext context, FileStorageService storage, User user, DemoAccount account)
    {
        var latestVisit = DateTime.UtcNow.Date.AddDays(-LatestVisitDaysAgo).AddHours(9);

        for (var i = 0; i < HistoryMonths; i++)
        {
            var monthsAgo = HistoryMonths - 1 - i;
            var visitDate = latestVisit.AddMonths(-monthsAgo);

            var document = await CreateDocumentAsync(storage, user, $"lab-results-{visitDate:yyyy-MM-dd}.pdf", visitDate);
            document.Status = DocumentStatuses.Completed;
            document.TestResults =
            [
                CreateResult("Glucose", account.Glucose[i], "mmol/L", GlucoseRange),
                CreateResult("Cholesterol", account.Cholesterol[i], "mmol/L", CholesterolRange),
                CreateResult("Hemoglobin", account.Hemoglobin[i], "g/L", account.HemoglobinRange),
            ];
            context.MedicalDocuments.Add(document);
        }

        // Документ без показателей, ждёт проверки врачом — для экрана модерации
        if (account.AddPendingDocument)
        {
            var uploadDate = DateTime.UtcNow.Date.AddDays(-1).AddHours(9);
            context.MedicalDocuments.Add(await CreateDocumentAsync(storage, user, $"thyroid-panel-{uploadDate:yyyy-MM-dd}.pdf", uploadDate));
        }
    }

    private static async Task<MedicalDocument> CreateDocumentAsync(FileStorageService storage, User user, string fileName, DateTime uploadDate)
    {
        var content = CreatePdf($"Healthly demo lab report: {fileName}");
        return new MedicalDocument
        {
            User = user,
            OriginalFileName = fileName,
            FilePath = await storage.SaveAsync(content, ".pdf"),
            ContentType = "application/pdf",
            FileSizeBytes = content.Length,
            UploadDate = uploadDate,
            Status = DocumentStatuses.Pending,
        };
    }

    private static TestResult CreateResult(string name, decimal value, string unit, string referenceRange)
    {
        // Значения в БД — строки ("5.4"); InvariantCulture, чтобы на русской Windows не получилось "5,4"
        var text = value.ToString(System.Globalization.CultureInfo.InvariantCulture);
        return new TestResult
        {
            TestName = name,
            Value = text,
            Unit = unit,
            ReferenceRange = referenceRange,
            IsAbnormal = ReferenceRangeEvaluator.IsAbnormal(text, referenceRange) ?? false,
        };
    }

    // Минимальный корректный PDF с одной строкой текста (чтобы скачанный документ открывался в просмотрщике)
    private static byte[] CreatePdf(string text)
    {
        var stream = $"BT /F1 14 Tf 72 760 Td ({text}) Tj ET";
        string[] objects =
        [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
            $"<< /Length {stream.Length} >>\nstream\n{stream}\nendstream",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
        ];

        var pdf = new StringBuilder("%PDF-1.4\n");
        var offsets = new List<int>();
        for (var i = 0; i < objects.Length; i++)
        {
            offsets.Add(pdf.Length);
            pdf.Append($"{i + 1} 0 obj\n{objects[i]}\nendobj\n");
        }

        var xrefOffset = pdf.Length;
        pdf.Append($"xref\n0 {objects.Length + 1}\n0000000000 65535 f \n");
        foreach (var offset in offsets)
        {
            pdf.Append($"{offset:D10} 00000 n \n");
        }
        pdf.Append($"trailer\n<< /Size {objects.Length + 1} /Root 1 0 R >>\nstartxref\n{xrefOffset}\n%%EOF\n");

        // Только ASCII, поэтому длина строки = числу байтов и смещения в xref верны
        return Encoding.ASCII.GetBytes(pdf.ToString());
    }
}
