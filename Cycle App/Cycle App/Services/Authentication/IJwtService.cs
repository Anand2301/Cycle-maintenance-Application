namespace CycleMaintenance.Services.Authentication;

public interface IJwtService
{
    string GenerateToken(
        Guid userId,
        string? email,
        string firstName,
        IEnumerable<string> roles,
        int tokenVersion = 1);

    string GenerateCustomerToken(
        Guid customerId,
        string customerName,
        int tokenVersion = 1);
}