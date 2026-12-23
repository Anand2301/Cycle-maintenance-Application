# =============================================================================
# Freewheel Factory — Cycle Maintenance API (.NET 10)
# Build Context: Cycle App/ (Render Root Directory: Cycle App)
# Target Runtime: Linux (glibc-based Debian, linux/amd64 for Render)
# Note: PDF/XLSX generation is 100% pure managed C# (zero native libs required).
#       No migrations, seeds, or remote DB connections occur at build or startup.
# =============================================================================

FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# Copy project file first for deterministic restore layer caching
COPY ["Cycle App/Cycle App.csproj", "Cycle App/"]
RUN dotnet restore "Cycle App/Cycle App.csproj"

# Copy application source only (.dockerignore excludes tests, dumps, secrets, bin/obj)
COPY ["Cycle App/", "Cycle App/"]
RUN dotnet publish "Cycle App/Cycle App.csproj" \
    -c Release \
    -o /app/publish \
    --no-restore \
    /p:UseAppHost=false

# Minimal glibc-based ASP.NET Core 10 runtime image (non-root user 'app', UID 1654)
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app

# Full ICU globalization preserved for currency/date formatting
ENV ASPNETCORE_ENVIRONMENT=Production \
    DOTNET_ENVIRONMENT=Production \
    DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false \
    DOTNET_RUNNING_IN_CONTAINER=true \
    PORT=10000

COPY --from=build /app/publish/ ./

EXPOSE 10000

# Run as built-in non-root 'app' user (no broad chmod/chown, no privileged access)
USER app

# Exec-form entrypoint ensures SIGTERM goes directly to PID 1 for graceful shutdown.
# Program.cs validates and binds http://0.0.0.0:${PORT} at runtime.
ENTRYPOINT ["dotnet", "Cycle App.dll"]
