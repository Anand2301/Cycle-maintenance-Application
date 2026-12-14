namespace Cycle_App.Common.Errors;

/// <summary>
/// Centralized machine-readable error codes used across the API.
/// </summary>
public static class ErrorCodes
{
    // 400 Bad Request
    public const string ValidationError = "VALIDATION_ERROR";
    public const string BadRequest = "BAD_REQUEST";
    public const string InvalidInputFormat = "INVALID_INPUT_FORMAT";
    public const string InvalidToken = "INVALID_TOKEN";
    public const string TokenAlreadyUsed = "TOKEN_ALREADY_USED";
    public const string TokenExpired = "TOKEN_EXPIRED";
    public const string InvalidReference = "INVALID_REFERENCE";
    public const string InvalidPhoneFormat = "INVALID_PHONE_FORMAT";
    public const string InvalidTechnicianAssignment = "INVALID_TECHNICIAN_ASSIGNMENT";
    public const string InvalidFinalAmount = "INVALID_FINAL_AMOUNT";

    // 401 Unauthorized
    public const string Unauthorized = "UNAUTHORIZED";
    public const string InvalidCredentials = "INVALID_CREDENTIALS";
    public const string TokenMissing = "TOKEN_MISSING";
    public const string SessionExpired = "SESSION_EXPIRED";

    // 403 Forbidden
    public const string Forbidden = "FORBIDDEN";
    public const string CrossServiceCenterAssignment = "CROSS_SERVICE_CENTER_ASSIGNMENT";
    public const string UnauthorizedCancellation = "UNAUTHORIZED_CANCELLATION";

    // 404 Not Found
    public const string NotFound = "NOT_FOUND";
    public const string RouteNotFound = "ROUTE_NOT_FOUND";
    public const string UserNotFound = "USER_NOT_FOUND";
    public const string CycleNotFound = "CYCLE_NOT_FOUND";
    public const string TicketNotFound = "TICKET_NOT_FOUND";

    // 405 Method Not Allowed
    public const string MethodNotAllowed = "METHOD_NOT_ALLOWED";

    // 409 Conflict
    public const string Conflict = "CONFLICT";
    public const string DuplicateEmail = "DUPLICATE_EMAIL";
    public const string DuplicatePhone = "DUPLICATE_PHONE";
    public const string DuplicateSerialNumber = "DUPLICATE_SERIAL_NUMBER";
    public const string ResourceInUse = "RESOURCE_IN_USE";
    public const string TicketLocked = "TICKET_LOCKED";
    public const string HardDeleteProhibited = "HARD_DELETE_PROHIBITED";
    public const string InvalidStatusTransition = "INVALID_STATUS_TRANSITION";

    // 429 Too Many Requests
    public const string RateLimitExceeded = "RATE_LIMIT_EXCEEDED";

    // 500 Internal Server Error
    public const string InternalServerError = "INTERNAL_SERVER_ERROR";
    public const string DatabaseError = "DATABASE_ERROR";
    public const string EmailDeliveryFailed = "EMAIL_DELIVERY_FAILED";
    public const string ConfigurationError = "CONFIGURATION_ERROR";
}
