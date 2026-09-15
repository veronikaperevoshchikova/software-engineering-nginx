using Microsoft.EntityFrameworkCore;
using System.Net;
using System.Text.Json;

var instanceId = Environment.GetEnvironmentVariable("INSTANCE_ID") ?? "unknown";
var hostname = Dns.GetHostName();

var builder = WebApplication.CreateBuilder(args);

// Добавляем DbContext
var connectionString = Environment.GetEnvironmentVariable("DB_CONNECTION_STRING") 
    ?? "Host=db;Database=healthtracker;Username=postgres;Password=postgres";

builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseNpgsql(connectionString));

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddHealthChecks();

// Настройка JSON сериализации
builder.Services.ConfigureHttpJsonOptions(options =>
{
    options.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.CamelCase;
    options.SerializerOptions.WriteIndented = true;
});

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();

// Создаем базу данных и применяем миграции
using (var scope = app.Services.CreateScope())
{
    var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    await dbContext.Database.EnsureCreatedAsync();
    
    // Добавляем начальные данные если их нет
    if (!await dbContext.Users.AnyAsync())
    {
        dbContext.Users.AddRange(
            new User { Name = "Alice", Email = "alice@example.com", InstanceId = "seed" },
            new User { Name = "Bob", Email = "bob@example.com", InstanceId = "seed" },
            new User { Name = "Charlie", Email = "charlie@example.com", InstanceId = "seed" }
        );
        await dbContext.SaveChangesAsync();
        Console.WriteLine($"✅ Seed data added on instance {instanceId}");
    }
}

// Health check - JSON
app.MapGet("/health", () => Results.Json(new { 
    status = "healthy", 
    instance = instanceId,
    hostname = hostname,
    timestamp = DateTime.UtcNow 
}));

// Instance info - JSON
app.MapGet("/instance", async (AppDbContext db) =>
{
    var usersCount = await db.Users.CountAsync();
    return Results.Json(new { 
        instance = instanceId, 
        hostname = hostname, 
        users_count = usersCount,
        service = $"App {instanceId}",
        status = "running"
    });
});

// GET users - JSON
app.MapGet("/api/users", async (AppDbContext db) =>
{
    var users = await db.Users.OrderBy(u => u.Id).ToListAsync();
    Console.WriteLine($"📖 GET /api/users - returned {users.Count} users (Instance: {instanceId})");
    return Results.Json(users);
});

// GET user by id - JSON
app.MapGet("/api/users/{id}", async (int id, AppDbContext db) =>
{
    var user = await db.Users.FindAsync(id);
    if (user == null)
    {
        return Results.Json(new { message = $"User with id {id} not found" }, statusCode: 404);
    }
    return Results.Json(user);
});

// POST user - JSON
app.MapPost("/api/users", async (UserInput input, AppDbContext db) =>
{
    if (string.IsNullOrWhiteSpace(input.Name) || string.IsNullOrWhiteSpace(input.Email))
    {
        return Results.Json(new { error = "Name and Email are required" }, statusCode: 400);
    }
    
    // Проверяем уникальность email
    var existingUser = await db.Users.FirstOrDefaultAsync(u => u.Email == input.Email);
    if (existingUser != null)
    {
        return Results.Json(new { error = $"User with email {input.Email} already exists" }, statusCode: 409);
    }
    
    var user = new User
    {
        Name = input.Name,
        Email = input.Email,
        InstanceId = instanceId,
        CreatedAt = DateTime.UtcNow
    };
    
    db.Users.Add(user);
    await db.SaveChangesAsync();
    
    Console.WriteLine($"✅ POST /api/users - created user '{user.Name}' (ID: {user.Id}) on instance {instanceId}");
    
    return Results.Json(user, statusCode: 201);
});

// PUT user - JSON
app.MapPut("/api/users/{id}", async (int id, UserInput input, AppDbContext db) =>
{
    var user = await db.Users.FindAsync(id);
    if (user == null)
    {
        return Results.Json(new { message = $"User with id {id} not found" }, statusCode: 404);
    }
    
    user.Name = input.Name;
    user.Email = input.Email;
    
    await db.SaveChangesAsync();
    
    Console.WriteLine($"✏️ PUT /api/users/{id} - updated user (Instance: {instanceId})");
    
    return Results.Json(user);
});

// DELETE user - JSON
app.MapDelete("/api/users/{id}", async (int id, AppDbContext db) =>
{
    var user = await db.Users.FindAsync(id);
    if (user == null)
    {
        return Results.Json(new { message = $"User with id {id} not found" }, statusCode: 404);
    }
    
    db.Users.Remove(user);
    await db.SaveChangesAsync();
    
    Console.WriteLine($"🗑️ DELETE /api/users/{id} - deleted user (Instance: {instanceId})");
    
    return Results.Json(new { message = "User deleted successfully", id = id }, statusCode: 200);
});

// Корневой путь - JSON информация вместо HTML
app.MapGet("/", () => Results.Json(new { 
    service = "HealthTracker API",
    version = "1.0.0",
    instance = instanceId,
    endpoints = new[]
    {
        "/swagger - API documentation",
        "/health - Health check",
        "/instance - Instance info",
        "/api/users - Users CRUD operations"
    },
    status = "running"
}));

app.Run("http://0.0.0.0:8080");

// Models
public class User
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public string? InstanceId { get; set; }
}

public class UserInput
{
    public string Name { get; set; } = "";
    public string Email { get; set; } = "";
}

// DbContext
public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }
    
    public DbSet<User> Users { get; set; }
    
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<User>()
            .HasIndex(u => u.Email)
            .IsUnique();
            
        modelBuilder.Entity<User>()
            .Property(u => u.Name)
            .IsRequired()
            .HasMaxLength(100);
            
        modelBuilder.Entity<User>()
            .Property(u => u.Email)
            .IsRequired()
            .HasMaxLength(200);
    }
}