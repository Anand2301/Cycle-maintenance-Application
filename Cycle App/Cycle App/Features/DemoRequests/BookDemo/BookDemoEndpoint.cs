using Cycle_App.Data;
using Cycle_App.Services.WhatsApp;
using Dapper;
using FastEndpoints;

namespace Cycle_App.Features.DemoRequests.BookDemo;

public class BookDemoEndpoint : Endpoint<BookDemoRequest, BookDemoResponse>
{
    private readonly IDbConnectionFactory _dbConnectionFactory;
    private readonly IWhatsAppService _whatsAppService;
    private readonly IWhatsAppCloudApiClient _whatsAppCloudApiClient;
    private readonly ILogger<BookDemoEndpoint> _logger;

    public BookDemoEndpoint(
        IDbConnectionFactory dbConnectionFactory,
        IWhatsAppService whatsAppService,
        IWhatsAppCloudApiClient whatsAppCloudApiClient,
        ILogger<BookDemoEndpoint> logger)
    {
        _dbConnectionFactory = dbConnectionFactory;
        _whatsAppService = whatsAppService;
        _whatsAppCloudApiClient = whatsAppCloudApiClient;
        _logger = logger;
    }

    public override void Configure()
    {
        Post("/api/demo-requests");
        AllowAnonymous();
        Options(x => x.RequireRateLimiting("InquiryPolicy"));
    }

    public override async Task HandleAsync(BookDemoRequest request, CancellationToken cancellationToken)
    {
        var name = request.Name.Trim();
        var phone = request.PhoneNumber.Trim();
        var email = string.IsNullOrWhiteSpace(request.Email) ? null : request.Email.Trim();
        var address = string.IsNullOrWhiteSpace(request.Address) ? null : request.Address.Trim();

        // 1. Persist the 4 canonical inquiry fields FIRST so a messaging failure never loses the inquiry.
        using var connection = _dbConnectionFactory.CreateConnection();
        const string sql = """
            INSERT INTO DemoRequests
            (
                Name,
                PhoneNumber,
                Email,
                Address
            )
            VALUES
            (
                @Name,
                @PhoneNumber,
                @Email,
                @Address
            )
            RETURNING Id;
            """;

        var id = await connection.QuerySingleAsync<Guid>(
            new CommandDefinition(sql, new { Name = name, PhoneNumber = phone, Email = email, Address = address }, cancellationToken: cancellationToken));

        // 2. Automatically notify the server-configured workshop WhatsApp recipient when Cloud API is enabled.
        //    Public callers can never supply or override the destination number.
        var correlationId = HttpContext.TraceIdentifier;
        if (_whatsAppCloudApiClient.IsConfigured)
        {
            var notifyResult = await _whatsAppCloudApiClient.SendInquiryNotificationAsync(
                name,
                phone,
                email,
                address,
                correlationId,
                cancellationToken);

            if (!notifyResult.Accepted)
            {
                _logger.LogWarning(
                    "Workshop inquiry WhatsApp notification was not accepted | InquiryId={InquiryId} ErrorCode={ErrorCode} CorrelationId={CorrelationId}",
                    id, notifyResult.ErrorCode, correlationId);
            }
        }
        else
        {
            _logger.LogInformation(
                "Workshop inquiry persisted; WhatsApp Cloud API notification is disabled | InquiryId={InquiryId} CorrelationId={CorrelationId}",
                id, correlationId);
        }

        // Preserve legacy WhatsAppUrl field contract without auto-opening WhatsApp on the client.
        var message = $"""
            New Customer Service Inquiry

            Name : {name}
            Phone: {phone}
            Email: {email ?? "Not provided"}
            Address: {address ?? "Not provided"}

            Please contact the customer to discuss their requirements.
            """;
        var whatsAppUrl = _whatsAppService.GenerateChatUrl("918122562803", message);

        await Send.OkAsync(
            new BookDemoResponse
            {
                Id = id,
                Message = "Your inquiry has been received. Our workshop will contact you.",
                WhatsAppUrl = whatsAppUrl,
            },
            cancellationToken);
    }
}
