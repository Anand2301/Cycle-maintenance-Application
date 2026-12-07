using FastEndpoints;
using FluentValidation;

namespace CycleMaintenance.Features.Authentication.ForgotPassword;

public class ForgotPasswordValidator : Validator<ForgotPasswordRequest>
{
    public ForgotPasswordValidator()
    {
        RuleFor(x => x.Email)
            .NotEmpty()
            .WithMessage("Email is required.")
            .EmailAddress()
            .WithMessage("Please provide a valid email address.")
            .MaximumLength(255)
            .WithMessage("Email cannot exceed 255 characters.");
    }
}
