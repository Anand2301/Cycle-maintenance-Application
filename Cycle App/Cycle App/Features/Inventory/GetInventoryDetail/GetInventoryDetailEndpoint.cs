using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Inventory.GetInventoryDetail;

public class GetInventoryDetailEndpoint : EndpointWithoutRequest<GetInventoryDetailEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetInventoryDetailEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/inventory/{id}");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var id = Route<Guid>("id");
        if (id == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.InvalidInputFormat, "Invalid inventory ID.", "id", ErrorCodes.InvalidInputFormat, "Inventory ID must be a valid GUID.", ct);
            return;
        }

        var isAdmin = _currentUser.IsAdmin;

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string itemSql = """
            SELECT
                sci.Id,
                sci.ServiceCenterId,
                sc.Name AS ServiceCenterName,
                sci.ProductId,
                p.Name AS ProductName,
                p.Sku,
                p.UnitPrice AS SellingPrice,
                sci.QuantityOnHand,
                sci.ReorderThreshold,
                CASE
                    WHEN sci.QuantityOnHand = 0 THEN 'OutOfStock'
                    WHEN sci.QuantityOnHand <= sci.ReorderThreshold THEN 'LowStock'
                    ELSE 'InStock'
                END AS StockAlertStatus,
                sci.AverageUnitCost,
                sci.TotalInventoryValue,
                sci.ValuationStatus,
                sci.LastRestockedAt,
                sci.UpdatedAt
            FROM public.ServiceCenterInventory sci
            INNER JOIN public.Products p ON p.Id = sci.ProductId
            INNER JOIN public.ServiceCenters sc ON sc.Id = sci.ServiceCenterId
            WHERE sci.Id = @Id;
            """;

        var item = await connection.QuerySingleOrDefaultAsync<Response>(
            new CommandDefinition(itemSql, new { Id = id }, cancellationToken: ct));

        if (item is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Inventory record not found.", ct: ct);
            return;
        }

        if (!isAdmin)
        {
            const string scopeSql = """
                SELECT EXISTS (
                    SELECT 1 FROM public.UserServiceCenters
                    WHERE UserId = @UserId AND ServiceCenterId = @ServiceCenterId
                );
                """;
            var hasAccess = await connection.QuerySingleAsync<bool>(
                new CommandDefinition(scopeSql, new { _currentUser.UserId, item.ServiceCenterId }, cancellationToken: ct));
            if (!hasAccess)
            {
                await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Access denied for this service centre inventory.", ct: ct);
                return;
            }
        }

        const string txSql = """
            SELECT
                Id,
                TransactionType,
                QuantityChange,
                QuantityAfter,
                ReferenceNumber,
                UnitCost,
                TotalCost,
                PurchaseId,
                TicketId,
                Notes,
                CreatedAt
            FROM public.InventoryTransactions
            WHERE ServiceCenterId = @ServiceCenterId AND ProductId = @ProductId
            ORDER BY CreatedAt DESC, Id DESC
            LIMIT 50;
            """;

        var transactions = (await connection.QueryAsync<TransactionResponse>(
            new CommandDefinition(txSql, new { item.ServiceCenterId, item.ProductId }, cancellationToken: ct))).ToList();

        if (!isAdmin)
        {
            item.AverageUnitCost = null;
            item.TotalInventoryValue = null;
            foreach (var tx in transactions)
            {
                tx.UnitCost = null;
                tx.TotalCost = null;
            }
        }

        item.RecentTransactions = transactions;
        await Send.OkAsync(item, ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public Guid ServiceCenterId { get; set; }
        public string ServiceCenterName { get; set; } = string.Empty;
        public Guid ProductId { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public string? Sku { get; set; }
        public decimal SellingPrice { get; set; }
        public int QuantityOnHand { get; set; }
        public int ReorderThreshold { get; set; }
        public string StockAlertStatus { get; set; } = string.Empty;
        public decimal? AverageUnitCost { get; set; }
        public decimal? TotalInventoryValue { get; set; }
        public string ValuationStatus { get; set; } = string.Empty;
        public DateTimeOffset? LastRestockedAt { get; set; }
        public DateTimeOffset UpdatedAt { get; set; }
        public List<TransactionResponse> RecentTransactions { get; set; } = new();
    }

    public class TransactionResponse
    {
        public Guid Id { get; set; }
        public string TransactionType { get; set; } = string.Empty;
        public int QuantityChange { get; set; }
        public int QuantityAfter { get; set; }
        public string? ReferenceNumber { get; set; }
        public decimal? UnitCost { get; set; }
        public decimal? TotalCost { get; set; }
        public Guid? PurchaseId { get; set; }
        public Guid? TicketId { get; set; }
        public string? Notes { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
    }
}
