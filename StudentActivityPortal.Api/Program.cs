
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using StudentActivityPortal.Api.Data;

var builder = WebApplication.CreateBuilder(args);

// 1. Register Entity Framework Core
builder.Services.AddDbContext<ApplicationDbContext>(options =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("DefaultConnection")
    )
);

// 2. Register services
builder.Services.AddControllers();
builder.Services.AddOpenApi();

var app = builder.Build();

// 3. Configure HTTP request pipeline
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

app.UseAuthorization();

app.MapControllers();

app.Run();
