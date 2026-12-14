namespace CycleMaintenance.Features.Cycles.GetCycle;

public class GetCyclesRequest
{
    public Guid? CustomerId { get; set; }
    public string? Search { get; set; }
    public bool? IsActive { get; set; }
}
