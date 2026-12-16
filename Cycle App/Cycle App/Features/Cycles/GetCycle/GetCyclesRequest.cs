namespace CycleMaintenance.Features.Cycles.GetCycle;

public class GetCyclesRequest
{
    public Guid? CustomerId { get; set; }
    public string? Search { get; set; }
    public bool? IsActive { get; set; }
    public int? Page { get; set; }
    public int? PageSize { get; set; }
    public bool? Paged { get; set; }
}
