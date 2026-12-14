using Npgsql;

namespace Cycle_App.Common.Errors;

/// <summary>
/// Maps PostgreSQL / Npgsql exceptions to safe, client-facing HTTP status codes and error codes
/// without exposing SQL queries, constraint internals, or connection details.
/// </summary>
public static class DatabaseExceptionMapper
{
    public static (int StatusCode, string Code, string Message, List<ApiErrorDetail>? Details) Map(Exception exception)
    {
        if (exception is PostgresException pgEx)
        {
            return MapPostgresException(pgEx);
        }

        if (exception is NpgsqlException or TimeoutException)
        {
            return (
                StatusCodes.Status500InternalServerError,
                ErrorCodes.DatabaseError,
                "A database error occurred while processing your request. Please try again later.",
                null);
        }

        return (
            StatusCodes.Status500InternalServerError,
            ErrorCodes.InternalServerError,
            "An unexpected error occurred. Please try again later.",
            null);
    }

    private static (int StatusCode, string Code, string Message, List<ApiErrorDetail>? Details) MapPostgresException(
        PostgresException pgEx)
    {
        switch (pgEx.SqlState)
        {
            case PostgresErrorCodes.UniqueViolation:
            {
                var hintSource = $"{pgEx.ConstraintName} {pgEx.Detail}".ToLowerInvariant();

                if (hintSource.Contains("email"))
                {
                    return (
                        StatusCodes.Status409Conflict,
                        ErrorCodes.DuplicateEmail,
                        "A record with this email address already exists.",
                        [
                            new ApiErrorDetail
                            {
                                Field = "email",
                                Code = ErrorCodes.DuplicateEmail,
                                Message = "Email address is already in use."
                            }
                        ]);
                }

                if (hintSource.Contains("phone"))
                {
                    return (
                        StatusCodes.Status409Conflict,
                        ErrorCodes.DuplicatePhone,
                        "A record with this phone number already exists.",
                        [
                            new ApiErrorDetail
                            {
                                Field = "phoneNumber",
                                Code = ErrorCodes.DuplicatePhone,
                                Message = "Phone number is already in use."
                            }
                        ]);
                }

                if (hintSource.Contains("serial"))
                {
                    return (
                        StatusCodes.Status409Conflict,
                        ErrorCodes.DuplicateSerialNumber,
                        "A cycle with this serial number already exists.",
                        [
                            new ApiErrorDetail
                            {
                                Field = "serialNumber",
                                Code = ErrorCodes.DuplicateSerialNumber,
                                Message = "Serial number is already in use."
                            }
                        ]);
                }

                return (
                    StatusCodes.Status409Conflict,
                    ErrorCodes.Conflict,
                    "A resource with the same unique value already exists.",
                    null);
            }

            case PostgresErrorCodes.ForeignKeyViolation:
            {
                var isDeleteReference = (pgEx.Detail ?? pgEx.MessageText)
                    .Contains("still referenced", StringComparison.OrdinalIgnoreCase);

                if (isDeleteReference)
                {
                    return (
                        StatusCodes.Status409Conflict,
                        ErrorCodes.ResourceInUse,
                        "This record cannot be deleted because it is referenced by other records.",
                        null);
                }

                return (
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidReference,
                    "One or more referenced identifiers do not exist or are invalid.",
                    null);
            }

            case PostgresErrorCodes.NotNullViolation:
                return (
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.BadRequest,
                    "A required field is missing.",
                    null);

            case PostgresErrorCodes.CheckViolation:
                return (
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.ValidationError,
                    "One or more values violate data constraints.",
                    null);

            case PostgresErrorCodes.InvalidTextRepresentation:
                return (
                    StatusCodes.Status400BadRequest,
                    ErrorCodes.InvalidInputFormat,
                    "One or more input values have an invalid format.",
                    null);

            case PostgresErrorCodes.RaiseException:
                return MapCanonicalTriggerException(pgEx.MessageText);

            default:
                return (
                    StatusCodes.Status500InternalServerError,
                    ErrorCodes.DatabaseError,
                    "A database error occurred while processing your request. Please try again later.",
                    null);
        }
    }

    private static (int StatusCode, string Code, string Message, List<ApiErrorDetail>? Details) MapCanonicalTriggerException(
        string? messageText)
    {
        var msg = (messageText ?? string.Empty).Trim();

        if (msg.Contains("is permanently locked after completion", StringComparison.OrdinalIgnoreCase) ||
            msg.Contains("Completed ticket", StringComparison.OrdinalIgnoreCase) && msg.Contains("cannot be reopened or modified", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status409Conflict,
                ErrorCodes.TicketLocked,
                "This ticket is permanently locked after completion and cannot be modified or reopened.",
                null);
        }

        if (msg.Contains("cannot be physically deleted", StringComparison.OrdinalIgnoreCase) ||
            msg.Contains("permanently immutable and cannot be updated or deleted", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status409Conflict,
                ErrorCodes.HardDeleteProhibited,
                "This record cannot be permanently deleted or modified.",
                null);
        }

        if (msg.Contains("must conform to international E.164 format", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidPhoneFormat,
                "Phone number must conform to international E.164 format.",
                [
                    new ApiErrorDetail
                    {
                        Field = "phoneNumber",
                        Code = ErrorCodes.InvalidPhoneFormat,
                        Message = "Phone number must conform to international E.164 format."
                    }
                ]);
        }

        if (msg.Contains("is not an active staff member", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidTechnicianAssignment,
                "The selected assignee is not an active staff member.",
                null);
        }

        if (msg.Contains("is not authorized to work at the ticket's service centre", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status403Forbidden,
                ErrorCodes.CrossServiceCenterAssignment,
                "The selected assignee is not authorized for this ticket's service centre.",
                null);
        }

        if (msg.Contains("Only active users with the Admin role can cancel", StringComparison.OrdinalIgnoreCase) ||
            msg.Contains("authenticated administrator actor is required to cancel", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status403Forbidden,
                ErrorCodes.UnauthorizedCancellation,
                "Only an active administrator can cancel this ticket.",
                null);
        }

        if (msg.Contains("cancelled appointment cannot be reopened", StringComparison.OrdinalIgnoreCase) ||
            msg.Contains("cannot be locked unless its status is Completed", StringComparison.OrdinalIgnoreCase) ||
            msg.Contains("must be permanently locked", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status409Conflict,
                ErrorCodes.InvalidStatusTransition,
                "The requested ticket status transition is not permitted.",
                null);
        }

        if (msg.Contains("FinalAmount must be a finite non-negative numeric value", StringComparison.OrdinalIgnoreCase))
        {
            return (
                StatusCodes.Status400BadRequest,
                ErrorCodes.InvalidFinalAmount,
                "Final amount must be a valid non-negative number.",
                null);
        }

        // Unrecognized P0001 errors remain safe 500 Internal Server Errors
        return (
            StatusCodes.Status500InternalServerError,
            ErrorCodes.DatabaseError,
            "A database error occurred while processing your request. Please try again later.",
            null);
    }
}
