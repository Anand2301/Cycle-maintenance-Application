using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Cycles.UpdateCycle;

public class UpdateCycleRequest
{
    public Guid? CustomerId { get; set; }
    public string Brand { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public string SerialNumber { get; set; } = string.Empty;
    public string? BicycleType { get; set; }
    public string? Colour { get; set; }
    public DateOnly? PurchaseDate { get; set; }
    public string? Notes { get; set; }
}

public class UpdateCycleValidator : Validator<UpdateCycleRequest>
{
    public UpdateCycleValidator()
    {
        RuleFor(x => x.Brand)
            .NotEmpty()
            .Must(b => !string.IsNullOrWhiteSpace(b))
            .WithMessage("Bicycle brand is required.")
            .MaximumLength(100)
            .WithMessage("Bicycle brand cannot exceed 100 characters.");

        RuleFor(x => x.Model)
            .NotEmpty()
            .Must(m => !string.IsNullOrWhiteSpace(m))
            .WithMessage("Cycle model is required.")
            .MaximumLength(150)
            .WithMessage("Cycle model cannot exceed 150 characters.");

        RuleFor(x => x.SerialNumber)
            .NotEmpty()
            .Must(s => !string.IsNullOrWhiteSpace(s))
            .WithMessage("Serial number is required.")
            .MaximumLength(100)
            .WithMessage("Serial number cannot exceed 100 characters.");

        RuleFor(x => x.BicycleType)
            .Must(t => CycleValidationRules.AllowedBicycleTypes.Contains(t!))
            .When(x => !string.IsNullOrWhiteSpace(x.BicycleType))
            .WithMessage("Bicycle type must be Road, MTB, Hybrid, Gravel, Electric, Kids, or Other.");

        RuleFor(x => x.Colour)
            .MaximumLength(50)
            .When(x => !string.IsNullOrWhiteSpace(x.Colour))
            .WithMessage("Colour cannot exceed 50 characters.");

        RuleFor(x => x.Notes)
            .MaximumLength(2000)
            .When(x => !string.IsNullOrWhiteSpace(x.Notes))
            .WithMessage("Notes cannot exceed 2000 characters.");
    }
}

public class UpdateCycleEndpoint : Endpoint<UpdateCycleRequest, GetCyclesResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdateCycleEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/cycles/{id}");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(UpdateCycleRequest req, CancellationToken ct)
    {
        var cycleId = Route<Guid>("id");
        if (cycleId == Guid.Empty)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidInputFormat,
                "Invalid cycle ID.",
                "id",
                ErrorCodes.InvalidInputFormat,
                "Cycle ID must be a valid non-empty GUID.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
        await using var transaction = await connection.BeginTransactionWithActorAsync(_currentUser.UserId, ct);

        try
        {
            const string lockSql = """
                SELECT Id, CustomerId, BicycleType
                FROM Cycles
                WHERE Id = @Id
                  AND DeletedAt IS NULL
                FOR UPDATE;
                """;

            var existing = await connection.QuerySingleOrDefaultAsync<LockedCycleRow>(
                new CommandDefinition(lockSql, new { Id = cycleId }, transaction: transaction, cancellationToken: ct));

            if (existing is null)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status404NotFound,
                    ErrorCodes.CycleNotFound,
                    "Cycle not found.",
                    "id",
                    ErrorCodes.CycleNotFound,
                    "Cycle not found.",
                    ct);
                return;
            }

            if (req.CustomerId.HasValue && req.CustomerId.Value != Guid.Empty && req.CustomerId.Value != existing.CustomerId)
            {
                await transaction.RollbackAsync(ct);
                await this.SendErrorAsync(
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "Bicycle ownership cannot be reassigned through cycle update.",
                    "customerId",
                    ErrorCodes.Conflict,
                    "CustomerId cannot be changed on an existing bicycle.",
                    ct);
                return;
            }

            var bicycleType = string.IsNullOrWhiteSpace(req.BicycleType)
                ? existing.BicycleType
                : req.BicycleType.Trim();

            const string updateSql = """
                UPDATE Cycles
                SET
                    Brand = @Brand,
                    Model = @Model,
                    BicycleType = @BicycleType,
                    SerialNumber = @SerialNumber,
                    Colour = @Colour,
                    PurchaseDate = @PurchaseDate,
                    Notes = @Notes,
                    UpdatedAt = NOW()
                WHERE Id = @Id
                  AND DeletedAt IS NULL;

                SELECT
                    c.Id,
                    c.CustomerId,
                    cu.Name AS CustomerName,
                    c.Brand,
                    c.Model,
                    c.BicycleType,
                    c.SerialNumber,
                    c.Colour,
                    c.PurchaseDate,
                    c.Notes,
                    c.QrToken,
                    c.IsActive,
                    c.CreatedAt,
                    c.UpdatedAt
                FROM Cycles c
                INNER JOIN CustomerProfiles cu ON cu.Id = c.CustomerId
                WHERE c.Id = @Id;
                """;

            var updated = await connection.QuerySingleAsync<GetCyclesResponse>(
                new CommandDefinition(
                    updateSql,
                    new
                    {
                        Id = cycleId,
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
            await Send.OkAsync(updated, ct);
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    private sealed class LockedCycleRow
    {
        public Guid Id { get; set; }
        public Guid CustomerId { get; set; }
        public string BicycleType { get; set; } = "Other";
    }
}
