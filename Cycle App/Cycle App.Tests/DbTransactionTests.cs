using Cycle_App.Data;
using Dapper;
using Microsoft.Extensions.Configuration;

namespace Cycle_App.Tests;

public class DbTransactionTests
{
    private static DbConnectionFactory CreateTestFactory()
    {
        var cs = TestEnvironmentHelper.LoadTestConnectionString();
        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["ConnectionStrings:DefaultConnection"] = cs
            })
            .Build();
        return new DbConnectionFactory(config, TestEnvironmentHelper.CreateHostEnvironment("Testing"));
    }

    [Fact]
    public async Task TransactionCommit_And_ActorIdentity_WorkAndDoNotLeakAcrossPool()
    {
        var factory = CreateTestFactory();
        var actorId = Guid.NewGuid();
        var demoPhone = "+919876500111";
        var uniqueName = $"Tx Test {Guid.NewGuid():N}";

        await using (var conn = await factory.CreateOpenConnectionAsync())
        await using (var tx = await conn.BeginTransactionWithActorAsync(actorId))
        {
            var currentActor = await conn.QuerySingleAsync<string?>(
                "SELECT NULLIF(current_setting('app.current_user_id', true), '');",
                transaction: tx);
            Assert.Equal(actorId.ToString(), currentActor);

            await conn.ExecuteAsync(
                "INSERT INTO public.DemoRequests (Name, PhoneNumber) VALUES (@Name, @Phone);",
                new { Name = uniqueName, Phone = demoPhone },
                transaction: tx);

            await tx.CommitAsync();
        }

        // Pooled connection reuse must NOT retain app.current_user_id
        await using (var conn2 = await factory.CreateOpenConnectionAsync())
        {
            var leakedActor = await conn2.QuerySingleAsync<string?>(
                "SELECT NULLIF(current_setting('app.current_user_id', true), '');");
            Assert.Null(leakedActor);

            var count = await conn2.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM public.DemoRequests WHERE Name = @Name AND PhoneNumber = @Phone;",
                new { Name = uniqueName, Phone = demoPhone });
            Assert.Equal(1, count);
        }
    }

    [Fact]
    public async Task TransactionRollback_DiscardsChanges()
    {
        var factory = CreateTestFactory();
        var demoPhone = "+919876500222";

        await using (var conn = await factory.CreateOpenConnectionAsync())
        await using (var tx = await conn.BeginTransactionWithActorAsync(Guid.NewGuid()))
        {
            await conn.ExecuteAsync(
                "INSERT INTO public.DemoRequests (Name, PhoneNumber) VALUES ('Rollback Test', @Phone);",
                new { Phone = demoPhone },
                transaction: tx);

            await tx.RollbackAsync();
        }

        await using (var conn2 = await factory.CreateOpenConnectionAsync())
        {
            var count = await conn2.QuerySingleAsync<int>(
                "SELECT COUNT(*) FROM public.DemoRequests WHERE PhoneNumber = @Phone;",
                new { Phone = demoPhone });
            Assert.Equal(0, count);
        }
    }
}
