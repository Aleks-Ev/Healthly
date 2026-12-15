using System.Globalization;
using System.Text;
using HealthlyApi.Models;
using HealthlyApi.Services;
using HealthlyApi.Services.Care;
using Microsoft.EntityFrameworkCore;

namespace HealthlyApi.Data;

// Витринные данные для показа проекта (защита диплома, преподаватели): работает в ЛЮБОМ окружении, включая
// публичный сервер, но только если явно включено — ShowcaseData:Enabled = true и задан ShowcaseData:Password
// (в Docker — SHOWCASE_DATA и SHOWCASE_PASSWORD в .env). У всех витринных аккаунтов один пароль из настроек,
// e-mail на домене @demo.healthly.com — их легко отличить от настоящих пользователей и найти в админке.
//
// Что создаётся:
//   • по 7 врачей в каждом из 8 городов (TestingCities) — разные специальности;
//   • 2–3 лаборатории на город (крупные города — по 3), в каждой по 2 сотрудника (LabStaff);
//   • 10 пациентов, у каждого своя «история болезни» за ~2 года: 8–12 визитов, 10–15 показателей
//     (улучшение преддиабета, растущий холестерин, лечение анемии, сезонный витамин D, воспаление и т. д.) —
//     чтобы графики Health Trends были большими и разными;
//   • связи пациентов с врачами и лабораториями (активные, ожидающие ответа, ожидающие подтверждения)
//     и уведомления к ним, записи в журнале о загрузке документов.
//
// Повторный запуск ничего не дублирует и не перезаписывает: аккаунт/лаборатория создаются, только если их нет;
// история — только если у пациента нет ни одного документа; связи — только если у пациента нет ни одной.
// Нормы и единицы берутся из справочника (reference-values.csv), а не задаются здесь числами.
public static class ShowcaseDataSeeder
{
    public const string EmailDomain = "demo.healthly.com";

    // Специальности врачей в каждом городе (по одному врачу на специальность)
    private static readonly string[] Specialties =
        ["Family medicine", "Internal medicine", "Endocrinologist", "Cardiologist", "Hematologist", "Gastroenterologist", "Nephrologist"];

    private static readonly string[] FemaleNames = ["Ayşe", "Fatma", "Zeynep", "Elif", "Merve", "Esra", "Derya", "Gül", "Seda", "Ebru", "Hande", "Pınar", "Nazlı", "Ceren", "Duygu", "Burcu", "Aslı", "İpek", "Melis", "Gizem"];
    private static readonly string[] MaleNames = ["Mehmet", "Mustafa", "Ali", "Hüseyin", "Murat", "Emre", "Burak", "Kerem", "Onur", "Serkan", "Tolga", "Barış", "Cem", "Deniz", "Kaan", "Oğuz", "Volkan", "Selim", "Tamer", "Uğur"];
    private static readonly string[] Surnames = ["Yılmaz", "Kaya", "Demir", "Şahin", "Çelik", "Yıldız", "Yıldırım", "Öztürk", "Aydın", "Özdemir", "Arslan", "Doğan", "Kılıç", "Aslan", "Çetin", "Kara", "Koç", "Kurt", "Özkan", "Şimşek", "Polat", "Erdoğan", "Güneş", "Aksoy", "Tekin", "Bulut", "Karaca", "Uçar", "Ateş", "Bozkurt"];

    private record CityInfo(string City, string PhoneCode, string[] Districts, string[] LabNames);

    private static readonly CityInfo[] Cities =
    [
        new(TestingCities.Istanbul, "212", ["Kadıköy", "Beşiktaş", "Şişli", "Üsküdar", "Bakırköy", "Ataşehir", "Sarıyer"],
            ["Bosphorus Diagnostics", "Marmara Lab Center", "Golden Horn Laboratory"]),
        new(TestingCities.Ankara, "312", ["Çankaya", "Kızılay", "Keçiören", "Yenimahalle", "Etimesgut", "Bahçelievler", "Ümitköy"],
            ["Anatolia Lab Center", "Capital Diagnostics", "Kızılay Medical Laboratory"]),
        new(TestingCities.Izmir, "232", ["Alsancak", "Karşıyaka", "Bornova", "Konak", "Buca", "Göztepe", "Bostanlı"],
            ["Aegean Lab", "Kordon Diagnostics", "Bornova Clinical Laboratory"]),
        new(TestingCities.Antalya, "242", ["Muratpaşa", "Konyaaltı", "Lara", "Kepez", "Kaleiçi", "Döşemealtı", "Aksu"],
            ["Riviera Lab", "Lara Diagnostics"]),
        new(TestingCities.Bursa, "224", ["Nilüfer", "Osmangazi", "Yıldırım", "Mudanya", "Gemlik", "Görükle", "Çekirge"],
            ["Uludağ Laboratory", "Green Bursa Diagnostics"]),
        new(TestingCities.Adana, "322", ["Seyhan", "Çukurova", "Yüreğir", "Sarıçam", "Ceyhan", "Kozan", "Ziyapaşa"],
            ["Çukurova Lab Center", "Seyhan Diagnostics"]),
        new(TestingCities.Gaziantep, "342", ["Şahinbey", "Şehitkamil", "İbrahimli", "Karataş", "Nizip", "Islahiye", "Gazikent"],
            ["Antep Clinical Laboratory", "Zeugma Diagnostics"]),
        new(TestingCities.Konya, "332", ["Selçuklu", "Meram", "Karatay", "Bosna Hersek", "Ereğli", "Akşehir", "Beyşehir"],
            ["Mevlana Lab Center", "Selçuk Diagnostics"]),
    ];

    private static readonly Dictionary<string, string> Bios = new()
    {
        ["Family medicine"] = "Family doctor for adults of all ages; the first stop for any question about your results.",
        ["Internal medicine"] = "Internist who helps patients make sense of routine blood tests and long-term trends.",
        ["Endocrinologist"] = "Diabetes, thyroid and metabolic health. Prefers clear plans and regular check-ins.",
        ["Cardiologist"] = "Heart health, blood pressure and cholesterol. Believes small, steady changes beat dramatic ones.",
        ["Hematologist"] = "Anaemia, iron and blood count questions. Explains every number in plain words.",
        ["Gastroenterologist"] = "Liver and digestive health; follows liver enzymes and nutrition over time.",
        ["Nephrologist"] = "Kidney function, electrolytes and blood pressure. Focuses on early prevention.",
    };

    private static readonly string[] Languages = ["Turkish, English", "Turkish", "Turkish, English, German", "Turkish, English, Russian", "Turkish, Arabic", "Turkish, English, French"];

    // Кривая показателя по визитам: от Start к End (плавно), сезонная волна (пик зимой при Seasonal > 0),
    // случайный шум и «всплески» в отдельных визитах (Spikes: номер визита → значение)
    private record Curve(string Metric, double Start, double End, double Noise, int Decimals, double Seasonal = 0, Dictionary<int, double>? Spikes = null);

    private record ShowcasePatient(
        string FirstName, string LastName, string Gender, DateOnly BirthDate, string City, double Height, double Weight,
        int Visits, int IntervalMonths, string StorySpecialty, Curve[] Curves);

    // Базовая панель «у всех» (в пределах нормы, с небольшими колебаниями)
    private static Curve[] Baseline(string gender) =>
    [
        new("Hemoglobin", gender == Genders.Female ? 134 : 150, gender == Genders.Female ? 136 : 148, 3, 0),
        new("Leukocytes", 6.4, 6.1, 0.6, 1),
        new("Platelets", 245, 255, 20, 0),
        new("Glucose", 5.0, 4.9, 0.25, 1),
        new("Cholesterol", 4.7, 4.8, 0.2, 1),
        new("Creatinine", gender == Genders.Female ? 0.75 : 0.95, gender == Genders.Female ? 0.78 : 0.97, 0.05, 2),
        new("ALT", 21, 23, 4, 0),
        new("TSH", 1.9, 2.1, 0.35, 2),
    ];

    private static readonly ShowcasePatient[] Patients =
    [
        // Преддиабет: сахар, HbA1c и триглицериды снижаются после смены питания
        new("Selin", "Yıldız", Genders.Female, new DateOnly(1985, 3, 14), TestingCities.Istanbul, 168, 74, 12, 2, "Endocrinologist",
        [
            new("Glucose", 6.4, 5.2, 0.15, 1), new("HbA1c", 6.2, 5.4, 0.08, 1), new("Triglycerides", 2.3, 1.4, 0.12, 2),
            new("HDL cholesterol", 1.1, 1.4, 0.05, 2), new("Vitamin D", 24, 34, 3, 0, Seasonal: -6),
        ]),
        // Холестерин постепенно растёт и выходит за норму — пример ухудшения
        new("Ahmet", "Koç", Genders.Male, new DateOnly(1978, 9, 2), TestingCities.Istanbul, 178, 88, 12, 2, "Cardiologist",
        [
            new("Cholesterol", 5.0, 6.4, 0.12, 1), new("LDL cholesterol", 2.9, 4.3, 0.1, 1), new("HDL cholesterol", 1.3, 0.95, 0.04, 2),
            new("Triglycerides", 1.5, 2.2, 0.12, 2), new("Glucose", 5.2, 5.6, 0.15, 1),
        ]),
        // Железодефицитная анемия: лечение железом — гемоглобин, ферритин и железо растут
        new("Merve", "Aydın", Genders.Female, new DateOnly(1996, 6, 21), TestingCities.Istanbul, 162, 54, 10, 2, "Hematologist",
        [
            new("Hemoglobin", 104, 132, 2, 0), new("Ferritin", 6, 58, 3, 0), new("Iron", 35, 95, 6, 0), new("MCV", 74, 87, 1, 0),
            new("Erythrocytes", 3.7, 4.5, 0.08, 2), new("Vitamin B12", 240, 380, 25, 0),
        ]),
        // Жировая болезнь печени: печёночные ферменты высокие и снижаются после снижения веса
        new("Burak", "Çelik", Genders.Male, new DateOnly(1990, 1, 30), TestingCities.Ankara, 182, 97, 10, 2, "Gastroenterologist",
        [
            new("ALT", 88, 32, 5, 0), new("AST", 61, 27, 4, 0), new("GGT", 95, 44, 6, 0), new("Triglycerides", 2.6, 1.5, 0.15, 2),
            new("Total bilirubin", 0.9, 0.8, 0.12, 1), new("Albumin", 4.4, 4.5, 0.15, 1),
        ]),
        // Гипотиреоз: на лечении ТТГ возвращается в норму, свободный T4 растёт
        new("Elif", "Şahin", Genders.Female, new DateOnly(1972, 11, 5), TestingCities.Ankara, 160, 69, 12, 2, "Endocrinologist",
        [
            new("TSH", 9.8, 2.1, 0.4, 2), new("Free T4", 0.6, 1.3, 0.05, 2), new("Cholesterol", 6.0, 5.0, 0.15, 1),
            new("LDL cholesterol", 3.8, 2.9, 0.12, 1), new("Vitamin D", 26, 31, 3, 0, Seasonal: -5),
        ]),
        // Хроническая болезнь почек: креатинин медленно растёт, СКФ снижается, калий у верхней границы
        new("Mustafa", "Arslan", Genders.Male, new DateOnly(1958, 4, 17), TestingCities.Izmir, 172, 81, 12, 2, "Nephrologist",
        [
            new("Creatinine", 1.1, 1.55, 0.04, 2), new("eGFR", 72, 48, 2, 0), new("Potassium", 4.4, 5.3, 0.12, 1),
            new("Urea", 6.0, 9.2, 0.4, 1), new("Sodium", 140, 138, 1.5, 0), new("Hemoglobin", 146, 128, 2, 0),
        ]),
        // Сезонный дефицит витамина D (зимой ниже нормы) и низкий B12, который восполняют
        new("Zeynep", "Kurt", Genders.Female, new DateOnly(1988, 8, 9), TestingCities.Izmir, 170, 61, 12, 2, "Internal medicine",
        [
            new("Vitamin D", 25, 30, 2.5, 0, Seasonal: -9), new("Vitamin B12", 175, 430, 20, 0), new("Ferritin", 28, 45, 4, 0),
            new("Calcium", 9.2, 9.5, 0.2, 1),
        ]),
        // Здоровый спортсмен: всё стабильно в норме (пример «хорошей» картины)
        new("Emre", "Doğan", Genders.Male, new DateOnly(1994, 2, 25), TestingCities.Antalya, 185, 79, 8, 3, "Family medicine",
        [
            new("HDL cholesterol", 1.6, 1.7, 0.06, 2), new("LDL cholesterol", 2.3, 2.2, 0.12, 1), new("Ferritin", 110, 120, 10, 0),
            new("Vitamin D", 42, 45, 4, 0, Seasonal: -5),
        ]),
        // Эпизод воспаления (инфекция) на 6-м визите: CRP, лейкоциты и СОЭ резко выше — потом восстановление
        new("Ayşe", "Öztürk", Genders.Female, new DateOnly(1981, 12, 3), TestingCities.Bursa, 165, 63, 10, 2, "Internal medicine",
        [
            new("CRP", 2.1, 1.8, 0.5, 1, Spikes: new() { [5] = 48.6, [6] = 14.2 }),
            new("Leukocytes", 6.6, 6.3, 0.5, 1, Spikes: new() { [5] = 14.8, [6] = 10.9 }),
            new("ESR", 10, 9, 2, 0, Spikes: new() { [5] = 42, [6] = 27 }),
            new("Neutrophils %", 56, 55, 3, 0, Spikes: new() { [5] = 81, [6] = 72 }),
            new("Ferritin", 60, 66, 6, 0, Spikes: new() { [5] = 190 }),
        ]),
        // Сахарный диабет 2 типа: один критически высокий сахар в начале, затем лечение и улучшение
        new("Hasan", "Yılmaz", Genders.Male, new DateOnly(1965, 7, 12), TestingCities.Konya, 174, 92, 12, 2, "Endocrinologist",
        [
            new("Glucose", 11.2, 6.6, 0.4, 1, Spikes: new() { [1] = 26.4 }), new("HbA1c", 9.1, 6.8, 0.15, 1),
            new("Triglycerides", 3.1, 1.9, 0.2, 2), new("Creatinine", 1.0, 1.15, 0.04, 2), new("eGFR", 82, 70, 2, 0),
            new("Cholesterol", 5.9, 4.9, 0.15, 1),
        ]),
    ];

    // Все показатели витринных историй — для теста «каждый есть в справочнике норм» (иначе он молча пропускается)
    public static IEnumerable<string> AllMetrics() =>
        Patients.SelectMany(p => p.Curves).Concat(Baseline(Genders.Female)).Concat(Baseline(Genders.Male)).Select(c => c.Metric).Distinct();

    public static int PatientCount => Patients.Length;

    public static async Task SeedAsync(ILogger logger, AppDbContext context, PasswordService passwords, FileStorageService storage, string password)
    {
        var random = new Random(20261215); // фиксированное зерно — данные одинаковые при каждом создании

        var laboratories = await SeedLaboratoriesAsync(context);
        var staffByLab = await SeedLabStaffAsync(context, passwords, password, laboratories);
        var doctors = await SeedDoctorsAsync(context, passwords, password);

        var references = await context.ReferenceMedicalValues.AsNoTracking().ToListAsync();
        var createdPatients = 0;
        for (var index = 0; index < Patients.Length; index++)
        {
            var spec = Patients[index];
            var email = Email($"{spec.FirstName}.{spec.LastName}");
            var patient = await context.Users.FirstOrDefaultAsync(u => u.Email == email);
            if (patient == null)
            {
                patient = new User
                {
                    Email = email,
                    FullName = $"{spec.FirstName} {spec.LastName}",
                    Role = Roles.Patient,
                    Gender = spec.Gender,
                    DateOfBirth = spec.BirthDate,
                    City = spec.City,
                    Height = spec.Height,
                    Weight = spec.Weight,
                    PhoneNumber = $"+90 53{index} {555 + index:000} {10 + index:00} {20 + index:00}",
                    ConsentsAcceptedAt = DateTime.UtcNow,
                    EmailConfirmedAt = DateTime.UtcNow,
                    PatientCode = await PatientCodes.GenerateUniqueAsync(context),
                    CreatedAt = DateTime.UtcNow.AddMonths(-(spec.Visits * spec.IntervalMonths) - 1),
                };
                patient.PasswordHash = passwords.Hash(patient, password);
                context.Users.Add(patient);
                await context.SaveChangesAsync();
                createdPatients++;
            }

            var cityLabs = laboratories.Where(l => l.City == spec.City).OrderBy(l => l.Id).ToList();
            var lab = cityLabs[index % cityLabs.Count];

            if (!await context.MedicalDocuments.AnyAsync(d => d.UserId == patient.Id))
            {
                await AddHistoryAsync(context, storage, random, patient, spec, lab, staffByLab[lab.Id], references, index);
            }

            if (!await context.CareConnections.AnyAsync(c => c.PatientId == patient.Id))
            {
                AddCareConnections(context, patient, spec, lab, staffByLab[lab.Id], doctors.Where(d => d.City == spec.City).ToList(), index);
                await context.SaveChangesAsync();
            }
        }

        logger.LogInformation(
            "Showcase data ready: {Labs} laboratories, {Staff} lab staff, {Doctors} doctors, {Patients} patients ({New} new), e-mails @{Domain}",
            laboratories.Count, staffByLab.Values.Sum(s => s.Count), doctors.Count, Patients.Length, createdPatients, EmailDomain);
    }

    private static async Task<List<Laboratory>> SeedLaboratoriesAsync(AppDbContext context)
    {
        var result = new List<Laboratory>();
        foreach (var city in Cities)
        {
            for (var i = 0; i < city.LabNames.Length; i++)
            {
                var name = city.LabNames[i];
                var laboratory = await context.Laboratories.FirstOrDefaultAsync(l => l.Name == name && l.City == city.City);
                if (laboratory == null)
                {
                    laboratory = new Laboratory
                    {
                        Name = name,
                        City = city.City,
                        Address = $"{city.Districts[i]} Cad. No:{12 + i * 17}, {city.Districts[i]}, {city.City}",
                        Description = i switch
                        {
                            0 => "Full blood panels, biochemistry, hormones and vitamins. Results usually within 24 hours; no appointment needed in the morning.",
                            1 => "Routine and extended blood tests with quiet early slots for fasting tests and home sample collection on request.",
                            _ => "Blood count, biochemistry, thyroid and allergy tests; results are sent straight to your Healthly account.",
                        },
                        OpeningHours = i % 2 == 0 ? "Mon–Sat 07:30–18:00" : "Mon–Fri 07:00–19:00, Sat 08:00–14:00",
                        Phone = $"+90{city.PhoneCode}555{(i + 1) * 1111 % 10000:0000}",
                    };
                    context.Laboratories.Add(laboratory);
                }
                result.Add(laboratory);
            }
        }
        await context.SaveChangesAsync();
        return result;
    }

    private static async Task<Dictionary<int, List<User>>> SeedLabStaffAsync(AppDbContext context, PasswordService passwords, string password, List<Laboratory> laboratories)
    {
        var result = new Dictionary<int, List<User>>();
        var n = 0;
        foreach (var laboratory in laboratories)
        {
            var staff = new List<User>();
            for (var k = 1; k <= 2; k++, n++)
            {
                var email = Email($"lab{k}.{Slug(laboratory.Name)}");
                var user = await context.Users.FirstOrDefaultAsync(u => u.Email == email);
                if (user == null)
                {
                    var female = n % 2 == 0;
                    var first = female ? FemaleNames[(n * 7 + 3) % FemaleNames.Length] : MaleNames[(n * 7 + 3) % MaleNames.Length];
                    user = new User
                    {
                        Email = email,
                        FullName = $"{first} {Surnames[(n * 11 + 5) % Surnames.Length]}",
                        Role = Roles.LabStaff,
                        Gender = female ? Genders.Female : Genders.Male,
                        City = laboratory.City,
                        LaboratoryId = laboratory.Id,
                        EmailConfirmedAt = DateTime.UtcNow,
                    };
                    user.PasswordHash = passwords.Hash(user, password);
                    context.Users.Add(user);
                }
                staff.Add(user);
            }
            result[laboratory.Id] = staff;
        }
        await context.SaveChangesAsync();
        return result;
    }

    private static async Task<List<User>> SeedDoctorsAsync(AppDbContext context, PasswordService passwords, string password)
    {
        var result = new List<User>();
        var n = 0;
        for (var c = 0; c < Cities.Length; c++)
        {
            var city = Cities[c];
            for (var s = 0; s < Specialties.Length; s++, n++)
            {
                var specialty = Specialties[s];
                // Пол чередуется; имя и фамилия подобраны так, чтобы в одном городе не повторялись
                var female = (c + s) % 2 == 0;
                var first = female ? FemaleNames[n % FemaleNames.Length] : MaleNames[n % MaleNames.Length];
                var last = Surnames[(n * 7 + c) % Surnames.Length];
                var email = Email($"dr.{first}.{last}.{city.City}");

                var doctor = await context.Users.FirstOrDefaultAsync(u => u.Email == email);
                if (doctor == null)
                {
                    doctor = new User
                    {
                        Email = email,
                        FullName = $"Dr. {first} {last}",
                        Role = Roles.Doctor,
                        Gender = female ? Genders.Female : Genders.Male,
                        City = city.City,
                        Specialty = specialty,
                        Workplace = s % 3 == 0 ? $"{city.Districts[s]} Family Health Center"
                            : s % 3 == 1 ? $"{city.Districts[s]} Medical Center"
                            : $"{city.City} City Hospital",
                        Bio = Bios[specialty],
                        Languages = Languages[n % Languages.Length],
                        AcceptingPatients = true,
                        EmailConfirmedAt = DateTime.UtcNow,
                    };
                    doctor.PasswordHash = passwords.Hash(doctor, password);
                    context.Users.Add(doctor);
                }
                result.Add(doctor);
            }
        }
        await context.SaveChangesAsync();
        return result;
    }

    // История визитов: последний визит 6–20 дней назад, предыдущие — каждые IntervalMonths месяцев.
    // Большую часть бланков загружает сотрудник лаборатории, каждый четвёртый — сам пациент
    private static async Task AddHistoryAsync(
        AppDbContext context, FileStorageService storage, Random random, User patient, ShowcasePatient spec,
        Laboratory lab, List<User> staff, List<ReferenceMedicalValue> references, int patientIndex)
    {
        // Показатели из истории перекрывают базовые с тем же названием
        var curves = Baseline(spec.Gender)
            .Where(b => spec.Curves.All(c => !c.Metric.Equals(b.Metric, StringComparison.OrdinalIgnoreCase)))
            .Concat(spec.Curves)
            .ToList();
        var age = DateTime.UtcNow.Year - spec.BirthDate.Year;
        var latestVisit = DateTime.UtcNow.Date.AddDays(-(6 + patientIndex * 3 % 15)).AddHours(8 + patientIndex % 3);

        for (var visit = 0; visit < spec.Visits; visit++)
        {
            var date = latestVisit.AddMonths(-(spec.Visits - 1 - visit) * spec.IntervalMonths).AddDays(random.Next(-4, 5));
            var t = spec.Visits == 1 ? 1 : (double)visit / (spec.Visits - 1);
            var byLab = visit % 4 != 1;
            var uploader = byLab ? staff[visit % staff.Count] : patient;

            var results = new List<TestResult>();
            foreach (var curve in curves)
            {
                var reference = FindReference(references, curve.Metric, spec.Gender, age);
                if (reference == null)
                {
                    continue; // показателя нет в справочнике — не придумываем норму
                }
                var value = ValueAt(curve, visit, t, date, random);
                var text = value.ToString("F" + curve.Decimals, CultureInfo.InvariantCulture);
                var range = RangeText(reference);
                var number = decimal.Parse(text, CultureInfo.InvariantCulture);
                results.Add(new TestResult
                {
                    TestName = reference.MetricName,
                    Value = text,
                    Unit = reference.Unit,
                    ReferenceRange = range,
                    IsAbnormal = ReferenceRangeEvaluator.IsAbnormal(text, range) ?? false,
                    IsCritical = (reference.CriticalLow is { } low && number < low) || (reference.CriticalHigh is { } high && number > high),
                });
            }

            var fileName = $"lab-report-{date:yyyy-MM-dd}.pdf";
            var pdf = CreateReportPdf(lab, patient, date, results);
            var document = new MedicalDocument
            {
                User = patient,
                OriginalFileName = fileName,
                FilePath = await storage.SaveAsync(pdf, ".pdf"),
                ContentType = "application/pdf",
                FileSizeBytes = pdf.Length,
                UploadDate = date,
                UploadedByUserId = uploader.Id,
                LaboratoryId = byLab ? lab.Id : null,
                Status = DocumentStatuses.Completed,
                TestResults = results,
            };
            context.MedicalDocuments.Add(document);
            await context.SaveChangesAsync();

            context.AuditEvents.Add(new AuditEvent
            {
                At = date,
                UserId = uploader.Id,
                UserName = uploader.FullName,
                UserRole = uploader.Role,
                LaboratoryId = byLab ? lab.Id : null,
                Action = AuditActions.DocumentUploaded,
                DocumentId = document.Id,
                PatientId = patient.Id,
                Details = fileName,
            });
        }
        await context.SaveChangesAsync();
    }

    private static double ValueAt(Curve curve, int visit, double t, DateTime date, Random random)
    {
        if (curve.Spikes != null && curve.Spikes.TryGetValue(visit, out var spike))
        {
            return spike;
        }
        // Плавный переход (smoothstep): изменения выглядят как реальное лечение, а не прямая линия
        var eased = t * t * (3 - 2 * t);
        var seasonal = curve.Seasonal * Math.Cos(2 * Math.PI * (date.Month - 1) / 12.0); // пик/провал в январе
        var noise = (random.NextDouble() * 2 - 1) * curve.Noise;
        var value = curve.Start + (curve.End - curve.Start) * eased + seasonal + noise;
        return Math.Max(value, Math.Pow(10, -curve.Decimals));
    }

    private static ReferenceMedicalValue? FindReference(List<ReferenceMedicalValue> references, string metric, string gender, int age) =>
        references
            .Where(r => r.MetricName.Equals(metric, StringComparison.OrdinalIgnoreCase))
            .Where(r => r.Sex == gender || r.Sex == ReferenceMedicalValue.AnySex)
            .Where(r => (r.AgeFrom ?? 0) <= age && (r.AgeTo ?? int.MaxValue) >= age)
            .OrderBy(r => r.Sex == ReferenceMedicalValue.AnySex ? 1 : 0)
            .FirstOrDefault();

    // Диапазон в том же виде, как его печатают лаборатории: "120-155", "≤5.2", "≥60" (граница входит в норму, как в справочнике)
    private static string RangeText(ReferenceMedicalValue reference)
    {
        static string F(decimal value) => value.ToString("0.###", CultureInfo.InvariantCulture);
        return (reference.MinNormal, reference.MaxNormal) switch
        {
            ({ } min, { } max) => $"{F(min)}-{F(max)}",
            (null, { } max) => $"≤{F(max)}",
            ({ } min, null) => $"≥{F(min)}",
            _ => string.Empty,
        };
    }

    private static void AddCareConnections(AppDbContext context, User patient, ShowcasePatient spec, Laboratory lab, List<User> staff, List<User> cityDoctors, int index)
    {
        var start = patient.CreatedAt.AddDays(3);
        var family = cityDoctors.First(d => d.Specialty == "Family medicine");
        var specialist = cityDoctors.First(d => d.Specialty == spec.StorySpecialty);

        Active(context, patient, family, null, staff, start);
        if (specialist.Id != family.Id)
        {
            Active(context, patient, specialist, null, staff, start.AddDays(20));
        }
        Active(context, patient, null, lab, staff, start.AddDays(1));

        // Несколько «живых» состояний, чтобы было что показать в интерфейсе
        var extra = cityDoctors.FirstOrDefault(d => d.Specialty == (index % 2 == 0 ? "Cardiologist" : "Internal medicine") && d.Id != specialist.Id && d.Id != family.Id);
        if (extra == null)
        {
            return;
        }
        var requestedAt = DateTime.UtcNow.AddDays(-(1 + index));
        if (index % 3 == 0)
        {
            // Запрос ждёт ответа врача — у врача непрочитанное уведомление
            var connection = new CareConnection
            {
                Patient = patient, ProviderType = CareProviderTypes.Doctor, Doctor = extra, Status = CareConnectionStatuses.Requested,
                PatientMessage = "Hello doctor, I would like a second opinion on my recent results.", RequestedAt = requestedAt,
            };
            context.CareConnections.Add(connection);
            Notify(context, extra.Id, NotificationTypes.CareRequestReceived, patient.FullName, "New patient request",
                $"{patient.FullName} would like you to be their doctor on Healthly.", Notifier.CareLink, connection, requestedAt, read: false);
        }
        else if (index % 3 == 1)
        {
            // Врач принял — пациент должен подтвердить, что делится данными
            var connection = new CareConnection
            {
                Patient = patient, ProviderType = CareProviderTypes.Doctor, Doctor = extra, Status = CareConnectionStatuses.Accepted,
                RequestedAt = requestedAt, RespondedAt = requestedAt.AddHours(5), RespondedByUserId = extra.Id,
            };
            context.CareConnections.Add(connection);
            Notify(context, patient.Id, NotificationTypes.CareRequestAccepted, extra.FullName, $"{extra.FullName} accepted your request",
                $"Share your medical records with {extra.FullName}? Your doctor can see them only after you confirm.",
                Notifier.CareLink, connection, requestedAt.AddHours(5), read: false);
        }
    }

    // Активная связь (пациент уже подтвердил) и уведомления, которые к ней привели (прочитанные)
    private static void Active(AppDbContext context, User patient, User? doctor, Laboratory? lab, List<User> staff, DateTime requestedAt)
    {
        var responder = doctor ?? staff[0];
        var connection = new CareConnection
        {
            Patient = patient,
            ProviderType = doctor != null ? CareProviderTypes.Doctor : CareProviderTypes.Laboratory,
            Doctor = doctor,
            Laboratory = lab,
            Status = CareConnectionStatuses.Active,
            RequestedAt = requestedAt,
            RespondedAt = requestedAt.AddHours(3),
            RespondedByUserId = responder.Id,
            ConfirmedAt = requestedAt.AddHours(4),
        };
        context.CareConnections.Add(connection);

        var provider = doctor?.FullName ?? lab!.Name;
        Notify(context, patient.Id, NotificationTypes.CareRequestAccepted, provider, $"{provider} accepted your request",
            doctor != null
                ? $"Share your medical records with {provider}? Your doctor can see them only after you confirm."
                : $"Allow {provider} to add new lab results to your account? The laboratory does not see your medical records.",
            Notifier.CareLink, connection, requestedAt.AddHours(3), read: true);
        if (doctor != null)
        {
            Notify(context, doctor.Id, NotificationTypes.CareSharingConfirmed, patient.FullName, $"{patient.FullName} shared their records with you",
                "You can now see their documents, results and trends.", $"/admin/users/{patient.Id}", connection, requestedAt.AddHours(4), read: true);
        }
        else
        {
            foreach (var member in staff)
            {
                Notify(context, member.Id, NotificationTypes.CareSharingConfirmed, patient.FullName, $"{patient.FullName} confirmed {lab!.Name}",
                    "You can upload their lab reports; their Healthly ID is in your patient list.", Notifier.LabLink, connection, requestedAt.AddHours(4), read: true);
            }
        }
    }

    private static void Notify(AppDbContext context, int userId, string type, string actor, string title, string body, string link, CareConnection connection, DateTime at, bool read) =>
        context.Notifications.Add(new Notification
        {
            UserId = userId, Type = type, ActorName = actor, Title = title, Body = body, Link = link,
            CareConnection = connection, CreatedAt = at, ReadAt = read ? at.AddHours(1) : null,
        });

    // Бланк анализов в PDF (с текстовым слоем — его можно прочитать и отправить на ИИ-анализ кнопкой на сайте)
    private static byte[] CreateReportPdf(Laboratory lab, User patient, DateTime date, List<TestResult> results)
    {
        var lines = new List<string>
        {
            $"{lab.Name} - Laboratory report",
            $"{lab.Address}",
            "",
            $"Patient: {patient.FullName}    Healthly ID: {patient.PatientCode}",
            $"Sample collected: {date:yyyy-MM-dd}",
            "",
            $"{"Test",-24}{"Result",-10}{"Unit",-16}Reference range",
        };
        lines.AddRange(results.Select(r => $"{r.TestName,-24}{r.Value,-10}{r.Unit,-16}{r.ReferenceRange}{(r.IsAbnormal ? "  *" : "")}"));
        lines.Add("");
        lines.Add("* outside the reference range. Demo report generated for the Healthly showcase.");

        var content = new StringBuilder("BT /F1 10 Tf 50 790 Td 14 TL\n");
        foreach (var line in lines)
        {
            var safe = Ascii(line).Replace("\\", "\\\\").Replace("(", "\\(").Replace(")", "\\)");
            content.Append('(').Append(safe).Append(") Tj T*\n");
        }
        content.Append("ET");
        var stream = content.ToString();

        string[] objects =
        [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
            $"<< /Length {stream.Length} >>\nstream\n{stream}\nendstream",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>",
        ];
        var pdf = new StringBuilder("%PDF-1.4\n");
        var offsets = new List<int>();
        for (var i = 0; i < objects.Length; i++)
        {
            offsets.Add(pdf.Length);
            pdf.Append($"{i + 1} 0 obj\n{objects[i]}\nendobj\n");
        }
        var xref = pdf.Length;
        pdf.Append($"xref\n0 {objects.Length + 1}\n0000000000 65535 f \n");
        foreach (var offset in offsets)
        {
            pdf.Append($"{offset:D10} 00000 n \n");
        }
        pdf.Append($"trailer\n<< /Size {objects.Length + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n");
        return Encoding.ASCII.GetBytes(pdf.ToString());
    }

    private static string Email(string localPart) => $"{Slug(localPart)}@{EmailDomain}";

    private static string Slug(string text) =>
        string.Concat(Ascii(text).ToLowerInvariant().Select(ch => char.IsLetterOrDigit(ch) || ch == '.' ? ch : '-')).Trim('-');

    // Турецкие буквы → латиница (для e-mail и шрифта PDF без кириллицы/диакритики)
    private static string Ascii(string text)
    {
        var map = new Dictionary<char, string>
        {
            ['ç'] = "c", ['Ç'] = "C", ['ğ'] = "g", ['Ğ'] = "G", ['ı'] = "i", ['İ'] = "I", ['ö'] = "o", ['Ö'] = "O",
            ['ş'] = "s", ['Ş'] = "S", ['ü'] = "u", ['Ü'] = "U", ['–'] = "-", ['—'] = "-", ['≤'] = "<=", ['≥'] = ">=",
        };
        var builder = new StringBuilder(text.Length);
        foreach (var ch in text)
        {
            builder.Append(map.TryGetValue(ch, out var replacement) ? replacement : ch < 128 ? ch.ToString() : "?");
        }
        return builder.ToString();
    }
}
