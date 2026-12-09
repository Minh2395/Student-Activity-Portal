using System.Text;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.IdentityModel.Tokens;
using StudentActivityPortal.Api.Data;

var builder = WebApplication.CreateBuilder(args);

// 1. Register Entity Framework Core
builder.Services.AddDbContext<ApplicationDbContext>(options =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("DefaultConnection")
    )
);

// 2. Register JWT Authentication
var jwtSettings = builder.Configuration.GetSection("Jwt");
var jwtKey = jwtSettings["Key"];
if (string.IsNullOrWhiteSpace(jwtKey) || Encoding.UTF8.GetByteCount(jwtKey) < 32)
{
    throw new InvalidOperationException("Cấu hình Jwt:Key phải có tối thiểu 32 bytes (khoảng 32 ký tự trở lên).");
}

var key = Encoding.UTF8.GetBytes(jwtKey);
var validIssuer = jwtSettings["Issuer"] ?? throw new InvalidOperationException("Thiếu cấu hình Jwt:Issuer.");
var validAudience = jwtSettings["Audience"] ?? throw new InvalidOperationException("Thiếu cấu hình Jwt:Audience.");

builder.Services.AddAuthentication(options =>
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    options.RequireHttpsMetadata = !builder.Environment.IsDevelopment();
    options.SaveToken = true;
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidateLifetime = true,
        ValidateIssuerSigningKey = true,
        ValidIssuer = validIssuer,
        ValidAudience = validAudience,
        IssuerSigningKey = new SymmetricSecurityKey(key),
        ClockSkew = TimeSpan.Zero
    };
});

// 3. Register services
builder.Services.AddControllers();
builder.Services.AddOpenApi();

var app = builder.Build();

// Seed tài khoản Admin mặc định dùng chung cho nhóm
using (var scope = app.Services.CreateScope())
{
    var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
    await DbSeeder.SeedDefaultAdminAsync(dbContext);
}

// 4. Configure HTTP request pipeline
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.UseHttpsRedirection();

var imagesDir = Path.GetFullPath(
    Path.Combine(app.Environment.ContentRootPath, "..", "student_activity_portal", "assets", "images"));
if (!Directory.Exists(imagesDir))
{
    imagesDir = Path.Combine(app.Environment.ContentRootPath, "wwwroot", "assets", "images");
    Directory.CreateDirectory(imagesDir);
}
app.UseStaticFiles(new StaticFileOptions
{
    FileProvider = new PhysicalFileProvider(imagesDir),
    RequestPath = "/assets/images"
});

app.UseAuthentication(); // Bắt buộc đặt TRƯỚC UseAuthorization
app.UseAuthorization();

app.MapControllers();

app.Run();
