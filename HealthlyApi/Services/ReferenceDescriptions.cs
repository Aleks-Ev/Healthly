using HealthlyApi.Data;
using Microsoft.EntityFrameworkCore;

namespace HealthlyApi.Services;

// Пояснения к показателям («что это и зачем») из справочника норм: название или синоним → текст.
// Названия в TestResults — как их записал человек при подтверждении (обычно название из справочника, но бывает синоним)
public static class ReferenceDescriptions
{
    public static async Task<Dictionary<string, string>> LoadAsync(AppDbContext context, CancellationToken cancellationToken = default)
    {
        var rows = await context.ReferenceMedicalValues.AsNoTracking()
            .Where(r => r.Description != "")
            .ToListAsync(cancellationToken);
        var lookup = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        foreach (var row in rows)
        {
            foreach (var name in row.AllNames())
            {
                lookup.TryAdd(name, row.Description);
            }
        }
        return lookup;
    }

    public static string For(this Dictionary<string, string> lookup, string testName) =>
        lookup.TryGetValue(testName.Trim(), out var text) ? text : string.Empty;
}
