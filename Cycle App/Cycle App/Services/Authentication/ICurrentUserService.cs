namespace CycleMaintenance.Services.Authentication;

public interface ICurrentUserService
{
    Guid UserId { get; }
    string? Email { get; }
    string? Name { get; }
    string? Role { get; }
    IReadOnlyList<string> Roles { get; }
    bool IsAdmin { get; }
    bool IsManager { get; }
    bool IsTechnician { get; }
    bool IsPureTechnician { get; }
}