using System.ComponentModel.DataAnnotations;
using HealthlyApi.Models;

namespace HealthlyApi.Dtos;

// Ответ API — без PasswordHash
public record UserResponse(
    int Id,
    string Email,
    string FullName,
    string Role,
    double? Height,
    double? Weight,
    string Gender,
    string PhoneNumber,
    DateOnly? DateOfBirth,
    string City,
    DateTime CreatedAt,
    string? PatientCode,      // Healthly ID пациента ("HL-7K3P9Q"): называет в лаборатории или показывает QR-код
    int? LaboratoryId,        // для LabStaff — лаборатория сотрудника
    string? LaboratoryName,
    // Профиль врача (пустой у других ролей)
    string Specialty,
    string Workplace,
    string Bio,
    string Languages,
    bool AcceptingPatients,
    bool EmailConfirmed);     // подтвердил e-mail по ссылке из письма (иначе сайт показывает напоминание)

// POST /api/users — создание пользователя администратором
public class CreateUserRequest
{
    [Required, EmailAddress, MaxLength(256)]
    public string Email { get; set; } = string.Empty;

    [Required, MaxLength(200)]
    public string FullName { get; set; } = string.Empty;

    [Required, MinLength(8), MaxLength(128)]
    public string Password { get; set; } = string.Empty;

    [Required, AllowedValues(Roles.Patient, Roles.Doctor, Roles.Admin, Roles.LabStaff)]
    public string Role { get; set; } = Roles.Patient;

    // Обязательна для LabStaff (проверяет контроллер)
    public int? LaboratoryId { get; set; }

    [Range(30, 300)]
    public double? Height { get; set; } // см

    [Range(1, 500)]
    public double? Weight { get; set; } // кг

    // Для пациента пол и дата рождения обязательны (проверяет контроллер): по ним выбираются нормы анализов
    [AllowedValues(Genders.Female, Genders.Male, Genders.Other, "", null, ErrorMessage = "Select Female, Male or Other")]
    public string? Gender { get; set; }

    [RegularExpression(ProfileValidation.TurkishPhonePattern, ErrorMessage = ProfileValidation.TurkishPhoneMessage)]
    public string? PhoneNumber { get; set; }

    [AdultDateOfBirth]
    public DateOnly? DateOfBirth { get; set; } // "YYYY-MM-DD"

    [AllowedValues(
        TestingCities.Istanbul, TestingCities.Ankara, TestingCities.Izmir, TestingCities.Antalya,
        TestingCities.Bursa, TestingCities.Adana, TestingCities.Gaziantep, TestingCities.Konya, "", null,
        ErrorMessage = "Select a city where you will be testing")]
    public string? City { get; set; }

    // Профиль врача (виден пациентам при выборе врача); для других ролей не используется. null — не менять
    [MaxLength(100)]
    public string? Specialty { get; set; }

    [MaxLength(200)]
    public string? Workplace { get; set; }

    [MaxLength(600)]
    public string? Bio { get; set; }

    [MaxLength(100)]
    public string? Languages { get; set; }

    public bool? AcceptingPatients { get; set; }
}

// PUT /api/users/{id} — полное обновление профиля.
// Role и Password может менять только Admin (null = не менять).
public class UpdateUserRequest
{
    [Required, EmailAddress, MaxLength(256)]
    public string Email { get; set; } = string.Empty;

    [Required, MaxLength(200)]
    public string FullName { get; set; } = string.Empty;

    [Range(30, 300)]
    public double? Height { get; set; }

    [Range(1, 500)]
    public double? Weight { get; set; }

    [AllowedValues(Genders.Female, Genders.Male, Genders.Other, "", null, ErrorMessage = "Select Female, Male or Other")]
    public string? Gender { get; set; }

    // Телефон, дата рождения, город: null — не менять (старые клиенты их не присылают и не должны стереть);
    // пустая строка у телефона и города — очистить
    [RegularExpression(ProfileValidation.TurkishPhonePattern, ErrorMessage = ProfileValidation.TurkishPhoneMessage)]
    public string? PhoneNumber { get; set; }

    [AdultDateOfBirth]
    public DateOnly? DateOfBirth { get; set; }

    [AllowedValues(
        TestingCities.Istanbul, TestingCities.Ankara, TestingCities.Izmir, TestingCities.Antalya,
        TestingCities.Bursa, TestingCities.Adana, TestingCities.Gaziantep, TestingCities.Konya, "", null,
        ErrorMessage = "Select a city where you will be testing")]
    public string? City { get; set; }

    [AllowedValues(Roles.Patient, Roles.Doctor, Roles.Admin, Roles.LabStaff, null)]
    public string? Role { get; set; }

    // Только Admin: лаборатория сотрудника (для LabStaff обязательна); null — не менять
    public int? LaboratoryId { get; set; }

    [MinLength(8), MaxLength(128)]
    public string? Password { get; set; }

    // Профиль врача (виден пациентам при выборе врача); для других ролей не используется. null — не менять
    [MaxLength(100)]
    public string? Specialty { get; set; }

    [MaxLength(200)]
    public string? Workplace { get; set; }

    [MaxLength(600)]
    public string? Bio { get; set; }

    [MaxLength(100)]
    public string? Languages { get; set; }

    public bool? AcceptingPatients { get; set; }
}

public static class UserMappings
{
    public static UserResponse ToResponse(this User user) => new(
        user.Id,
        user.Email,
        user.FullName,
        user.Role,
        user.Height,
        user.Weight,
        user.Gender,
        user.PhoneNumber,
        user.DateOfBirth,
        user.City,
        user.CreatedAt,
        user.PatientCode,
        user.LaboratoryId,
        user.Laboratory?.Name, // имя есть, если лаборатория загружена (Include)
        user.Specialty,
        user.Workplace,
        user.Bio,
        user.Languages,
        user.AcceptingPatients,
        user.EmailConfirmedAt != null);

    // Профиль врача из запроса: null — оставить как есть
    public static void ApplyDoctorProfile(this User user, string? specialty, string? workplace, string? bio, string? languages, bool? acceptingPatients)
    {
        if (specialty != null) user.Specialty = specialty.Trim();
        if (workplace != null) user.Workplace = workplace.Trim();
        if (bio != null) user.Bio = bio.Trim();
        if (languages != null) user.Languages = languages.Trim();
        if (acceptingPatients != null) user.AcceptingPatients = acceptingPatients.Value;
    }

    // "+90 (532) 123-45-67" → "+905321234567"
    public static string NormalizePhone(string phone) => "+" + new string(phone.Where(char.IsDigit).ToArray());

    // Email храним в нижнем регистре, чтобы уникальный индекс был регистронезависимым
    public static string NormalizeEmail(string email) => email.Trim().ToLowerInvariant();
}
