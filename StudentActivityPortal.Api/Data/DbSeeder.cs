using Microsoft.EntityFrameworkCore;
using StudentActivityPortal.Api.Models.Entities;

namespace StudentActivityPortal.Api.Data;

public static class DbSeeder
{
    public static async Task SeedDefaultAdminAsync(ApplicationDbContext context)
    {
        const string adminUsername = "admin_cntt";
        const string adminEmail = "admin.cntt@portal.local";

        var exists = await context.Users.AnyAsync(
            u => u.Username == adminUsername || u.Email == adminEmail);

        if (exists)
        {
            return;
        }

        var adminUser = new User
        {
            Username = adminUsername,
            Email = adminEmail,
            FullName = "Quản trị viên Khoa CNTT",
            Role = "Admin",
            IsActive = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("Admin@123456")
        };

        context.Users.Add(adminUser);
        await context.SaveChangesAsync();
    }
}