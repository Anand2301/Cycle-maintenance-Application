using Cycle_App.Data;
using Cycle_App.Common.Errors;
using CycleMaintenance.Features.Catalogue;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;
using FluentValidation;
using Npgsql;

namespace CycleMaintenance.Features.Parts.CreatePart;

public class CreatePartEndpoint : Endpoint<CreatePartEndpoint.Request, CreatePartEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public CreatePartEndpoint(IDbConnectionFactory dbConnectionFactory, ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Post("/api/parts");
        Roles("Admin", "Manager");
    }

    public override async Task HandleAsync(Request req, CancellationToken ct)
    {
        if (_currentUser.UserId == Guid.Empty)
        {
            await this.SendErrorAsync(StatusCodes.Status401Unauthorized, ErrorCodes.Unauthorized, "Authenticated user is required.", ct: ct);
            return;
        }

        if (!_currentUser.IsAdmin)
        {
            await this.SendErrorAsync(
                StatusCodes.Status403Forbidden,
                ErrorCodes.Forbidden,
                "Only Admin can manually assign product SKU and HSN codes. Manager catalogue creation is policy-blocked pending confirmation.",
                "sku",
                ErrorCodes.Forbidden,
                "Admin authority required for SKU and HSN assignment.",
                ct);
            return;
        }

        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        const string sql = """
            INSERT INTO Products (Sku, HsnSacCode, Name, CostPrice, UnitPrice, GstRate, PurchaseTaxRate, IsActive, CreatedBy)
            VALUES (@Sku, @HsnSacCode, @Name, @PurchaseCost, @SellingPrice, @GstRate, @PurchaseTaxRate, TRUE, @ActorId)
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
            var created = await connection.QuerySingleAsync<Response>(
                new CommandDefinition(
                    sql,
                    new
                    {
                        Sku = req.Sku.Trim(),
                        HsnSacCode = req.HsnSacCode.Trim(),
                        Name = req.Name.Trim(),
                        PurchaseCost = req.PurchaseCost!.Value,
                        SellingPrice = req.SellingPrice!.Value,
                        GstRate = req.GstRate ?? 12m,
                        req.PurchaseTaxRate,
                        ActorId = _currentUser.UserId
                    },
                    cancellationToken: ct));

            if (_currentUser.IsManager && !_currentUser.IsAdmin)
            {
                await connection.ExecuteAsync(new CommandDefinition("""
                    INSERT INTO public.NotificationLogs (UserId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status)
                    VALUES (@UserId, 'admin-audit', 'Email', 'ManagerAction', @Subject, @BodyPreview, 'Queued');
                    """, new
                {
                    UserId = _currentUser.UserId,
                    Subject = $"Manager added part: {created.Name}",
                    BodyPreview = $"Manager {_currentUser.Email ?? _currentUser.UserId.ToString()} created part {created.Name} (selling price {created.SellingPrice:0.00})."
                }, cancellationToken: ct));
            }

            await Send.ResponseAsync(created, StatusCodes.Status201Created, ct);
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
        public string Sku { get; set; } = string.Empty;
        public string HsnSacCode { get; set; } = string.Empty;
        public string Name { get; set; } = string.Empty;
        public decimal? PurchaseCost { get; set; }
        public decimal? SellingPrice { get; set; }
        public decimal? GstRate { get; set; }
        public decimal? PurchaseTaxRate { get; set; }
    }

    public class Validator : Validator<Request>
    {
        public Validator()
        {
            RuleFor(x => x.Sku)
                .NotEmpty().WithMessage("Product code (SKU) is required.")
                .Must(s => !string.IsNullOrWhiteSpace(s) && s.Trim().Length <= 50)
                .WithMessage("Product code (SKU) must be between 1 and 50 characters.");

            RuleFor(x => x.HsnSacCode)
                .NotEmpty().WithMessage("HSN code is required.")
                .Must(h => !string.IsNullOrWhiteSpace(h) && System.Text.RegularExpressions.Regex.IsMatch(h.Trim(), @"^[0-9]{4,8}$"))
                .WithMessage("HSN code must be 4 to 8 digits (leading zeros preserved).");

            RuleFor(x => x.Name)
                .NotEmpty().WithMessage("Part name is required.")
                .Must(n => !string.IsNullOrWhiteSpace(n) && n.Trim().Length <= 150)
                .WithMessage("Part name must be between 1 and 150 characters.");

            RuleFor(x => x.PurchaseCost).MonetaryAmountRules("Purchase cost");
            RuleFor(x => x.SellingPrice).MonetaryAmountRules("Selling price");
            RuleFor(x => x.GstRate)
                .InclusiveBetween(0m, 100m)
                .When(x => x.GstRate.HasValue)
                .WithMessage("GST rate must be between 0 and 100.");
            RuleFor(x => x.PurchaseTaxRate)
                .InclusiveBetween(0m, 100m)
                .When(x => x.PurchaseTaxRate.HasValue)
                .WithMessage("Purchase GST rate must be between 0 and 100.");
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
