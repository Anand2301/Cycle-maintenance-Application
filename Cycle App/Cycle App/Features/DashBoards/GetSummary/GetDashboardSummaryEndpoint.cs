using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.Dashboard.GetSummary;

public class GetDashboardSummaryEndpoint
    : EndpointWithoutRequest<GetDashboardSummaryEndpoint.Response>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly ICurrentUserService _currentUser;

    public GetDashboardSummaryEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        ICurrentUserService currentUser)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/dashboard/summary");
        Roles("Admin", "Employee", "Technician");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);

        // Admin dashboard
        if (_currentUser.IsAdmin)
        {
            const string sql = """
                SELECT
                    COUNT(*) AS TotalTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name = 'New'
                    ) AS NewTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name = 'Assigned'
                    ) AS AssignedTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name = 'In Progress'
                    ) AS InProgressTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name = 'Completed'
                    ) AS CompletedTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name = 'Cancelled'
                    ) AS CancelledTickets

                FROM Tickets t
                INNER JOIN Statuses s
                    ON t.StatusId = s.Id
                WHERE t.DeletedAt IS NULL;
                """;

            var ticketSummary =
                await connection.QuerySingleAsync<AdminTicketSummary>(
                    new CommandDefinition(sql, cancellationToken: ct));

            const string customerSql = """
                SELECT COUNT(*)
                FROM CustomerProfiles
                WHERE IsActive = TRUE
                  AND DeletedAt IS NULL;
                """;

            const string cycleSql = """
                SELECT COUNT(*)
                FROM Cycles
                WHERE IsActive = TRUE
                  AND DeletedAt IS NULL;
                """;

            var totalCustomers =
                await connection.ExecuteScalarAsync<int>(
                    new CommandDefinition(customerSql, cancellationToken: ct));

            var totalCycles =
                await connection.ExecuteScalarAsync<int>(
                    new CommandDefinition(cycleSql, cancellationToken: ct));

            await Send.OkAsync(
                new Response
                {
                    Role = "Admin",

                    TotalTickets = ticketSummary.TotalTickets,
                    NewTickets = ticketSummary.NewTickets,
                    AssignedTickets = ticketSummary.AssignedTickets,
                    InProgressTickets = ticketSummary.InProgressTickets,
                    CompletedTickets = ticketSummary.CompletedTickets,
                    CancelledTickets = ticketSummary.CancelledTickets,

                    TotalCustomers = totalCustomers,
                    TotalCycles = totalCycles
                },
                ct);

            return;
        }

        // Employee / Technician dashboard
        if (_currentUser.IsTechnician)
        {
            const string sql = """
                SELECT
                    COUNT(*) AS AssignedTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name IN
                        (
                            'New',
                            'Assigned',
                            'In Progress',
                            'On Hold',
                            'Quality Check',
                            'Ready for Collection'
                        )
                    ) AS PendingTickets,

                    COUNT(*) FILTER (
                        WHERE s.Name = 'Completed'
                    ) AS CompletedTickets

                FROM Tickets t
                INNER JOIN Statuses s
                    ON t.StatusId = s.Id
                WHERE t.AssigneeId = @UserId
                  AND t.DeletedAt IS NULL;
                """;

            var summary =
                await connection.QuerySingleAsync<EmployeeTicketSummary>(
                    new CommandDefinition(
                        sql,
                        new
                        {
                            UserId = _currentUser.UserId
                        },
                        cancellationToken: ct));

            await Send.OkAsync(
                new Response
                {
                    Role = "Employee",

                    AssignedTickets = summary.AssignedTickets,
                    PendingTickets = summary.PendingTickets,
                    CompletedTickets = summary.CompletedTickets
                },
                ct);

            return;
        }

        // Other roles are not allowed to access the dashboard.
        await this.SendErrorAsync(
            StatusCodes.Status403Forbidden,
            ErrorCodes.Forbidden,
            "You are not authorized to access the dashboard.",
            ct: ct);
    }

    private class AdminTicketSummary
    {
        public int TotalTickets { get; set; }

        public int NewTickets { get; set; }

        public int AssignedTickets { get; set; }

        public int InProgressTickets { get; set; }

        public int CompletedTickets { get; set; }

        public int CancelledTickets { get; set; }
    }

    private class EmployeeTicketSummary
    {
        public int AssignedTickets { get; set; }

        public int PendingTickets { get; set; }

        public int CompletedTickets { get; set; }
    }

    public new class Response
    {
        public string Role { get; set; } = string.Empty;

        // Admin
        public int TotalTickets { get; set; }

        public int NewTickets { get; set; }

        public int AssignedTickets { get; set; }

        public int InProgressTickets { get; set; }

        public int CompletedTickets { get; set; }

        public int CancelledTickets { get; set; }

        public int TotalCustomers { get; set; }

        public int TotalCycles { get; set; }

        // Employee
        public int PendingTickets { get; set; }
    }
}