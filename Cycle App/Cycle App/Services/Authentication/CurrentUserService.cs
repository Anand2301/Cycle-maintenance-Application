using System.Security.Claims;

namespace CycleMaintenance.Services.Authentication;

public class CurrentUserService : ICurrentUserService
{
    private readonly IHttpContextAccessor _httpContextAccessor;

    public CurrentUserService(
        IHttpContextAccessor httpContextAccessor)
    {
        _httpContextAccessor = httpContextAccessor;
    }

    public Guid UserId
    {
        get
        {
            var userId = _httpContextAccessor.HttpContext?
                .User
                .FindFirst(ClaimTypes.NameIdentifier)?
                .Value;

            return Guid.TryParse(userId, out var id)
                ? id
                : Guid.Empty;
        }
    }

    public string? Email =>
        _httpContextAccessor.HttpContext?
            .User
            .FindFirst(ClaimTypes.Email)?
            .Value;

    public string? Name =>
        _httpContextAccessor.HttpContext?
            .User
            .Identity?
            .Name;

    public string? Role => Roles.FirstOrDefault();

    public IReadOnlyList<string> Roles =>
        _httpContextAccessor.HttpContext?
            .User
            .FindAll(ClaimTypes.Role)
            .Select(c => c.Value)
            .Where(v => !string.IsNullOrWhiteSpace(v))
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList()
        ?? [];

    public bool IsAdmin =>
        Roles.Any(r => string.Equals(r, "Admin", StringComparison.OrdinalIgnoreCase));

    public bool IsManager =>
        Roles.Any(r => string.Equals(r, "Manager", StringComparison.OrdinalIgnoreCase));

    // Existing DB role 'Employee' represents the Service Technician role.
    public bool IsTechnician =>
        Roles.Any(r =>
            string.Equals(r, "Employee", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(r, "Technician", StringComparison.OrdinalIgnoreCase));

    public bool IsPureTechnician =>
        Roles.Any(r => string.Equals(r, "Technician", StringComparison.OrdinalIgnoreCase));
}
