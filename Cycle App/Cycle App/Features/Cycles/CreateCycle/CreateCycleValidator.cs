using Cycle_App.Features.Cycles.CreateCycle;
using CycleMaintenance.Features.Cycles;
using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Cycles.CreateCycle;

public class CreateCycleValidator : Validator<CreateCycleRequest>
{
    public CreateCycleValidator()
    {
        RuleFor(x => x.CustomerId)
            .NotEmpty()
            .WithMessage("Customer is required.");

        RuleFor(x => x.Brand)
            .NotEmpty()
            .Must(b => !string.IsNullOrWhiteSpace(b))
            .WithMessage("Bicycle brand is required.")
            .MaximumLength(100)
            .WithMessage("Bicycle brand cannot exceed 100 characters.");

        RuleFor(x => x.Model)
            .NotEmpty()
            .Must(m => !string.IsNullOrWhiteSpace(m))
            .WithMessage("Cycle model is required.")
            .MaximumLength(150)
            .WithMessage("Cycle model cannot exceed 150 characters.");

        RuleFor(x => x.SerialNumber)
            .NotEmpty()
            .Must(s => !string.IsNullOrWhiteSpace(s))
            .WithMessage("Serial number is required.")
            .MaximumLength(100)
            .WithMessage("Serial number cannot exceed 100 characters.");

        RuleFor(x => x.BicycleType)
            .Must(t => CycleValidationRules.AllowedBicycleTypes.Contains(t!))
            .When(x => !string.IsNullOrWhiteSpace(x.BicycleType))
            .WithMessage("Bicycle type must be Road, MTB, Hybrid, Gravel, Electric, Kids, or Other.");

        RuleFor(x => x.Colour)
            .MaximumLength(50)
            .When(x => !string.IsNullOrWhiteSpace(x.Colour))
            .WithMessage("Colour cannot exceed 50 characters.");

        RuleFor(x => x.Notes)
            .MaximumLength(2000)
            .When(x => !string.IsNullOrWhiteSpace(x.Notes))
            .WithMessage("Notes cannot exceed 2000 characters.");
    }
}
