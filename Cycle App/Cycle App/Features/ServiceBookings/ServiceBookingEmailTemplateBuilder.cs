using System.Globalization;
using System.Net;
using System.Text;

namespace CycleMaintenance.Features.ServiceBookings;

public sealed record ServiceBookingEmailRecord(
    Guid Id,
    string BookingReference,
    string Status,
    DateTime CreatedAt,
    string Name,
    string PhoneNumber,
    string? Email,
    string? Address,
    string BicycleType,
    string? BicycleModel,
    string ServicePackageCode,
    string ServicePackageName,
    DateOnly PreferredDate,
    TimeOnly PreferredTime,
    string? IssueNotes);

public sealed record ServiceBookingEmailContent(
    string Subject,
    string HtmlBody,
    string PlainTextBody);

public static class ServiceBookingEmailTemplateBuilder
{
    public static ServiceBookingEmailContent Build(
        ServiceBookingEmailRecord booking,
        string? scmsBaseUrl)
    {
        var subject = $"New Service Booking | FreeWheel Factory | {SanitizeHeaderValue(booking.BookingReference)}";

        var createdUtc = booking.CreatedAt.Kind == DateTimeKind.Utc
            ? booking.CreatedAt
            : booking.CreatedAt.Kind == DateTimeKind.Local
                ? booking.CreatedAt.ToUniversalTime()
                : DateTime.SpecifyKind(booking.CreatedAt, DateTimeKind.Utc);
        var createdIst = TimeZoneInfo.ConvertTimeFromUtc(createdUtc, ResolveIstTimeZone());
        var submittedAtIst = createdIst.ToString("dd MMMM yyyy, hh:mm tt", CultureInfo.InvariantCulture) + " IST";
        var preferredDateStr = booking.PreferredDate.ToString("dd MMMM yyyy", CultureInfo.InvariantCulture);
        var preferredTimeDt = booking.PreferredDate.ToDateTime(booking.PreferredTime);
        var preferredTimeIst = preferredTimeDt.ToString("hh:mm tt", CultureInfo.InvariantCulture) + " IST";

        var scmsUrl = BuildSafeScmsDashboardUrl(scmsBaseUrl);

        // Plain-text alternative (omits missing optional fields)
        var text = new StringBuilder();
        text.AppendLine("FREEWHEEL FACTORY — NEW SERVICE BOOKING");
        text.AppendLine();
        text.AppendLine("A customer has submitted a new bicycle service booking through the FreeWheel Factory website.");
        text.AppendLine();
        text.AppendLine("BOOKING DETAILS");
        text.AppendLine($"- Booking Reference: {booking.BookingReference}");
        text.AppendLine($"- Booking Status: {booking.Status}");
        text.AppendLine($"- Submitted At: {submittedAtIst}");
        text.AppendLine();
        text.AppendLine("CUSTOMER DETAILS");
        text.AppendLine($"- Customer Name: {booking.Name}");
        text.AppendLine($"- Mobile Number: {booking.PhoneNumber}");
        AppendOptionalText(text, "Email Address", booking.Email);
        AppendOptionalText(text, "Address", booking.Address);
        text.AppendLine();
        text.AppendLine("BICYCLE DETAILS");
        text.AppendLine($"- Bicycle Type: {booking.BicycleType}");
        AppendOptionalText(text, "Bicycle Model", booking.BicycleModel);
        text.AppendLine();
        text.AppendLine("SERVICE DETAILS");
        text.AppendLine($"- Service Package: {booking.ServicePackageName}");
        text.AppendLine($"- Service Package Code: {booking.ServicePackageCode}");
        text.AppendLine($"- Preferred Service Date: {preferredDateStr}");
        text.AppendLine($"- Preferred Service Time: {preferredTimeIst}");
        AppendOptionalText(text, "Additional Issues", booking.IssueNotes);
        text.AppendLine();
        text.AppendLine("Please contact the customer to confirm the requested service appointment.");
        if (scmsUrl is not null)
        {
            text.AppendLine();
            text.AppendLine($"Open SCMS Dashboard: {scmsUrl}");
        }

        // Responsive HTML email with strict HTML encoding of every customer value
        var html = new StringBuilder();
        html.AppendLine("<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\" /><meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\" />");
        html.AppendLine($"<title>{Enc(subject)}</title></head>");
        html.AppendLine("<body style=\"margin:0;padding:24px;background-color:#0b0b0c;color:#f5f5f5;font-family:Arial,Helvetica,sans-serif;line-height:1.55;\">");
        html.AppendLine("<div style=\"max-width:600px;margin:0 auto;background-color:#141416;border:1px solid #2b2b30;border-radius:10px;overflow:hidden;\">");
        html.AppendLine("<div style=\"background-color:#080808;border-bottom:2px solid #E10600;padding:22px 28px;\">");
        html.AppendLine("<div style=\"font-size:11px;letter-spacing:2.5px;color:#E10600;font-weight:700;text-transform:uppercase;\">FreeWheel Factory</div>");
        html.AppendLine("<h1 style=\"margin:6px 0 0;font-size:20px;color:#ffffff;font-weight:700;\">NEW SERVICE BOOKING</h1></div>");
        html.AppendLine("<div style=\"padding:24px 28px;\">");
        html.AppendLine("<p style=\"margin:0 0 20px;color:#d4d4d8;font-size:14px;\">A customer has submitted a new bicycle service booking through the FreeWheel Factory website.</p>");

        AppendSectionStart(html, "BOOKING DETAILS");
        AppendHtmlRow(html, "Booking Reference", booking.BookingReference, boldValue: true);
        AppendHtmlRow(html, "Booking Status", booking.Status);
        AppendHtmlRow(html, "Submitted At", submittedAtIst);
        AppendSectionEnd(html);

        AppendSectionStart(html, "CUSTOMER DETAILS");
        AppendHtmlRow(html, "Customer Name", booking.Name);
        AppendHtmlRow(html, "Mobile Number", booking.PhoneNumber);
        AppendOptionalHtmlRow(html, "Email Address", booking.Email);
        AppendOptionalHtmlRow(html, "Address", booking.Address, preserveNewlines: true);
        AppendSectionEnd(html);

        AppendSectionStart(html, "BICYCLE DETAILS");
        AppendHtmlRow(html, "Bicycle Type", booking.BicycleType);
        AppendOptionalHtmlRow(html, "Bicycle Model", booking.BicycleModel);
        AppendSectionEnd(html);

        AppendSectionStart(html, "SERVICE DETAILS");
        AppendHtmlRow(html, "Service Package", booking.ServicePackageName);
        AppendHtmlRow(html, "Service Package Code", booking.ServicePackageCode);
        AppendHtmlRow(html, "Preferred Service Date", preferredDateStr);
        AppendHtmlRow(html, "Preferred Service Time", preferredTimeIst);
        AppendOptionalHtmlRow(html, "Additional Issues", booking.IssueNotes, preserveNewlines: true);
        AppendSectionEnd(html);

        html.AppendLine("<p style=\"margin:20px 0 0;color:#d4d4d8;font-size:14px;\">Please contact the customer to confirm the requested service appointment.</p>");

        if (scmsUrl is not null)
        {
            html.AppendLine($"<p style=\"margin:24px 0 0;\"><a href=\"{Enc(scmsUrl)}\" style=\"display:inline-block;background-color:#E10600;color:#ffffff;text-decoration:none;font-weight:700;font-size:13px;letter-spacing:0.6px;padding:12px 22px;border-radius:6px;\">Open SCMS Dashboard</a></p>");
        }

        html.AppendLine("</div></div></body></html>");

        return new ServiceBookingEmailContent(subject, html.ToString(), text.ToString());
    }

    private static TimeZoneInfo ResolveIstTimeZone()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("Asia/Kolkata"); }
        catch { return TimeZoneInfo.FindSystemTimeZoneById("India Standard Time"); }
    }

    private static string? BuildSafeScmsDashboardUrl(string? scmsBaseUrl)
    {
        if (string.IsNullOrWhiteSpace(scmsBaseUrl)) return null;
        if (!Uri.TryCreate(scmsBaseUrl.Trim().TrimEnd('/'), UriKind.Absolute, out var uri)) return null;
        if (!string.Equals(uri.Scheme, Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(uri.Scheme, Uri.UriSchemeHttp, StringComparison.OrdinalIgnoreCase))
        {
            return null;
        }
        return $"{uri.GetLeftPart(UriPartial.Authority)}/service-bookings";
    }

    private static string SanitizeHeaderValue(string value) =>
        value.Replace("\r", string.Empty).Replace("\n", string.Empty).Trim();

    private static string Enc(string value) => WebUtility.HtmlEncode(value);

    private static void AppendOptionalText(StringBuilder sb, string label, string? value)
    {
        if (!string.IsNullOrWhiteSpace(value))
        {
            sb.AppendLine($"- {label}: {value.Trim()}");
        }
    }

    private static void AppendSectionStart(StringBuilder html, string title)
    {
        html.AppendLine($"<h2 style=\"margin:20px 0 8px;font-size:11px;letter-spacing:1.8px;color:#E10600;text-transform:uppercase;\">{Enc(title)}</h2>");
        html.AppendLine("<table role=\"presentation\" cellpadding=\"0\" cellspacing=\"0\" style=\"width:100%;border-collapse:collapse;background-color:#1c1c20;border:1px solid #2b2b30;border-radius:6px;\">");
    }

    private static void AppendSectionEnd(StringBuilder html) =>
        html.AppendLine("</table>");

    private static void AppendOptionalHtmlRow(StringBuilder html, string label, string? value, bool preserveNewlines = false)
    {
        if (!string.IsNullOrWhiteSpace(value))
        {
            AppendHtmlRow(html, label, value.Trim(), preserveNewlines: preserveNewlines);
        }
    }

    private static void AppendHtmlRow(StringBuilder html, string label, string value, bool boldValue = false, bool preserveNewlines = false)
    {
        var encoded = Enc(value);
        if (preserveNewlines)
        {
            encoded = encoded.Replace("\r\n", "<br />").Replace("\n", "<br />").Replace("\r", "<br />");
        }

        var weight = boldValue ? "700" : "400";
        html.AppendLine($"<tr><td style=\"padding:9px 12px;width:40%;color:#a1a1aa;font-size:13px;border-bottom:1px solid #2b2b30;vertical-align:top;\">{Enc(label)}</td>");
        html.AppendLine($"<td style=\"padding:9px 12px;color:#f5f5f5;font-size:13px;font-weight:{weight};border-bottom:1px solid #2b2b30;vertical-align:top;\">{encoded}</td></tr>");
    }
}
