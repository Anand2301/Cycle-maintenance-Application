namespace CycleMaintenance.Features.Cycles.CreateCycle;

public class CreateCycleResponse
{
    public Guid Id { get; set; }

    public Guid CustomerId { get; set; }

    public string Brand { get; set; } = string.Empty;

    public string Model { get; set; } = string.Empty;

    public string BicycleType { get; set; } = "Other";

    public string SerialNumber { get; set; } = string.Empty;

    public string? Colour { get; set; }

    public DateOnly? PurchaseDate { get; set; }

    public string? Notes { get; set; }

    public Guid QrToken { get; set; }

    public bool IsActive { get; set; }

    public DateTime CreatedAt { get; set; }
}
