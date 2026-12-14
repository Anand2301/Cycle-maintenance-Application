public class UpdateUserRequest
{
    public Guid Id { get; set; }

    public string FirstName { get; set; } = string.Empty;

    public string? LastName { get; set; }

    public string? Email { get; set; }

    public string PhoneNumber { get; set; } = string.Empty;

    public bool IsActive { get; set; }

    public List<Guid>? RoleIds { get; set; }

    public List<Guid>? GroupIds { get; set; }

    public List<Guid>? ServiceCenterIds { get; set; }

    public Guid? PrimaryServiceCenterId { get; set; }
}
