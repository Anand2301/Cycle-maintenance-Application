using System.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Services.Accounts;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Accounts;

public class AccountsFilterRequest
{
    public string? Period { get; set; }
    public DateOnly? FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
    public Guid? ServiceCenterId { get; set; }
    public string? AccountCode { get; set; }
    public int? Page { get; set; }
    public int? PageSize { get; set; }
}

internal static class AccountsRequestHelper
{
    public static async Task<(bool Ok, DateOnly FromDate, DateOnly ToDate, string PeriodLabel)> ValidateAndResolveAsync(
        IEndpoint endpoint,
        IDbConnection conn,
        AccountsFilterRequest req,
        CancellationToken ct)
    {
        if (req.ServiceCenterId.HasValue)
        {
            var exists = await conn.QuerySingleAsync<bool>(
                new CommandDefinition("SELECT EXISTS (SELECT 1 FROM public.ServiceCenters WHERE Id = @Id AND IsActive = TRUE);",
                    new { Id = req.ServiceCenterId.Value }, cancellationToken: ct));

            if (!exists)
            {
                await endpoint.HttpContext.Response.SendAsync(
                    ApiErrorFactory.Create(endpoint.HttpContext, StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Service centre not found or inactive."),
                    StatusCodes.Status404NotFound, cancellation: ct);
                return (false, default, default, string.Empty);
            }
        }

        try
        {
            var (fromDate, toDate, period) = AccountsDateFilterHelper.ResolveRange(req.Period, req.FromDate, req.ToDate);
            return (true, fromDate, toDate, period);
        }
        catch (ArgumentException ex)
        {
            await endpoint.HttpContext.Response.SendAsync(
                ApiErrorFactory.Create(endpoint.HttpContext, StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, ex.Message),
                StatusCodes.Status400BadRequest, cancellation: ct);
            return (false, default, default, string.Empty);
        }
    }
}
