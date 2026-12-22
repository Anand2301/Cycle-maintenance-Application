using Cycle_App.Common.Errors;
using Cycle_App.Data;
using CycleMaintenance.Services.Authentication;
using Dapper;
using FastEndpoints;

namespace CycleMaintenance.Features.ClientPortal;

public class GetClientDashboardEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;

    public GetClientDashboardEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser)
    {
        _db = db;
        _currentUser = currentUser;
    }

    public override void Configure()
    {
        Get("/api/client/dashboard");
        Roles("Customer");
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }

        await using var conn = await _db.CreateOpenConnectionAsync(ct);

        const string sql = """
            SELECT
                (SELECT COUNT(*) FROM public.Cycles WHERE CustomerId = @CustomerId AND IsActive = TRUE) AS BicycleCount,
                (SELECT COUNT(*) FROM public.Tickets t INNER JOIN public.Statuses s ON s.Id = t.StatusId
                 WHERE t.CustomerId = @CustomerId AND t.DeletedAt IS NULL AND s.Name NOT IN ('Completed', 'Cancelled', 'Delivered')) AS ActiveServiceCount,
                (SELECT COUNT(*) FROM public.ServiceHistory WHERE CustomerId = @CustomerId) AS CompletedServiceCount,
                (SELECT COUNT(*) FROM public.Invoices i INNER JOIN public.Tickets t ON t.Id = i.TicketId
                 WHERE t.CustomerId = @CustomerId AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled') AND i.DueAmount > 0) AS PendingInvoiceCount;

            SELECT t.Id, t.TicketNumber, s.Name AS Status, c.Brand, c.Model, sc.Name AS ServiceCenterName, t.UpdatedAt, t.CreatedAt
            FROM public.Tickets t
            INNER JOIN public.Statuses s ON s.Id = t.StatusId
            INNER JOIN public.Cycles c ON c.Id = t.CycleId
            INNER JOIN public.ServiceCenters sc ON sc.Id = t.ServiceCenterId
            WHERE t.CustomerId = @CustomerId AND t.DeletedAt IS NULL AND s.Name NOT IN ('Completed', 'Cancelled', 'Delivered')
            ORDER BY t.CreatedAt DESC
            LIMIT 5;

            SELECT i.Id, i.InvoiceNumber, i.InvoiceStatus, i.GrandTotal, i.PaidAmount, i.DueAmount, i.IssuedAt
            FROM public.Invoices i
            INNER JOIN public.Tickets t ON t.Id = i.TicketId
            WHERE t.CustomerId = @CustomerId AND i.InvoiceStatus NOT IN ('Draft', 'Cancelled')
            ORDER BY COALESCE(i.IssuedAt, i.CreatedAt) DESC
            LIMIT 5;

            SELECT a.Id, a.AppointmentNumber, a.AppointmentDate, a.AppointmentTime, a.Status, sc.Name AS ServiceCenterName, c.Brand, c.Model
            FROM public.Appointments a
            INNER JOIN public.ServiceCenters sc ON sc.Id = a.ServiceCenterId
            LEFT JOIN public.Cycles c ON c.Id = a.CycleId
            WHERE a.CustomerId = @CustomerId AND a.DeletedAt IS NULL AND a.Status IN ('Booked', 'Confirmed')
            ORDER BY a.ScheduledAt ASC
            LIMIT 5;

            SELECT Id AS CycleId, Brand, Model, SerialNumber, NextServiceDueDate
            FROM public.Cycles
            WHERE CustomerId = @CustomerId AND IsActive = TRUE AND NextServiceDueDate IS NOT NULL
            ORDER BY NextServiceDueDate ASC
            LIMIT 5;
            """;

        using var multi = await conn.QueryMultipleAsync(new CommandDefinition(sql, new { CustomerId = customerId }, cancellationToken: ct));
        var counts = await multi.ReadSingleAsync<dynamic>();
        var activeServices = (await multi.ReadAsync<dynamic>()).ToList();
        var recentInvoices = (await multi.ReadAsync<dynamic>()).ToList();
        var upcomingAppointments = (await multi.ReadAsync<dynamic>()).ToList();
        var dueReminders = (await multi.ReadAsync<dynamic>()).ToList();

        await Send.OkAsync(new { counts, activeServices, recentInvoices, upcomingAppointments, dueReminders }, ct);
    }
}

public class GetClientProfileEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientProfileEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/profile"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var profile = await conn.QuerySingleOrDefaultAsync<dynamic>(new CommandDefinition("""
            SELECT Id, Name, PhoneNumber, Email, Address, PreferredContactChannel, NotificationOptIn, CreatedAt
            FROM public.CustomerProfiles
            WHERE Id = @CustomerId AND IsActive = TRUE AND DeletedAt IS NULL;
            """, new { CustomerId = customerId }, cancellationToken: ct));
        if (profile is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Profile not found.", ct: ct);
            return;
        }
        await Send.OkAsync(profile, ct);
    }
}

public class GetClientBicyclesEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientBicyclesEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/bicycles"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var items = (await conn.QueryAsync<dynamic>(new CommandDefinition("""
            SELECT Id, Brand, Model, SerialNumber, Colour AS Color, BicycleType, NextServiceDueDate, IsActive, CreatedAt
            FROM public.Cycles
            WHERE CustomerId = @CustomerId AND IsActive = TRUE
            ORDER BY CreatedAt DESC;
            """, new { CustomerId = customerId }, cancellationToken: ct))).ToList();
        await Send.OkAsync(new { items }, ct);
    }
}

public class GetClientBicycleDetailEndpoint : EndpointWithoutRequest
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _currentUser;
    public GetClientBicycleDetailEndpoint(IDbConnectionFactory db, ICurrentUserService currentUser) { _db = db; _currentUser = currentUser; }
    public override void Configure() { Get("/api/client/bicycles/{id}"); Roles("Customer"); }

    public override async Task HandleAsync(CancellationToken ct)
    {
        if (!ClientPortalGuard.TryGetCustomerId(this, _currentUser, out var customerId))
        {
            await this.SendErrorAsync(StatusCodes.Status403Forbidden, ErrorCodes.Forbidden, "Customer scope required.", ct: ct);
            return;
        }
        var id = Route<Guid>("id");
        await using var conn = await _db.CreateOpenConnectionAsync(ct);
        var item = await conn.QuerySingleOrDefaultAsync<dynamic>(new CommandDefinition("""
            SELECT Id, Brand, Model, SerialNumber, Colour AS Color, BicycleType, Notes, NextServiceDueDate, IsActive, CreatedAt
            FROM public.Cycles
            WHERE Id = @Id AND CustomerId = @CustomerId;
            """, new { Id = id, CustomerId = customerId }, cancellationToken: ct));
        if (item is null)
        {
            await this.SendErrorAsync(StatusCodes.Status404NotFound, ErrorCodes.NotFound, "Bicycle not found.", ct: ct);
            return;
        }
        await Send.OkAsync(item, ct);
    }
}
