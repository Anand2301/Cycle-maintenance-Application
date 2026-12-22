using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Billing.GetInvoices;

public class GetInvoicesEndpoint : Endpoint<GetInvoicesEndpoint.Request, GetInvoicesEndpoint.PagedResponse>
{
    private const int DefaultPageSize = 20;
    private const int MaxPageSize = 100;

    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetInvoicesEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/invoices");
        Roles("Admin", "Manager", "Technician");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var page = req.Page ?? 1;
        var pageSize = req.PageSize ?? DefaultPageSize;

        if (page < 1)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Page must be >= 1.", "page", ErrorCodes.ValidationError, "Invalid page.", ct);
            return;
        }
        if (pageSize < 1 || pageSize > MaxPageSize)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, $"PageSize must be 1..{MaxPageSize}.", "pageSize", ErrorCodes.ValidationError, "Invalid pageSize.", ct);
            return;
        }

        var searchPattern = string.IsNullOrWhiteSpace(req.Search)
            ? null
            : $"%{CatalogueValidation.EscapeLikePattern(req.Search.Trim())}%";

        var status = string.IsNullOrWhiteSpace(req.Status) ? null : req.Status.Trim();

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT COUNT(*)
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE (CAST(@ServiceCenterId AS uuid) IS NULL OR i.ServiceCenterId = CAST(@ServiceCenterId AS uuid))
              AND (CAST(@TicketId AS uuid) IS NULL OR i.TicketId = CAST(@TicketId AS uuid))
              AND (CAST(@CustomerId AS uuid) IS NULL OR t.CustomerId = CAST(@CustomerId AS uuid))
              AND (CAST(@Status AS text) IS NULL OR i.InvoiceStatus = CAST(@Status AS text))
              AND (CAST(@FromDate AS date) IS NULL OR i.CreatedAt::date >= CAST(@FromDate AS date))
              AND (CAST(@ToDate AS date) IS NULL OR i.CreatedAt::date <= CAST(@ToDate AS date))
              AND (@IsAdmin = TRUE
                   OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = i.ServiceCenterId))
                   OR (@IsPureTechnician = TRUE AND t.AssigneeId = @UserId AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = i.ServiceCenterId)))
              AND (CAST(@Search AS text) IS NULL OR i.InvoiceNumber ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR i.CustomerName ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR i.CustomerPhone ILIKE CAST(@Search AS text) ESCAPE '\');

            SELECT
                i.Id,
                i.TicketId,
                t.TicketNumber,
                i.ServiceCenterId,
                i.ServiceCenterName,
                i.InvoiceNumber,
                i.CustomerName,
                i.CustomerPhone,
                i.BicycleSnapshot,
                i.SubTotal,
                i.DiscountAmount,
                i.TaxableAmount,
                i.TotalTaxAmount,
                i.GrandTotal,
                i.AdvanceAppliedAmount,
                i.PaidAmount,
                i.DueAmount,
                i.InvoiceStatus,
                i.PaymentStatus,
                i.HasUnknownCost,
                i.IssuedAt,
                i.CreatedAt
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE (CAST(@ServiceCenterId AS uuid) IS NULL OR i.ServiceCenterId = CAST(@ServiceCenterId AS uuid))
              AND (CAST(@TicketId AS uuid) IS NULL OR i.TicketId = CAST(@TicketId AS uuid))
              AND (CAST(@CustomerId AS uuid) IS NULL OR t.CustomerId = CAST(@CustomerId AS uuid))
              AND (CAST(@Status AS text) IS NULL OR i.InvoiceStatus = CAST(@Status AS text))
              AND (CAST(@FromDate AS date) IS NULL OR i.CreatedAt::date >= CAST(@FromDate AS date))
              AND (CAST(@ToDate AS date) IS NULL OR i.CreatedAt::date <= CAST(@ToDate AS date))
              AND (@IsAdmin = TRUE
                   OR (@IsManager = TRUE AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = i.ServiceCenterId))
                   OR (@IsPureTechnician = TRUE AND t.AssigneeId = @UserId AND EXISTS (SELECT 1 FROM public.UserServiceCenters usc WHERE usc.UserId = @UserId AND usc.ServiceCenterId = i.ServiceCenterId)))
              AND (CAST(@Search AS text) IS NULL OR i.InvoiceNumber ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR i.CustomerName ILIKE CAST(@Search AS text) ESCAPE '\'
                   OR i.CustomerPhone ILIKE CAST(@Search AS text) ESCAPE '\')
            ORDER BY i.CreatedAt DESC, i.Id DESC
            LIMIT @PageSize OFFSET @Offset;
            """;

        using var multi = await connection.QueryMultipleAsync(
            new CommandDefinition(
                sql,
                new
                {
                    req.ServiceCenterId,
                    req.TicketId,
                    req.CustomerId,
                    Status = status,
                    req.FromDate,
                    req.ToDate,
                    Search = searchPattern,
                    PageSize = pageSize,
                    Offset = (page - 1) * pageSize,
                    IsAdmin = _currentUser.IsAdmin,
                    IsManager = _currentUser.IsManager,
                    IsPureTechnician = _currentUser.IsPureTechnician,
                    UserId = _currentUser.UserId
                },
                cancellationToken: ct));

        var totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<ItemResponse>()).ToList();

        await Send.OkAsync(new PagedResponse
        {
            Items = items,
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        }, ct);
    }

    public class Request
    {
        public int? Page { get; set; }
        public int? PageSize { get; set; }
        public Guid? ServiceCenterId { get; set; }
        public Guid? TicketId { get; set; }
        public Guid? CustomerId { get; set; }
        public string? Status { get; set; }
        public DateOnly? FromDate { get; set; }
        public DateOnly? ToDate { get; set; }
        public string? Search { get; set; }
    }

    public class ItemResponse
    {
        public Guid Id { get; set; }
        public Guid TicketId { get; set; }
        public string? TicketNumber { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public string InvoiceNumber { get; set; } = string.Empty;
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string? BicycleSnapshot { get; set; }
        public decimal SubTotal { get; set; }
        public decimal DiscountAmount { get; set; }
        public decimal TaxableAmount { get; set; }
        public decimal TotalTaxAmount { get; set; }
        public decimal GrandTotal { get; set; }
        public decimal AdvanceAppliedAmount { get; set; }
        public decimal PaidAmount { get; set; }
        public decimal DueAmount { get; set; }
        public string InvoiceStatus { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public bool HasUnknownCost { get; set; }
        public DateTimeOffset? IssuedAt { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
    }

    public class PagedResponse
    {
        public List<ItemResponse> Items { get; set; } = new();
        public int TotalCount { get; set; }
        public int Page { get; set; }
        public int PageSize { get; set; }
    }
}
