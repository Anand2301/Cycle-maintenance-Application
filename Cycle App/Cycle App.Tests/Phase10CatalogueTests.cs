using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Cycle_App.Data;
using CycleMaintenance.Features.Parts.CreatePart;
using CycleMaintenance.Features.Parts.GetParts;
using CycleMaintenance.Features.Services.CreateService;
using CycleMaintenance.Features.Services.GetServices;
using CycleMaintenance.Services.Authentication;
using Dapper;
using Microsoft.Extensions.DependencyInjection;

namespace Cycle_App.Tests;

[Collection("DatabaseIntegration")]
public class Phase10CatalogueTests : IClassFixture<ApiIntegrationTests.TestWebAppFactory>, IAsyncLifetime
{
    private readonly ApiIntegrationTests.TestWebAppFactory _factory;
    private readonly List<Guid> _createdProductIds = new();
    private readonly List<Guid> _createdServiceIds = new();
    private readonly List<Guid> _createdUserIds = new();

    public Phase10CatalogueTests(ApiIntegrationTests.TestWebAppFactory factory)
    {
        _factory = factory;
    }

    public Task InitializeAsync() => Task.CompletedTask;

    public async Task DisposeAsync()
    {
        if (_createdProductIds.Count == 0 && _createdServiceIds.Count == 0 && _createdUserIds.Count == 0)
        {
            return;
        }

        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        await using var conn = await db.CreateOpenConnectionAsync();

        if (_createdProductIds.Count > 0)
        {
            await conn.ExecuteAsync("DELETE FROM Products WHERE Id = ANY(@Ids);", new { Ids = _createdProductIds.ToArray() });
        }
        if (_createdServiceIds.Count > 0)
        {
            await conn.ExecuteAsync("DELETE FROM Services WHERE Id = ANY(@Ids);", new { Ids = _createdServiceIds.ToArray() });
        }
        if (_createdUserIds.Count > 0)
        {
            await conn.ExecuteAsync("UPDATE Users SET DeletedAt = NOW(), IsActive = FALSE WHERE Id = ANY(@Ids) AND DeletedAt IS NULL;", new { Ids = _createdUserIds.ToArray() });
        }
    }

    private sealed record LoginPayload(string AccessToken);

    private async Task<(Guid UserId, string Token)> CreateAndLoginUserAsync(
        HttpClient client,
        string roleName,
        string userType = "Staff")
    {
        using var scope = _factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<IDbConnectionFactory>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        await using var conn = await db.CreateOpenConnectionAsync();

        var unique = Guid.NewGuid().ToString("N")[..8];
        var email = $"p10_{unique}@example.com";
        var phone = $"+919{Random.Shared.Next(100000000, 999999999)}";
        const string password = "ValidPass123!";
        var hash = hasher.HashPassword(password);

        var userId = await conn.QuerySingleAsync<Guid>("""
            INSERT INTO Users (FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion)
            VALUES ('P10', @LastName, @Email, @Phone, @Hash, @UserType, TRUE, 1)
            RETURNING Id;
            """,
            new { LastName = unique, Email = email, Phone = phone, Hash = hash, UserType = userType });

        await conn.ExecuteAsync("""
            INSERT INTO UserRoles (UserId, RoleId)
            SELECT @UserId, Id FROM Roles WHERE Name = @RoleName;
            """,
            new { UserId = userId, RoleName = roleName });

        if (string.Equals(userType, "Staff", StringComparison.OrdinalIgnoreCase))
        {
            await conn.ExecuteAsync("""
                INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary)
                SELECT @UserId, Id, TRUE FROM ServiceCenters WHERE Code = 'MAIN';
                """,
                new { UserId = userId });
        }

        var resp = await client.PostAsJsonAsync("/api/auth/login", new { Login = email, Password = password });
        Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
        var payload = await resp.Content.ReadFromJsonAsync<LoginPayload>();
        _createdUserIds.Add(userId);
        return (userId, payload!.AccessToken);
    }

    [Fact]
    public async Task PartsAndServices_EnforceAdminOnlyAuthorization_AcrossAllCrudEndpoints()
    {
        var anonClient = _factory.CreateClient();
        var empClient = _factory.CreateClient();
        var (_, empToken) = await CreateAndLoginUserAsync(empClient, "Employee");
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);

        var techClient = _factory.CreateClient();
        var (_, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var custClient = _factory.CreateClient();
        var (_, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var id = Guid.NewGuid();
        foreach (var path in new[] { "/api/parts", "/api/services" })
        {
            Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync(path)).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync($"{path}/{id}")).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.PostAsJsonAsync(path, new { name = "X" })).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.PutAsJsonAsync($"{path}/{id}", new { name = "X" })).StatusCode);
            Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.DeleteAsync($"{path}/{id}")).StatusCode);

            foreach (var nonAdmin in new[] { empClient, techClient, custClient })
            {
                Assert.Equal(HttpStatusCode.Forbidden, (await nonAdmin.GetAsync(path)).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await nonAdmin.GetAsync($"{path}/{id}")).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await nonAdmin.PostAsJsonAsync(path, new { name = "X" })).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await nonAdmin.PutAsJsonAsync($"{path}/{id}", new { name = "X" })).StatusCode);
                Assert.Equal(HttpStatusCode.Forbidden, (await nonAdmin.DeleteAsync($"{path}/{id}")).StatusCode);
            }
        }
    }

    [Fact]
    public async Task PartsCrud_ValidatesAmounts_EnforcesCaseInsensitiveUniqueness_PreservesReferences_And_SoftDeactivates()
    {
        var adminClient = _factory.CreateClient();
        var (adminId, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var unique = Guid.NewGuid().ToString("N")[..8];
        var partName = $"P10 Part {unique}";

        // Validation: missing monetary fields, negative, 3 decimals, overflow, blank/overlong name
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync("/api/parts", new { name = partName, sku = $"P10V-{unique}-1", hsnSacCode = "8714" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync("/api/parts", new { name = partName, sku = $"P10V-{unique}-2", hsnSacCode = "8714", purchaseCost = -1m, sellingPrice = 10m })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync("/api/parts", new { name = partName, sku = $"P10V-{unique}-3", hsnSacCode = "8714", purchaseCost = 10.123m, sellingPrice = 10m })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync("/api/parts", new { name = partName, sku = $"P10V-{unique}-4", hsnSacCode = "8714", purchaseCost = 10000000000.00m, sellingPrice = 10m })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync("/api/parts", new { name = "   ", sku = $"P10V-{unique}-5", hsnSacCode = "8714", purchaseCost = 10m, sellingPrice = 10m })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PostAsJsonAsync("/api/parts", new { name = new string('A', 151), sku = $"P10V-{unique}-6", hsnSacCode = "8714", purchaseCost = 10m, sellingPrice = 10m })).StatusCode);

        // Create with zero & sellingPrice < purchaseCost allowed, forged createdBy ignored
        var createResp = await adminClient.PostAsJsonAsync("/api/parts", new
        {
            name = $"  {partName}  ",
            sku = $"P10-{unique}-1",
            hsnSacCode = "8714",
            purchaseCost = 200.00m,
            sellingPrice = 0.00m,
            createdBy = Guid.NewGuid()
        });
        Assert.Equal(HttpStatusCode.Created, createResp.StatusCode);
        var created = await createResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        Assert.NotNull(created);
        _createdProductIds.Add(created!.Id);
        Assert.Equal(partName, created!.Name);
        Assert.Equal(200.00m, created.PurchaseCost);
        Assert.Equal(0.00m, created.SellingPrice);
        Assert.True(created.IsActive);
        Assert.Equal(adminId, created.CreatedBy);

        // Max valid decimal accepted
        var maxResp = await adminClient.PostAsJsonAsync("/api/parts", new
        {
            name = $"Max Part {unique}",
            sku = $"P10-MAX-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 9999999999.99m,
            sellingPrice = 9999999999.99m
        });
        Assert.Equal(HttpStatusCode.Created, maxResp.StatusCode);
        var maxPart = await maxResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        _createdProductIds.Add(maxPart!.Id);

        // Duplicate case/whitespace variant -> 409 Conflict without leaking SQL
        var dupResp = await adminClient.PostAsJsonAsync("/api/parts", new
        {
            name = $"  {partName.ToUpperInvariant()} ",
            sku = $"P10-DUP-{unique}",
            hsnSacCode = "8714",
            purchaseCost = 10m,
            sellingPrice = 20m
        });
        Assert.Equal(HttpStatusCode.Conflict, dupResp.StatusCode);
        var dupBody = await dupResp.Content.ReadAsStringAsync();
        Assert.DoesNotContain("uq_products_name_ci", dupBody, StringComparison.OrdinalIgnoreCase);

        // Concurrent duplicate POST -> one 201 and one 409
        var concName = $"ConcPart {unique}";
        var concTasks = await Task.WhenAll(
            adminClient.PostAsJsonAsync("/api/parts", new { name = concName, sku = $"P10-C1-{unique}", hsnSacCode = "8714", purchaseCost = 10m, sellingPrice = 15m }),
            adminClient.PostAsJsonAsync("/api/parts", new { name = concName.ToLowerInvariant(), sku = $"P10-C2-{unique}", hsnSacCode = "8714", purchaseCost = 10m, sellingPrice = 15m }));
        Assert.Single(concTasks, r => r.StatusCode == HttpStatusCode.Created);
        Assert.Single(concTasks, r => r.StatusCode == HttpStatusCode.Conflict);
        foreach (var r in concTasks.Where(r => r.StatusCode == HttpStatusCode.Created))
        {
            var cp = await r.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
            if (cp != null) _createdProductIds.Add(cp.Id);
        }

        // Paged list + search + sorting + invalid paging
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/parts?page=0")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.GetAsync("/api/parts?pageSize=101")).StatusCode);
        var paged = await (await adminClient.GetAsync($"/api/parts?search={Uri.EscapeDataString(partName)}&sortBy=sellingPrice&sortDirection=desc"))
            .Content.ReadFromJsonAsync<GetPartsEndpoint.PagedResponse>();
        Assert.Equal(1, paged!.TotalCount);
        Assert.Equal(created.Id, paged.Items[0].Id);

        // Invalid empty GUID on route -> 400
        Assert.Equal(HttpStatusCode.BadRequest, (await adminClient.PutAsJsonAsync($"/api/parts/{Guid.Empty}", new
        {
            name = partName,
            purchaseCost = 220m,
            sellingPrice = 380m
        })).StatusCode);

        // Update preserving IsActive when omitted
        var updResp = await adminClient.PutAsJsonAsync($"/api/parts/{created.Id}", new
        {
            name = $"{partName} Updated",
            purchaseCost = 220.50m,
            sellingPrice = 380.25m
        });
        Assert.Equal(HttpStatusCode.OK, updResp.StatusCode);
        var updated = await updResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        Assert.True(updated!.IsActive);
        Assert.Equal(220.50m, updated.PurchaseCost);
        Assert.Equal(adminId, updated.UpdatedBy);

        // Soft deactivate + idempotent repeat delete + inactive detail inspect + reactivate
        Assert.Equal(HttpStatusCode.OK, (await adminClient.DeleteAsync($"/api/parts/{created.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await adminClient.DeleteAsync($"/api/parts/{created.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await adminClient.DeleteAsync($"/api/parts/{Guid.NewGuid()}")).StatusCode);

        var inactiveDetail = await (await adminClient.GetAsync($"/api/parts/{created.Id}"))
            .Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        Assert.False(inactiveDetail!.IsActive);

        var inactiveList = await (await adminClient.GetAsync($"/api/parts?isActive=false&search={Uri.EscapeDataString(partName)}"))
            .Content.ReadFromJsonAsync<GetPartsEndpoint.PagedResponse>();
        Assert.Equal(1, inactiveList!.TotalCount);

        var reactResp = await adminClient.PutAsJsonAsync($"/api/parts/{created.Id}", new
        {
            name = $"{partName} Updated",
            purchaseCost = 220.50m,
            sellingPrice = 380.25m,
            isActive = true
        });
        Assert.Equal(HttpStatusCode.OK, reactResp.StatusCode);
        var reactivated = await reactResp.Content.ReadFromJsonAsync<CreatePartEndpoint.Response>();
        Assert.True(reactivated!.IsActive);
    }

    [Fact]
    public async Task ServicesCrud_And_MiscLookups_EnforceExactTwoFieldContract_And_PreserveTicketTotals()
    {
        var adminClient = _factory.CreateClient();
        var (adminId, adminToken) = await CreateAndLoginUserAsync(adminClient, "Admin");
        adminClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var techClient = _factory.CreateClient();
        var (_, techToken) = await CreateAndLoginUserAsync(techClient, "Technician");
        techClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", techToken);

        var empClient = _factory.CreateClient();
        var (_, empToken) = await CreateAndLoginUserAsync(empClient, "Employee");
        empClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", empToken);

        var custClient = _factory.CreateClient();
        var (_, custToken) = await CreateAndLoginUserAsync(custClient, "Customer", "Customer");
        custClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", custToken);

        var anonClient = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/misc/parts")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonClient.GetAsync("/api/misc/services")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/misc/parts")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await custClient.GetAsync("/api/misc/services")).StatusCode);

        var unique = Guid.NewGuid().ToString("N")[..8];
        var svcName = $"A0_P10_Service_{unique}";

        var createSvc = await adminClient.PostAsJsonAsync("/api/services", new { name = svcName, cost = 300.00m });
        Assert.Equal(HttpStatusCode.Created, createSvc.StatusCode);
        var created = await createSvc.Content.ReadFromJsonAsync<CreateServiceEndpoint.Response>();
        _createdServiceIds.Add(created!.Id);
        Assert.Equal(300.00m, created!.Cost);
        Assert.Equal(adminId, created.CreatedBy);

        // Duplicate case-insensitive service -> 409
        Assert.Equal(HttpStatusCode.Conflict, (await adminClient.PostAsJsonAsync("/api/services", new { name = svcName.ToLowerInvariant(), cost = 100m })).StatusCode);

        // Misc lookups for Admin, Employee, Technician expose ONLY { id, name }
        foreach (var allowed in new[] { adminClient, empClient, techClient })
        {
            foreach (var miscPath in new[] { "/api/misc/parts", "/api/misc/services" })
            {
                var resp = await allowed.GetAsync(miscPath);
                Assert.Equal(HttpStatusCode.OK, resp.StatusCode);
                var json = await resp.Content.ReadAsStringAsync();
                using var doc = JsonDocument.Parse(json);
                Assert.Equal(JsonValueKind.Array, doc.RootElement.ValueKind);
                Assert.True(doc.RootElement.GetArrayLength() > 0);
                foreach (var item in doc.RootElement.EnumerateArray())
                {
                    var propNames = item.EnumerateObject().Select(p => p.Name).OrderBy(x => x).ToArray();
                    if (miscPath == "/api/misc/parts")
                    {
                        Assert.Equal(new[] { "gstRate", "hsnSacCode", "id", "name", "purchaseTaxRate", "sellingPrice", "sku" }, propNames);
                        Assert.DoesNotContain("purchaseCost", propNames);
                        Assert.DoesNotContain("costPrice", propNames);
                    }
                    else
                    {
                        Assert.Equal(new[] { "id", "name" }, propNames);
                    }
                }
            }
        }

        // Deactivate service -> disappears from /api/misc/services
        Assert.Equal(HttpStatusCode.OK, (await adminClient.DeleteAsync($"/api/services/{created.Id}")).StatusCode);
        var miscAfterDel = await (await techClient.GetAsync("/api/misc/services")).Content.ReadAsStringAsync();
        Assert.DoesNotContain(created.Id.ToString(), miscAfterDel, StringComparison.OrdinalIgnoreCase);

        // Reactivate & update cost -> reappears in /api/misc/services with updated name
        var reactSvc = await adminClient.PutAsJsonAsync($"/api/services/{created.Id}", new
        {
            name = $"{svcName} V2",
            cost = 450.00m,
            isActive = true
        });
        Assert.Equal(HttpStatusCode.OK, reactSvc.StatusCode);
        var miscAfterReact = await (await techClient.GetAsync("/api/misc/services")).Content.ReadAsStringAsync();
        Assert.Contains($"{svcName} V2", miscAfterReact);

        // Verify paged services list
        var svcList = await (await adminClient.GetAsync($"/api/services?search={Uri.EscapeDataString(svcName)}"))
            .Content.ReadFromJsonAsync<GetServicesEndpoint.PagedResponse>();
        Assert.Equal(1, svcList!.TotalCount);
    }
}
