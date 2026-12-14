namespace CycleMaintenance.Features.Users.CreateUser;

public class CreateUserRequest
{
    public string FirstName { get; set; } = string.Empty;
    public string? LastName { get; set; }
    public string? Email { get; set; }
    public string PhoneNumber { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;

    public List<Guid> RoleIds { get; set; } = [];
    public List<Guid> GroupIds { get; set; } = [];
    public List<Guid>? ServiceCenterIds { get; set; }
    public Guid? PrimaryServiceCenterId { get; set; }
}
