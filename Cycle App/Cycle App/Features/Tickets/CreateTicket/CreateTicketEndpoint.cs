using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Tickets.CreateTicket;

public class CreateTicketEndpoint
    : Endpoint<CreateTicketRequest, CreateTicketResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;
    private readonly ILogger<CreateTicketEndpoint> _logger;

   public CreateTicketEndpoint(
    IDbConnectionFactory dbConnectionFactory,
    ICurrentUserService currentUser,
    ILogger<CreateTicketEndpoint> logger)
{
    _dbConnectionFactory = dbConnectionFactory;
    _currentUser = currentUser;
    _logger = logger;
}

    public override void Configure()
    {
        Post("/api/tickets");
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(
        CreateTicketRequest req,
        CancellationToken ct)
    {
        using var connection = _dbConnectionFactory.CreateConnection();

        const string validationSql = """
            SELECT EXISTS
            (
                SELECT 1
                FROM Cycles
                WHERE Id = @CycleId
                  AND CustomerId = @CustomerId
                  AND IsActive = TRUE
            );
            """;

        var cycleBelongsToCustomer =
            await connection.QuerySingleAsync<bool>(
                validationSql,
                new
                {
                    req.CycleId,
                    req.CustomerId
                });

        if (!cycleBelongsToCustomer)
        {
            await this.SendErrorAsync(
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidReference,
                "The selected cycle does not belong to the selected customer.",
                "cycleId",
                ErrorCodes.InvalidReference,
                "The selected cycle does not belong to the selected customer.",
                ct);
            return;
        }

        const string sql = """
            INSERT INTO Tickets
            (
                CustomerId,
                CycleId,
                CompanyName,
                StatusId,
                PriorityId,
                AssigneeId,
                ContactPhone,
                ContactEmail,
                Description,
                CreatedBy,
                UDF1, 
                UDF2, 
                UDF3, 
                UDF4, 
                UDF5, 
                UDF6, 
                UDF7, 
                UDF8, 
                UDF9, 
                UDF10
            )
            VALUES
            (
                @CustomerId,
                @CycleId,
                @CompanyName,
                @StatusId,
                @PriorityId,
                @AssigneeId,
                @ContactPhone,
                @ContactEmail,
                @Description,
                @CreatedBy,
                @UDF1, 
                @UDF2, 
                @UDF3, 
                @UDF4, 
                @UDF5, 
                @UDF6, 
                @UDF7, 
                @UDF8, 
                @UDF9, 
                @UDF10
            )
            RETURNING
                Id,
                CustomerId,
                CycleId,
                CompanyName,
                StatusId,
                PriorityId,
                AssigneeId,
                ContactPhone,
                ContactEmail,
                Description,
                CreatedAt,
                CreatedBy;
            """;

            try
{
    var ticket = await connection.QuerySingleAsync<CreateTicketResponse>(
        sql,
        new
        {
            req.CustomerId,
            req.CycleId,
            req.CompanyName,
            req.StatusId,
            req.PriorityId,
            req.AssigneeId,
            req.ContactPhone,
            req.ContactEmail,
            req.Description,

            req.UDF1,
            req.UDF2,
            req.UDF3,
            req.UDF4,
            req.UDF5,
            req.UDF6,
            req.UDF7,
            req.UDF8,
            req.UDF9,
            req.UDF10,

            CreatedBy = _currentUser.UserId
        });

    await Send.OkAsync(ticket, ct);
}
catch (Exception ex)
{
    _logger.LogError(ex, "Failed to create ticket");

    throw;
}
    }
}