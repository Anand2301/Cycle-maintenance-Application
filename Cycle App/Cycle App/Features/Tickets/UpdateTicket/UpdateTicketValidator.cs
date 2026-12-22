using FastEndpoints;
using FluentValidation;

namespace Cycle_App.Features.Tickets.UpdateTicket;

public class UpdateTicketValidator : Validator<UpdateTicketRequest>
{
    public UpdateTicketValidator()
    {
        RuleFor(x => x.TicketId)
            .NotEmpty()
            .WithMessage("Ticket ID is required.");


        RuleFor(x => x.Description)
            .MaximumLength(2000)
            .When(x => !string.IsNullOrWhiteSpace(x.Description))
            .WithMessage("Description cannot exceed 2000 characters.");
    }
}
