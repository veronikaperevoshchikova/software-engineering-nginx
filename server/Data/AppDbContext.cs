using Microsoft.EntityFrameworkCore;
using HealthTracker.Models;

namespace HealthTracker.Data;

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
            .IsRequired();
            
        modelBuilder.Entity<User>()
            .Property(u => u.Email)
            .IsRequired();
            
        // Seed data
        modelBuilder.Entity<User>().HasData(
            new User { Id = 1, Name = "Alice", Email = "alice@example.com", CreatedAt = DateTime.UtcNow },
            new User { Id = 2, Name = "Bob", Email = "bob@example.com", CreatedAt = DateTime.UtcNow },
            new User { Id = 3, Name = "Charlie", Email = "charlie@example.com", CreatedAt = DateTime.UtcNow }
        );
    }
}