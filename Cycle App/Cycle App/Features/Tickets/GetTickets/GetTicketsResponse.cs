namespace CycleMaintenance.Features.Tickets.GetTicket;

public class GetTicketResponse
{
    public Guid Id { get; set; }

    public Guid ServiceCenterId { get; set; }

    public Guid CustomerId { get; set; }

    public Guid CycleId { get; set; }

    public string CustomerName { get; set; } = string.Empty;

    public string? Brand { get; set; }

    public string CycleModel { get; set; } = string.Empty;

    public string? SerialNumber { get; set; }

    public string? CompanyName { get; set; }

    public Guid StatusId { get; set; }

    public string Status { get; set; } = string.Empty;

    public Guid PriorityId { get; set; }

    public string Priority { get; set; } = string.Empty;

    public Guid? AssigneeId { get; set; }

    public string? AssigneeName { get; set; }

    public string ContactPhone { get; set; } = string.Empty;

    public string? ContactEmail { get; set; }

    public string? Description { get; set; }

    public bool IsLocked { get; set; }

    public decimal? FinalAmount { get; set; }

    public DateTime? CompletedAt { get; set; }

    public DateTime? CancelledAt { get; set; }

    public string? CancellationReason { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public string? UpdatedByName { get; set; }

    public string? UDF1 { get; set; }
    public string? UDF2 { get; set; }
    public string? UDF3 { get; set; }
    public string? UDF4 { get; set; }
    public string? UDF5 { get; set; }
    public string? UDF6 { get; set; }
    public string? UDF7 { get; set; }
    public string? UDF8 { get; set; }
    public string? UDF9 { get; set; }
    public string? UDF10 { get; set; }
}

public class PagedTicketsResponse
{
    public List<GetTicketResponse> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public Dictionary<string, int> StatusCounts { get; set; } = new();
    public int Page { get; set; }
    public int PageSize { get; set; }
}
