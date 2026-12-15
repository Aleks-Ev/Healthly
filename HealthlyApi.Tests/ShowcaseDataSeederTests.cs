using HealthlyApi.Data;
using HealthlyApi.Models;
using HealthlyApi.Services;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Logging.Abstractions;

namespace HealthlyApi.Tests;

// Витринные данные (ShowcaseDataSeeder): объём, корректные нормы и то, что повторный запуск ничего не дублирует
public class ShowcaseDataSeederTests : IDisposable
{
    private static readonly List<ReferenceMedicalValue> References =
        ReferenceValuesCsv.Load(Path.Combine(AppContext.BaseDirectory, "Data", "reference-values.csv"));

    private readonly SqliteConnection _connection = new("DataSource=:memory:");
    private readonly string _uploads = Path.Combine(Path.GetTempPath(), "healthly-showcase-tests-" + Guid.NewGuid().ToString("N"));

    public ShowcaseDataSeederTests()
    {
        _connection.Open();
        using var context = CreateContext();
        context.Database.EnsureCreated();
        context.ReferenceMedicalValues.AddRange(ReferenceValuesCsv.Load(Path.Combine(AppContext.BaseDirectory, "Data", "reference-values.csv")));
        context.SaveChanges();
    }

    [Fact]
    public void EveryStoryMetricExistsInReferenceValues()
    {
        var known = References.SelectMany(r => r.AllNames()).ToHashSet(StringComparer.OrdinalIgnoreCase);
        Assert.All(ShowcaseDataSeeder.AllMetrics(), metric => Assert.Contains(metric, known));
    }

    [Fact]
    public async Task CreatesDoctorsLabsStaffAndPatientsWithHistory_AndSecondRunAddsNothing()
    {
        await SeedAsync();

        await using (var context = CreateContext())
        {
            var cities = TestingCities.All.Length;
            Assert.Equal(7 * cities, await context.Users.CountAsync(u => u.Role == Roles.Doctor));
            Assert.All(TestingCities.All, city => Assert.Equal(7, context.Users.Count(u => u.Role == Roles.Doctor && u.City == city)));

            var labs = await context.Laboratories.ToListAsync();
            Assert.All(TestingCities.All, city => Assert.InRange(labs.Count(l => l.City == city), 2, 3));
            Assert.All(labs, lab => Assert.Equal(2, context.Users.Count(u => u.Role == Roles.LabStaff && u.LaboratoryId == lab.Id)));

            var patients = await context.Users.Where(u => u.Role == Roles.Patient).ToListAsync();
            Assert.Equal(ShowcaseDataSeeder.PatientCount, patients.Count);
            Assert.All(patients, p => Assert.False(string.IsNullOrEmpty(p.PatientCode)));
            Assert.All(context.Users.ToList(), u => Assert.EndsWith("@" + ShowcaseDataSeeder.EmailDomain, u.Email));

            // У каждого пациента — история (минимум 8 визитов) и активные врач и лаборатория
            foreach (var patient in patients)
            {
                Assert.True(context.MedicalDocuments.Count(d => d.UserId == patient.Id) >= 8, patient.FullName);
                Assert.Contains(context.CareConnections.Where(c => c.PatientId == patient.Id).ToList(),
                    c => c.Status == CareConnectionStatuses.Active && c.ProviderType == CareProviderTypes.Laboratory);
            }

            // Нормы — из справочника: есть отклонения и одно критическое значение (глюкоза 26.4 при пороге 25)
            Assert.True(await context.TestResults.CountAsync(r => r.IsAbnormal) > 50);
            var critical = Assert.Single(await context.TestResults.Where(r => r.IsCritical).ToListAsync());
            Assert.Equal("Glucose", critical.TestName);
            Assert.DoesNotContain(await context.TestResults.ToListAsync(), r => string.IsNullOrEmpty(r.ReferenceRange));
        }

        var before = await Counts();
        await SeedAsync();
        Assert.Equal(before, await Counts());
    }

    private async Task SeedAsync()
    {
        await using var context = CreateContext();
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Storage:UploadsPath"] = _uploads }).Build();
        var storage = new FileStorageService(configuration, new TestEnvironment());
        await ShowcaseDataSeeder.SeedAsync(NullLogger.Instance, context, new PasswordService(), storage, "Showcase-Test-123");
    }

    private async Task<(int, int, int, int, int, int)> Counts()
    {
        await using var context = CreateContext();
        return (await context.Users.CountAsync(), await context.Laboratories.CountAsync(), await context.MedicalDocuments.CountAsync(),
            await context.TestResults.CountAsync(), await context.CareConnections.CountAsync(), await context.Notifications.CountAsync());
    }

    private AppDbContext CreateContext() => new(new DbContextOptionsBuilder<AppDbContext>().UseSqlite(_connection).Options);

    public void Dispose()
    {
        _connection.Dispose();
        if (Directory.Exists(_uploads))
        {
            Directory.Delete(_uploads, recursive: true);
        }
    }

    private sealed class TestEnvironment : IWebHostEnvironment
    {
        public string WebRootPath { get; set; } = Path.GetTempPath();
        public IFileProvider WebRootFileProvider { get; set; } = new NullFileProvider();
        public string ApplicationName { get; set; } = "HealthlyApi.Tests";
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
        public string ContentRootPath { get; set; } = Path.GetTempPath();
        public string EnvironmentName { get; set; } = "Production";
    }
}
