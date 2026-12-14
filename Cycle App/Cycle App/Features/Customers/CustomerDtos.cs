namespace CycleMaintenance.Features.Customers;

public static class CustomerValidationRules
{
    public static readonly HashSet<string> AllowedContactChannels = new(StringComparer.Ordinal)
    {
        "WhatsApp",
        "SMS",
        "Email",
        "Phone"
    };
}

public class CustomerDetailResponse
{
    public Guid Id { get; set; }
    public string? CustomerCode { get; set; }
    public string Name { get; set; } = string.Empty;
    public string PhoneNumber { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? Address { get; set; }
    public string PreferredContactChannel { get; set; } = "WhatsApp";
    public string? Notes { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}

public class PagedCustomersResponse
{
    public List<CustomerDetailResponse> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
}
