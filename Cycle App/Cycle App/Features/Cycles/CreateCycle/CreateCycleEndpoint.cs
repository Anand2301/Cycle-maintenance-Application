using Cycle_App.Common.Errors;
using Cycle_App.Data;
using Cycle_App.Features.Cycles.CreateCycle;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.Cycles.CreateCycle;

public class CreateCycleEndpoint
    : Endpoint<CreateCycleRequest, CreateCycleResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public CreateCycleEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/cycles");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CreateCycleRequest req,
        CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string customerSql = """
                SELECT Id, IsActive, DeletedAt
                FROM CustomerProfiles
                WHERE Id = @CustomerId
                FOR SHARE;
                """;

            var customer = await connection.QuerySingleOrDefaultAsync<CustomerStateRow>(
                new CommandDefinition(
                    customerSql,
                    new { req.CustomerId },
                    transaction: transaction,
                    cancellationToken: ct));

            if (customer is null || customer.DeletedAt.HasValue)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.NotFound,
                    "Customer not found.",
                    "customerId",
                    ErrorCodes.NotFound,
                    "Customer does not exist or has been deactivated.",
                    ct);
                return;
            }

            if (!customer.IsActive)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidReference,
                    "Cannot register a bicycle for an inactive customer.",
                    "customerId",
                    ErrorCodes.InvalidReference,
                    "Customer account is inactive.",
                    ct);
                return;
            }

            var bicycleType = string.IsNullOrWhiteSpace(req.BicycleType)
                ? "Other"
                : req.BicycleType.Trim();

            const string sql = """
                INSERT INTO Cycles
                (
                    CustomerId,
                    Brand,
                    Model,
                    BicycleType,
                    SerialNumber,
                    Colour,
                    PurchaseDate,
                    Notes
                )
                VALUES
                (
                    @CustomerId,
                    @Brand,
                    @Model,
                    @BicycleType,
                    @SerialNumber,
                    @Colour,
                    @PurchaseDate,
                    @Notes
                )
                RETURNING
                    Id,
                    CustomerId,
                    Brand,
                    Model,
                    BicycleType,
                    SerialNumber,
                    Colour,
                    PurchaseDate,
                    Notes,
                    QrToken,
                    IsActive,
                    CreatedAt;
                """;

            var cycle = await connection.QuerySingleAsync<CreateCycleResponse>(
                new CommandDefinition(
                    sql,
                    new
                    {
                        req.CustomerId,
                        Brand = req.Brand.Trim(),
                        Model = req.Model.Trim(),
                        BicycleType = bicycleType,
                        SerialNumber = req.SerialNumber.Trim(),
                        Colour = string.IsNullOrWhiteSpace(req.Colour) ? null : req.Colour.Trim(),
                        req.PurchaseDate,
                        Notes = string.IsNullOrWhiteSpace(req.Notes) ? null : req.Notes.Trim()
                    },
                    transaction: transaction,
                    cancellationToken: ct));

            await transaction.CommitAsync(ct);
            await Send.OkAsync(cycle, ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    private sealed class CustomerStateRow
    {
        public Guid Id { get; set; }
        public bool IsActive { get; set; }
        public DateTime? DeletedAt { get; set; }
    }
}
