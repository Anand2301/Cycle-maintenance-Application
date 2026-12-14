namespace Cycle_App.Features.Cycles.CreateCycle;

public class CreateCycleRequest
{
    public Guid CustomerId { get; set; }

    public string Brand { get; set; } = string.Empty;

    public string Model { get; set; } = string.Empty;

    public string SerialNumber { get; set; } = string.Empty;

    public string? BicycleType { get; set; }

    public string? Colour { get; set; }

    public DateOnly? PurchaseDate { get; set; }

    public string? Notes { get; set; }
}
