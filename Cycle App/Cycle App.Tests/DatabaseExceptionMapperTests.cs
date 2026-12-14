using Cycle_App.Common.Errors;
using Microsoft.AspNetCore.Http;
using Npgsql;

namespace Cycle_App.Tests;

public class DatabaseExceptionMapperTests
{
    private static PostgresException CreatePgEx(string sqlState, string messageText, string? constraint = null, string? detail = null) =>
        new(messageText, "ERROR", "ERROR", sqlState, detail: detail, constraintName: constraint);

    [Theory]
    [InlineData("23505", "duplicate", "ux_users_email", StatusCodes.Status409Conflict, ErrorCodes.DuplicateEmail)]
    [InlineData("23505", "duplicate", "idx_customerprofiles_phone_unique", StatusCodes.Status409Conflict, ErrorCodes.DuplicatePhone)]
    [InlineData("23505", "duplicate", "idx_cycles_serial_unique", StatusCodes.Status409Conflict, ErrorCodes.DuplicateSerialNumber)]
    [InlineData("23503", "fk", null, StatusCodes.Status400BadRequest, ErrorCodes.InvalidReference)]
    [InlineData("23503", "fk", null, StatusCodes.Status409Conflict, ErrorCodes.ResourceInUse, "still referenced")]
    [InlineData("23502", "not null", null, StatusCodes.Status400BadRequest, ErrorCodes.BadRequest)]
    [InlineData("23514", "check", null, StatusCodes.Status400BadRequest, ErrorCodes.ValidationError)]
    public void ExistingSqlStateMappings_ArePreserved(
        string sqlState, string msg, string? constraint, int expectedStatus, string expectedCode, string? detail = null)
    {
        var (status, code, _, _) = DatabaseExceptionMapper.Map(CreatePgEx(sqlState, msg, constraint, detail));
        Assert.Equal(expectedStatus, status);
        Assert.Equal(expectedCode, code);
    }

    [Theory]
    [InlineData("Ticket 123 is permanently locked after completion and cannot be modified, unlocked, or reopened.", StatusCodes.Status409Conflict, ErrorCodes.TicketLocked)]
    [InlineData("Users cannot be physically deleted. Set DeletedAt and IsActive = FALSE instead.", StatusCodes.Status409Conflict, ErrorCodes.HardDeleteProhibited)]
    [InlineData("Phone number \"123\" is invalid. Must conform to international E.164 format (+ followed by 7 to 15 digits).", StatusCodes.Status400BadRequest, ErrorCodes.InvalidPhoneFormat)]
    [InlineData("Assigned user 123 is not an active staff member.", StatusCodes.Status400BadRequest, ErrorCodes.InvalidTechnicianAssignment)]
    [InlineData("Employee 123 is not authorized to work at the ticket's service centre 456.", StatusCodes.Status403Forbidden, ErrorCodes.CrossServiceCenterAssignment)]
    [InlineData("Only active users with the Admin role can cancel appointments.", StatusCodes.Status403Forbidden, ErrorCodes.UnauthorizedCancellation)]
    [InlineData("A cancelled appointment cannot be reopened by changing its status.", StatusCodes.Status409Conflict, ErrorCodes.InvalidStatusTransition)]
    [InlineData("FinalAmount must be a finite non-negative numeric value.", StatusCodes.Status400BadRequest, ErrorCodes.InvalidFinalAmount)]
    public void CanonicalTriggerP0001_MapsSafely(string triggerMsg, int expectedStatus, string expectedCode)
    {
        var (status, code, message, _) = DatabaseExceptionMapper.Map(CreatePgEx(PostgresErrorCodes.RaiseException, triggerMsg));
        Assert.Equal(expectedStatus, status);
        Assert.Equal(expectedCode, code);
        Assert.DoesNotContain("123", message);
    }

    [Fact]
    public void UnknownP0001_ReturnsSafe500WithoutLeakingInternalMessage()
    {
        const string internalSecretMsg = "Unexpected internal trigger failure at secret_table_xyz";
        var (status, code, message, _) = DatabaseExceptionMapper.Map(CreatePgEx(PostgresErrorCodes.RaiseException, internalSecretMsg));
        Assert.Equal(StatusCodes.Status500InternalServerError, status);
        Assert.Equal(ErrorCodes.DatabaseError, code);
        Assert.DoesNotContain("secret_table_xyz", message);
    }
}
