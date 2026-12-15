using System.Globalization;
using System.Text;
using HealthlyApi.Dtos;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;

namespace HealthlyApi.Services.Reports;

// PDF-отчёт о здоровье (GET /api/users/{id}/report/pdf) — для печати и для врача.
// Собирается библиотекой QuestPDF из тех же данных, что и JSON-отчёт и графики (UserReportResponse + IndicatorTrend):
//   1. шапка: пациент, Healthly ID, возраст, пол, дата отчёта;
//   2. сводка: документы, результаты, вне нормы, последний анализ;
//   3. таблица последних значений: норма, статус (вне нормы — терракота, критично — красный) и пояснение «что это»;
//   4. мини-графики динамики (SVG): линия значений, мятная полоса нормы, точки вне нормы выделены;
//   5. дисклеймер «не диагноз» и номера страниц.
// Цвета — палитра сайта (шалфей, терракота), шрифт QuestPDF по умолчанию (Lato — есть турецкие буквы).
public static class HealthReportPdf
{
    private const string Ink = "#2a302b";
    private const string Muted = "#6c736c";
    private const string Line = "#e3e6dd";
    private const string Sage = "#5f6b57";
    private const string SageSoft = "#eef0e9";
    private const string Band = "#dce7d8";
    private const string Abnormal = "#b4643c";
    private const string AbnormalSoft = "#f6e6da";
    private const string Critical = "#b42318";
    private const string CriticalSoft = "#fde8e6";

    public static byte[] Generate(UserReportResponse report, List<IndicatorTrend> trends, DateTime generatedAt) =>
        Build(report, trends, generatedAt).GeneratePdf();

    // Документ без генерации — для PDF и для картинок страниц (проверка вёрстки)
    public static IDocument Build(UserReportResponse report, List<IndicatorTrend> trends, DateTime generatedAt)
    {
        var user = report.User;
        var chartable = trends.Where(t => t.Points.Count >= 2).ToList();

        return Document.Create(document =>
        {
            document.Page(page =>
            {
                page.Size(PageSizes.A4);
                page.Margin(36);
                page.PageColor(Colors.White);
                page.DefaultTextStyle(style => style.FontSize(9).FontColor(Ink));

                page.Header().Element(header => Header(header, user, generatedAt));

                page.Content().PaddingTop(14).Column(column =>
                {
                    column.Spacing(16);
                    column.Item().Element(c => Summary(c, report));

                    if (report.Indicators.Count == 0)
                    {
                        column.Item().Text("No test results yet. Upload a lab report to see your results here.").FontColor(Muted);
                    }
                    else
                    {
                        column.Item().Text("Latest results").FontSize(13).SemiBold();
                        column.Item().Element(c => ResultsTable(c, report.Indicators));
                    }

                    if (chartable.Count > 0)
                    {
                        // Заголовок не остаётся один внизу страницы: переносится вместе с первыми графиками
                        column.Item().EnsureSpace(190).Column(section =>
                        {
                            section.Item().PaddingTop(6).Text("How your results changed").FontSize(13).SemiBold();
                            section.Item().PaddingBottom(4).Text("Green band — reference range. Orange points are out of range, red — critical.").FontSize(8).FontColor(Muted);
                            section.Item().Element(c => TrendGrid(c, chartable));
                        });
                    }

                    column.Item().PaddingTop(4).Background(SageSoft).Padding(10).Text(text =>
                    {
                        text.Span("This report is for information only and is not a medical diagnosis. ").SemiBold();
                        text.Span("Reference ranges depend on the laboratory, your age and sex. Discuss your results with a qualified doctor before making any health decisions.");
                    });
                });

                page.Footer().Row(row =>
                {
                    row.RelativeItem().Text($"Healthly · generated {generatedAt:yyyy-MM-dd HH:mm} UTC · confidential medical information").FontSize(7).FontColor(Muted);
                    row.ConstantItem(80).AlignRight().Text(text =>
                    {
                        text.DefaultTextStyle(style => style.FontSize(7).FontColor(Muted));
                        text.Span("Page ");
                        text.CurrentPageNumber();
                        text.Span(" of ");
                        text.TotalPages();
                    });
                });
            });
        });
    }

    private static void Header(IContainer container, UserResponse user, DateTime generatedAt)
    {
        container.BorderBottom(1).BorderColor(Line).PaddingBottom(10).Row(row =>
        {
            row.RelativeItem().Column(column =>
            {
                column.Item().Row(logo =>
                {
                    logo.ConstantItem(14).Height(14).Svg(LogoSvg).FitArea();
                    logo.AutoItem().PaddingLeft(5).Text("Healthly").FontSize(11).SemiBold().FontColor(Sage);
                });
                column.Item().PaddingTop(4).Text("Health report").FontSize(20).SemiBold();
                column.Item().Text(user.FullName).FontSize(12);
            });
            row.ConstantItem(200).AlignRight().Column(column =>
            {
                column.Spacing(2);
                if (!string.IsNullOrEmpty(user.PatientCode))
                {
                    column.Item().AlignRight().Text($"Healthly ID: {user.PatientCode}").SemiBold();
                }
                var details = new List<string>();
                if (user.DateOfBirth is { } birth)
                {
                    details.Add($"{Age(birth, generatedAt)} years (born {birth:yyyy-MM-dd})");
                }
                if (!string.IsNullOrEmpty(user.Gender))
                {
                    details.Add(user.Gender);
                }
                foreach (var detail in details)
                {
                    column.Item().AlignRight().Text(detail).FontColor(Muted);
                }
                column.Item().AlignRight().Text($"Report date: {generatedAt:yyyy-MM-dd}").FontColor(Muted);
            });
        });
    }

    private static void Summary(IContainer container, UserReportResponse report)
    {
        container.Row(row =>
        {
            row.Spacing(8);
            Tile(row.RelativeItem(), "Documents", report.DocumentsCount.ToString(CultureInfo.InvariantCulture), Ink);
            Tile(row.RelativeItem(), "Test results", report.ResultsCount.ToString(CultureInfo.InvariantCulture), Ink);
            Tile(row.RelativeItem(), "Out of range", report.AbnormalCount.ToString(CultureInfo.InvariantCulture), report.AbnormalCount > 0 ? Abnormal : Ink);
            Tile(row.RelativeItem(), "Last upload", report.LastUploadDate?.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) ?? "—", Ink);
        });
    }

    private static void Tile(IContainer container, string label, string value, string color) =>
        container.Border(1).BorderColor(Line).CornerRadius(8).Padding(10).Column(column =>
        {
            column.Item().Text(label).FontSize(8).FontColor(Muted);
            column.Item().Text(value).FontSize(16).SemiBold().FontColor(color);
        });

    private static void ResultsTable(IContainer container, List<ReportIndicator> indicators)
    {
        container.Table(table =>
        {
            table.ColumnsDefinition(columns =>
            {
                columns.RelativeColumn(4.2f);
                columns.RelativeColumn(1.6f);
                columns.RelativeColumn(1.6f);
                columns.RelativeColumn(1.4f);
                columns.RelativeColumn(1.3f);
            });

            table.Header(header =>
            {
                foreach (var title in new[] { "Test", "Latest value", "Reference range", "Status", "Measured" })
                {
                    header.Cell().BorderBottom(1).BorderColor(Line).PaddingVertical(5).Text(title).FontSize(8).SemiBold().FontColor(Muted);
                }
            });

            foreach (var indicator in indicators)
            {
                string background = indicator.IsCritical ? CriticalSoft : "#ffffff";
                IContainer Cell(IContainer cell) => cell.Background(background).BorderBottom(1).BorderColor(Line).PaddingVertical(5).PaddingRight(6);

                table.Cell().Element(Cell).Column(column =>
                {
                    column.Item().Text(indicator.TestName).SemiBold();
                    if (!string.IsNullOrEmpty(indicator.Description))
                    {
                        column.Item().PaddingTop(1).Text(indicator.Description).FontSize(7).FontColor(Muted);
                    }
                });
                table.Cell().Element(Cell).Text(text =>
                {
                    text.Span(indicator.LatestValue).SemiBold();
                    text.Span($" {indicator.Unit}").FontColor(Muted);
                });
                table.Cell().Element(Cell).Text(string.IsNullOrEmpty(indicator.ReferenceRange) ? "—" : indicator.ReferenceRange).FontColor(Muted);
                table.Cell().Element(Cell).Element(c => StatusBadge(c, indicator.IsAbnormal, indicator.IsCritical));
                table.Cell().Element(Cell).Text(indicator.MeasuredAt.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)).FontColor(Muted);
            }
        });
    }

    private static void StatusBadge(IContainer container, bool isAbnormal, bool isCritical)
    {
        var (label, color, background) = isCritical ? ("Critical", Critical, CriticalSoft)
            : isAbnormal ? ("Out of range", Abnormal, AbnormalSoft)
            : ("Normal", Sage, Band);
        container.AlignLeft().AlignTop().Background(background).CornerRadius(6).PaddingHorizontal(5).PaddingVertical(1).Text(label).FontSize(7.5f).SemiBold().FontColor(color);
    }

    private static void TrendGrid(IContainer container, List<IndicatorTrend> trends)
    {
        container.Table(table =>
        {
            table.ColumnsDefinition(columns =>
            {
                columns.RelativeColumn();
                columns.RelativeColumn();
            });
            foreach (var trend in trends)
            {
                table.Cell().Padding(4).Element(cell => TrendCard(cell, trend));
            }
        });
    }

    private static void TrendCard(IContainer container, IndicatorTrend trend)
    {
        var first = trend.Points[0];
        var latest = trend.Points[^1];
        var delta = latest.Value - first.Value;

        container.ShowEntire().Border(1).BorderColor(Line).CornerRadius(8).Padding(8).Column(column =>
        {
            column.Item().Row(row =>
            {
                row.RelativeItem().Text(trend.TestName).SemiBold();
                row.AutoItem().Text(text =>
                {
                    text.Span(Format(latest.Value)).SemiBold().FontColor(latest.IsCritical ? Critical : latest.IsAbnormal ? Abnormal : Ink);
                    text.Span($" {trend.Unit}").FontSize(7).FontColor(Muted);
                });
            });
            column.Item().PaddingTop(4).Height(62).Svg(Sparkline(trend)).FitArea();
            column.Item().PaddingTop(3).Row(row =>
            {
                row.RelativeItem().Text(string.Create(CultureInfo.InvariantCulture, $"{first.MeasuredAt:MMM yyyy} - {latest.MeasuredAt:MMM yyyy} · {trend.Points.Count} measurements")).FontSize(7).FontColor(Muted);
                row.AutoItem().Text($"{(delta >= 0 ? "+" : "-")}{Format(Math.Abs(delta))}").FontSize(7).FontColor(Muted);
            });
        });
    }

    // Мини-график в SVG: полоса нормы, линия, точки (вне нормы — цветные). Масштаб Y охватывает значения и границы нормы
    public static string Sparkline(IndicatorTrend trend, int width = 240, int height = 62)
    {
        const double pad = 6;
        var values = trend.Points.Select(p => p.Value).ToList();
        var bounds = values.Concat(new[] { trend.ReferenceMin, trend.ReferenceMax }.Where(v => v.HasValue).Select(v => v!.Value)).ToList();
        var low = bounds.Min();
        var high = bounds.Max();
        var span = high - low;
        if (span <= 0)
        {
            span = Math.Abs(high) > 0 ? Math.Abs(high) * 0.2 : 1;
        }
        low -= span * 0.12;
        high += span * 0.12;

        var firstTime = trend.Points[0].MeasuredAt.Ticks;
        var timeSpan = Math.Max(1, trend.Points[^1].MeasuredAt.Ticks - firstTime);
        double X(DateTime time) => pad + (time.Ticks - firstTime) / (double)timeSpan * (width - 2 * pad);
        double Y(double value) => pad + (high - value) / (high - low) * (height - 2 * pad);
        static string N(double number) => number.ToString("0.##", CultureInfo.InvariantCulture);

        var svg = new StringBuilder($"<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 {width} {height}\" preserveAspectRatio=\"none\">");
        if (trend.ReferenceMin.HasValue || trend.ReferenceMax.HasValue)
        {
            var top = Y(Math.Min(trend.ReferenceMax ?? high, high));
            var bottom = Y(Math.Max(trend.ReferenceMin ?? low, low));
            svg.Append($"<rect x=\"0\" y=\"{N(top)}\" width=\"{width}\" height=\"{N(Math.Max(0, bottom - top))}\" fill=\"{Band}\" fill-opacity=\"0.7\"/>");
        }
        var points = string.Join(" ", trend.Points.Select(p => $"{N(X(p.MeasuredAt))},{N(Y(p.Value))}"));
        svg.Append($"<polyline points=\"{points}\" fill=\"none\" stroke=\"{Sage}\" stroke-width=\"1.8\" stroke-linejoin=\"round\" stroke-linecap=\"round\"/>");
        foreach (var point in trend.Points)
        {
            var color = point.IsCritical ? Critical : point.IsAbnormal ? Abnormal : "#ffffff";
            var stroke = point.IsCritical ? Critical : point.IsAbnormal ? Abnormal : Sage;
            svg.Append($"<circle cx=\"{N(X(point.MeasuredAt))}\" cy=\"{N(Y(point.Value))}\" r=\"{(point.IsCritical ? 3.6 : 2.6).ToString(CultureInfo.InvariantCulture)}\" fill=\"{color}\" stroke=\"{stroke}\" stroke-width=\"1.2\"/>");
        }
        svg.Append("</svg>");
        return svg.ToString();
    }

    // Логотип — крест в скруглённом квадрате (символа ✚ нет во встроенном шрифте)
    private const string LogoSvg =
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 14 14\"><rect width=\"14\" height=\"14\" rx=\"4\" fill=\"#eef0e9\"/>" +
        "<path d=\"M5.6 3h2.8v2.6H11v2.8H8.4V11H5.6V8.4H3V5.6h2.6z\" fill=\"#5f6b57\"/></svg>";

    private static string Format(double value) => value.ToString("0.##", CultureInfo.InvariantCulture);

    private static int Age(DateOnly birth, DateTime now)
    {
        var today = DateOnly.FromDateTime(now);
        var age = today.Year - birth.Year;
        return birth > today.AddYears(-age) ? age - 1 : age;
    }
}
