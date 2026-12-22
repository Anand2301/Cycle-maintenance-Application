using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Dashboard.GetTickets;

public class GetDashboardTicketsEndpoint
    : EndpointWithoutRequest<List<GetDashboardTicketsEndpoint.Response>>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetDashboardTicketsEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/dashboard/tickets");
        Roles("Admin", "Manager", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Admin -> all recent tickets
        // Employee / Technician -> only tickets assigned to the logged-in user (PII masked)

        const string sql = """
            SELECT
                t.Id,
                t.CustomerId,
                t.CycleId,
                c.Name AS CustomerName,
                cy.Model AS CycleModel,
                cy.SerialNumber,
                NULL::varchar(200) AS CompanyName,
                t.StatusId,
                s.Name AS Status,
                t.PriorityId,
                p.Name AS Priority,
                t.AssigneeId,
                TRIM(CONCAT(
                    u.FirstName,
                    ' ',
                    COALESCE(u.LastName, '')
                )) AS AssigneeName,
                CASE WHEN @IsAdmin = TRUE THEN t.ContactPhone ELSE NULL END AS ContactPhone,
                CASE WHEN @IsAdmin = TRUE THEN t.ContactEmail ELSE NULL END AS ContactEmail,
                t.Description,
                t.CreatedAt,
                t.UpdatedAt
            FROM Tickets t
            INNER JOIN CustomerProfiles c
                ON t.CustomerId = c.Id
            INNER JOIN Cycles cy
                ON t.CycleId = cy.Id
            INNER JOIN Statuses s
                ON t.StatusId = s.Id
            INNER JOIN Priorities p
                ON t.PriorityId = p.Id
            LEFT JOIN Users u
                ON t.AssigneeId = u.Id
            WHERE t.DeletedAt IS NULL
              AND (
                @IsAdmin = TRUE
                OR (
                    @IsManager = TRUE
                    AND EXISTS (
                        SELECT 1 FROM public.UserServiceCenters usc
                        WHERE usc.UserId = @UserId AND usc.ServiceCenterId = t.ServiceCenterId
                    )
                )
                OR (
                    @IsEmployee = TRUE
                    AND t.AssigneeId = @UserId
                )
              )
            ORDER BY t.CreatedAt DESC
            LIMIT 10;
            """;

        var isAdmin = _currentUser.IsAdmin;
        var isManager = _currentUser.IsManager;
        var isEmployee = _currentUser.IsTechnician;

        if (!isAdmin && !isManager && !isEmployee)
        {
            await this.SendErrorAsync(
                StatusCodes.Status403Forbidden,
                ErrorCodes.Forbidden,
                "You are not authorized to access the dashboard.",
                ct: ct);
            return;
        }

        var tickets = await connection.QueryAsync<Response>(
            new CommandDefinition(
                sql,
                new
                {
                    IsAdmin = isAdmin,
                    IsManager = isManager,
                    IsEmployee = isEmployee,
                    UserId = _currentUser.UserId
                },
                cancellationToken: ct));

        await Send.OkAsync(
            tickets.ToList(),
            ct);
    }

    public new class Response
    {
        public Guid Id { get; set; }

        public Guid CustomerId { get; set; }

        public Guid CycleId { get; set; }

        public string? CustomerName { get; set; }

        public string? CycleModel { get; set; }

        public string? SerialNumber { get; set; }

        public string? CompanyName { get; set; }

        public Guid StatusId { get; set; }

        public string? Status { get; set; }

        public Guid PriorityId { get; set; }

        public string? Priority { get; set; }

        public Guid? AssigneeId { get; set; }

        public string? AssigneeName { get; set; }

        public string? ContactPhone { get; set; }

        public string? ContactEmail { get; set; }

        public string? Description { get; set; }

        public DateTime CreatedAt { get; set; }

        public DateTime? UpdatedAt { get; set; }
    }
}