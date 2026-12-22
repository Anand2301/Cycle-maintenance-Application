using Cycle_App.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Npgsql;

namespace CycleMaintenance.Features.Parts.UpdatePart;

public class UpdatePartEndpoint : Endpoint<UpdatePartEndpoint.Request, UpdatePartEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public UpdatePartEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Put("/api/parts/{Id}");
        Roles("Admin");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        var routeId = Route<Guid>("Id");
        if (routeId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Valid part ID is required.", "id", ErrorCodes.ValidationError, "Invalid part ID.", ct);
            return;
        }

        if (req.Id.HasValue && req.Id.Value != Guid.Empty && req.Id.Value != routeId)
        {
            await this.SendErrorAsync(StatusCodes.Status400BadRequest, ErrorCodes.ValidationError, "Body ID does not match route ID.", "id", ErrorCodes.ValidationError, "Mismatched ID.", ct);
            return;
        }

        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            UPDATE Products
            SET
                Sku = COALESCE(@Sku, Sku),
                HsnSacCode = COALESCE(@HsnSacCode, HsnSacCode),
                Name = @Name,
                CostPrice = @PurchaseCost,
                UnitPrice = @SellingPrice,
                GstRate = COALESCE(@GstRate, GstRate),
                PurchaseTaxRate = COALESCE(@PurchaseTaxRate, PurchaseTaxRate),
                IsActive = COALESCE(@IsActive, IsActive),
                UpdatedAt = NOW(),
                UpdatedBy = @ActorId
            WHERE Id = @Id
            RETURNING
                Id,
                Sku,
                HsnSacCode,
                Name,
                CostPrice AS PurchaseCost,
                UnitPrice AS SellingPrice,
                GstRate,
                PurchaseTaxRate,
                IsActive,
                CreatedAt,
                UpdatedAt,
                CreatedBy,
                UpdatedBy;
            """;

        try
        {
            var updated = await connection.QuerySingleOrDefaultAsync<Response>(
                new CommandDefinition(
                    sql,
                    new
                    {
                        Id = routeId,
                        Sku = string.IsNullOrWhiteSpace(req.Sku) ? null : req.Sku.Trim(),
                        HsnSacCode = string.IsNullOrWhiteSpace(req.HsnSacCode) ? null : req.HsnSacCode.Trim(),
                        Name = req.Name.Trim(),
                        PurchaseCost = req.PurchaseCost!.Value,
                        SellingPrice = req.SellingPrice!.Value,
                        req.GstRate,
                        req.PurchaseTaxRate,
                        req.IsActive,
                        ActorId = _currentUser.UserId
                    },
                    cancellationToken: ct));

            if (updated is null)
            {
                await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Part not found.", "id", ErrorCodes.NotFound, "Part not found.", ct);
                return;
            }

            await Send.OkAsync(updated, ct);
        }
        catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            var isSku = ex.ConstraintName?.Contains("sku", StringComparison.OrdinalIgnoreCase) == true;
            await this.SendErrorAsync(
                StatusCodes.Status409Conflict,
                ErrorCodes.Conflict,
                isSku ? "A part with this product code (SKU) already exists." : "A part with this name already exists.",
                isSku ? "sku" : "name",
                ErrorCodes.Conflict,
                isSku ? "Duplicate product SKU." : "Duplicate part name.",
                ct);
        }
    }

    public class Request
    {
        public Guid? Id { get; set; }
        public string? Sku { get; set; }
        public string? HsnSacCode { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal? PurchaseCost { get; set; }
        public decimal? SellingPrice { get; set; }
        public decimal? GstRate { get; set; }
        public decimal? PurchaseTaxRate { get; set; }
        public bool? IsActive { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Sku)
                .Must(s => !string.IsNullOrWhiteSpace(s) && s.Trim().Length <= 50)
                .When(x => x.Sku is not null)
                .WithMessage("Product code (SKU) must be between 1 and 50 characters.");

            RuleFor(x => x.HsnSacCode)
                .Must(h => !string.IsNullOrWhiteSpace(h) && System.Text.RegularExpressions.Regex.IsMatch(h.Trim(), @"^[0-9]{4,8}$"))
                .When(x => x.HsnSacCode is not null)
                .WithMessage("HSN code must be 4 to 8 digits.");

            RuleFor(x => x.Name)
                .NotEmpty().WithMessage("Part name is required.")
                .Must(n => !string.IsNullOrWhiteSpace(n) && n.Trim().Length <= 150)
                .WithMessage("Part name must be between 1 and 150 characters.");

            RuleFor(x => x.PurchaseCost).MonetaryAmountRules("Purchase cost");
            RuleFor(x => x.SellingPrice).MonetaryAmountRules("Selling price");
        }
    }

    public new class Response
    {
        public Guid Id { get; set; }
        public string? Sku { get; set; }
        public string? HsnSacCode { get; set; }
        public string Name { get; set; } = string.Empty;
        public decimal PurchaseCost { get; set; }
        public decimal SellingPrice { get; set; }
        public decimal GstRate { get; set; }
        public decimal? PurchaseTaxRate { get; set; }
        public bool IsActive { get; set; }
        public DateTimeOffset CreatedAt { get; set; }
        public DateTimeOffset? UpdatedAt { get; set; }
        public Guid? CreatedBy { get; set; }
        public Guid? UpdatedBy { get; set; }
    }
}
