using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.ServiceHistory;

public class ServiceHistoryItemDto
{
    public Guid Id { get; set; }
    public Guid TicketId { get; set; }
    public Guid CycleId { get; set; }
    public Guid CustomerId { get; set; }
    public Guid? TechnicianId { get; set; }
    public Guid CompletedBy { get; set; }
    public Guid StatusId { get; set; }
    public string Status { get; set; } = string.Empty;
    public decimal FinalAmount { get; set; }
    public string ServiceDescription { get; set; } = string.Empty;
    public string? Diagnosis { get; set; }
    public string? WorkPerformed { get; set; }
    public string? CompletionNotes { get; set; }
    public string? ServiceNotes { get; set; }
    public DateTime ServiceDate { get; set; }
    public DateOnly? NextServiceDate { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string? CustomerPhone { get; set; }
    public string? CycleBrand { get; set; }
    public string CycleModel { get; set; } = string.Empty;
    public string? CycleSerialNumber { get; set; }
    public string? TechnicianName { get; set; }
    public string CompletedByName { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

public class PagedServiceHistoryResponse
{
    public List<ServiceHistoryItemDto> Items { get; set; } = [];
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalCount { get; set; }
}

public class ServiceHistoryQueryRequest
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public class ServiceHistoryQueryValidator : Validator<ServiceHistoryQueryRequest>
{
    public ServiceHistoryQueryValidator()
    {
        RuleFor(x => x.Page).GreaterThanOrEqualTo(1);
        RuleFor(x => x.PageSize).InclusiveBetween(1, 100);
    }
}
