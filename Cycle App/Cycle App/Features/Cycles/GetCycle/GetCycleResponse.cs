public class GetCyclesResponse
{
    public Guid Id { get; set; }

    public Guid CustomerId { get; set; }

    public string CustomerName { get; set; } = string.Empty;

    public string? Brand { get; set; }

    public string Model { get; set; } = string.Empty;

    public string BicycleType { get; set; } = "Other";

    public string? SerialNumber { get; set; }

    public string? Colour { get; set; }

    public DateOnly? PurchaseDate { get; set; }

    public string? Notes { get; set; }

    public Guid QrToken { get; set; }

    public bool IsActive { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }
}

public class PagedCyclesResponse
{
    public List<GetCyclesResponse> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
}
