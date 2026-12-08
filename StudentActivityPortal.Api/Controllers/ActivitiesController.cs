using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudentActivityPortal.Api.Data;
using StudentActivityPortal.Api.Dtos.Activities;
using StudentActivityPortal.Api.Models.Entities;

namespace StudentActivityPortal.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ActivitiesController : ControllerBase
{
    private readonly ApplicationDbContext _context;
    private readonly IWebHostEnvironment _env;

    public ActivitiesController(ApplicationDbContext context, IWebHostEnvironment env)
    {
        _context = context;
        _env = env;
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<ActivityResponseDto>>> GetActivities(
        [FromQuery] int? categoryId = null)
    {
        var query = _context.Activities.AsNoTracking();
        if (categoryId.HasValue)
        {
            query = query.Where(a => a.CategoryId == categoryId.Value);
        }

        var activities = await query
            .OrderByDescending(a => a.StartTime)
            .Select(a => new ActivityResponseDto
            {
                ActivityId = a.ActivityId,
                CategoryId = a.CategoryId,
                CategoryName = a.Category.CategoryName,
                OrganizerId = a.OrganizerId,
                ActivityName = a.ActivityName,
                Description = a.Description,
                Image = a.Image,
                Images = a.ActivityImages
                    .OrderBy(i => i.ImageId)
                    .Select(i => i.ImagePath)
                    .ToList(),
                IsCharged = a.IsCharged,
                Location = a.Location,
                StartTime = a.StartTime,
                EndTime = a.EndTime,
                RegistrationDeadline = a.RegistrationDeadline,
                MaxParticipants = a.MaxParticipants,
                CurrentParticipants = a.Registrations.Count(
                    r => r.Status != "Cancelled" && r.Status != "Rejected"),
                Status = a.Status,
                CreatedAt = a.CreatedAt
            })
            .ToListAsync();

        return Ok(activities);
    }

    [HttpGet("{id:int}")]
    public async Task<ActionResult<ActivityResponseDto>> GetActivity(int id)
    {
        var activity = await _context.Activities
            .AsNoTracking()
            .Where(a => a.ActivityId == id)
            .Select(a => new ActivityResponseDto
            {
                ActivityId = a.ActivityId,
                CategoryId = a.CategoryId,
                CategoryName = a.Category.CategoryName,
                OrganizerId = a.OrganizerId,
                ActivityName = a.ActivityName,
                Description = a.Description,
                Image = a.Image,
                Images = a.ActivityImages
                    .OrderBy(i => i.ImageId)
                    .Select(i => i.ImagePath)
                    .ToList(),
                IsCharged = a.IsCharged,
                Location = a.Location,
                StartTime = a.StartTime,
                EndTime = a.EndTime,
                RegistrationDeadline = a.RegistrationDeadline,
                MaxParticipants = a.MaxParticipants,
                CurrentParticipants = a.Registrations.Count(
                    r => r.Status != "Cancelled" && r.Status != "Rejected"),
                Status = a.Status,
                CreatedAt = a.CreatedAt
            })
            .FirstOrDefaultAsync();

        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        return Ok(activity);
    }

    private string GetImagesDirectory()
    {
        var targetDir = Path.GetFullPath(
            Path.Combine(_env.ContentRootPath, "..", "student_activity_portal", "assets", "images"));
        if (!Directory.Exists(targetDir))
        {
            targetDir = Path.Combine(_env.ContentRootPath, "wwwroot", "assets", "images");
            Directory.CreateDirectory(targetDir);
        }
        return targetDir;
    }

    private async Task DeletePhysicalImagesIfUnusedAsync(IEnumerable<string> imagePaths)
    {
        var targetDir = GetImagesDirectory();
        foreach (var path in imagePaths.Where(p => !string.IsNullOrWhiteSpace(p)).Distinct())
        {
            var stillUsed = await _context.ActivityImages.AnyAsync(i => i.ImagePath == path);
            if (stillUsed) continue;

            var fileName = Path.GetFileName(path);
            if (string.IsNullOrWhiteSpace(fileName)) continue;

            var fullPath = Path.Combine(targetDir, fileName);
            if (System.IO.File.Exists(fullPath))
            {
                System.IO.File.Delete(fullPath);
            }
        }
    }

    [HttpPost("upload-images")]
    public async Task<ActionResult<List<string>>> UploadImages([FromForm] List<IFormFile> files)
    {
        if (files == null || files.Count == 0)
        {
            return BadRequest(new { message = "Vui lòng chọn ít nhất một hình ảnh." });
        }

        var targetDir = GetImagesDirectory();

        var savedPaths = new List<string>();
        foreach (var file in files)
        {
            if (file.Length == 0) continue;
            var originalName = Path.GetFileName(file.FileName);
            var ext = Path.GetExtension(originalName);
            var baseName = Path.GetFileNameWithoutExtension(originalName);
            if (string.IsNullOrWhiteSpace(baseName)) baseName = "image";
            var safeName = $"{baseName}{ext}";
            var fullPath = Path.Combine(targetDir, safeName);
            if (System.IO.File.Exists(fullPath))
            {
                safeName = $"{baseName}_{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()}{ext}";
                fullPath = Path.Combine(targetDir, safeName);
            }

            await using var stream = new FileStream(fullPath, FileMode.Create);
            await file.CopyToAsync(stream);
            savedPaths.Add($"assets/images/{safeName}");
        }

        return Ok(savedPaths);
    }

    [HttpDelete("images")]
    public async Task<IActionResult> DeleteUploadedImage([FromQuery] string path)
    {
        if (string.IsNullOrWhiteSpace(path))
        {
            return BadRequest(new { message = "Đường dẫn ảnh không hợp lệ." });
        }

        await DeletePhysicalImagesIfUnusedAsync(new[] { path.Trim() });
        return NoContent();
    }

    [HttpPost]
    [Authorize(Roles = "Admin")]
    public async Task<ActionResult<ActivityResponseDto>> CreateActivity(
        [FromBody] UpsertActivityDto dto)
    {
        if (!await _context.ActivityCategories.AnyAsync(c => c.CategoryId == dto.CategoryId))
        {
            return BadRequest(new { message = "Danh mục không tồn tại." });
        }

        var claimUserIdStr = User.FindFirstValue(ClaimTypes.NameIdentifier);
        int? tokenUserId = int.TryParse(claimUserIdStr, out var parsedId) ? parsedId : null;

        var organizerId = dto.OrganizerId
            ?? tokenUserId
            ?? await _context.Users
                .OrderBy(u => u.UserId)
                .Select(u => u.UserId)
                .FirstOrDefaultAsync();

        if (organizerId == 0)
        {
            return BadRequest(new { message = "Không tìm thấy người tổ chức hợp lệ." });
        }

        var imagePaths = NormalizeImages(dto.Images, dto.Image);

        var activity = new Activity
        {
            CategoryId = dto.CategoryId,
            OrganizerId = organizerId,
            ActivityName = dto.ActivityName.Trim(),
            Description = dto.Description?.Trim(),
            Image = imagePaths.FirstOrDefault(),
            IsCharged = dto.IsCharged,
            Location = dto.Location?.Trim(),
            StartTime = dto.StartTime,
            EndTime = dto.EndTime,
            RegistrationDeadline = dto.RegistrationDeadline,
            MaxParticipants = dto.MaxParticipants,
            Status = string.IsNullOrWhiteSpace(dto.Status) ? "Published" : dto.Status.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        foreach (var path in imagePaths)
        {
            activity.ActivityImages.Add(new ActivityImage
            {
                ImagePath = path,
                CreatedAt = DateTime.UtcNow
            });
        }

        _context.Activities.Add(activity);
        await _context.SaveChangesAsync();

        return CreatedAtAction(
            nameof(GetActivity),
            new { id = activity.ActivityId },
            await GetActivityDtoById(activity.ActivityId));
    }

    [HttpPut("{id:int}")]
    [Authorize(Roles = "Admin")]
    public async Task<ActionResult<ActivityResponseDto>> UpdateActivity(
        int id,
        [FromBody] UpsertActivityDto dto)
    {
        var activity = await _context.Activities
            .Include(a => a.ActivityImages)
            .FirstOrDefaultAsync(a => a.ActivityId == id);
        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        activity.CategoryId = dto.CategoryId;
        activity.ActivityName = dto.ActivityName.Trim();
        activity.Description = dto.Description?.Trim();
        activity.IsCharged = dto.IsCharged;
        activity.Location = dto.Location?.Trim();
        activity.StartTime = dto.StartTime;
        activity.EndTime = dto.EndTime;
        activity.RegistrationDeadline = dto.RegistrationDeadline;
        activity.MaxParticipants = dto.MaxParticipants;
        activity.Status = string.IsNullOrWhiteSpace(dto.Status) ? activity.Status : dto.Status.Trim();

        var removedPaths = new List<string>();
        if (dto.Images != null || dto.Image != null)
        {
            var imagePaths = NormalizeImages(dto.Images, dto.Image);
            removedPaths = activity.ActivityImages
                .Select(i => i.ImagePath)
                .Where(p => !imagePaths.Contains(p))
                .ToList();

            if (activity.ActivityImages.Count > 0)
            {
                _context.ActivityImages.RemoveRange(activity.ActivityImages);
            }
            activity.Image = imagePaths.FirstOrDefault();
            foreach (var path in imagePaths)
            {
                activity.ActivityImages.Add(new ActivityImage
                {
                    ImagePath = path,
                    CreatedAt = DateTime.UtcNow
                });
            }
        }

        await _context.SaveChangesAsync();
        await DeletePhysicalImagesIfUnusedAsync(removedPaths);

        return Ok(await GetActivityDtoById(activity.ActivityId));
    }

    [HttpDelete("{id:int}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> DeleteActivity(int id)
    {
        var activity = await _context.Activities
            .Include(a => a.Registrations)
            .Include(a => a.ActivityImages)
            .FirstOrDefaultAsync(a => a.ActivityId == id);
        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        var imagePathsToDelete = activity.ActivityImages
            .Select(i => i.ImagePath)
            .ToList();
        if (!string.IsNullOrWhiteSpace(activity.Image) && !imagePathsToDelete.Contains(activity.Image))
        {
            imagePathsToDelete.Add(activity.Image);
        }

        if (activity.ActivityImages.Count > 0)
        {
            _context.ActivityImages.RemoveRange(activity.ActivityImages);
        }

        if (activity.Registrations.Count > 0)
        {
            _context.Registrations.RemoveRange(activity.Registrations);
        }

        _context.Activities.Remove(activity);
        await _context.SaveChangesAsync();
        await DeletePhysicalImagesIfUnusedAsync(imagePathsToDelete);

        return NoContent();
    }

    private static List<string> NormalizeImages(List<string>? images, string? fallbackImage)
    {
        var result = new List<string>();
        if (images != null)
        {
            foreach (var img in images)
            {
                var trimmed = img?.Trim();
                if (!string.IsNullOrWhiteSpace(trimmed) && !result.Contains(trimmed))
                {
                    result.Add(trimmed);
                }
            }
        }
        else if (!string.IsNullOrWhiteSpace(fallbackImage))
        {
            result.Add(fallbackImage.Trim());
        }
        return result;
    }

    private async Task<ActivityResponseDto?> GetActivityDtoById(int id)
    {
        return await _context.Activities
            .AsNoTracking()
            .Where(a => a.ActivityId == id)
            .Select(a => new ActivityResponseDto
            {
                ActivityId = a.ActivityId,
                CategoryId = a.CategoryId,
                CategoryName = a.Category.CategoryName,
                OrganizerId = a.OrganizerId,
                ActivityName = a.ActivityName,
                Description = a.Description,
                Image = a.Image,
                Images = a.ActivityImages
                    .OrderBy(i => i.ImageId)
                    .Select(i => i.ImagePath)
                    .ToList(),
                IsCharged = a.IsCharged,
                Location = a.Location,
                StartTime = a.StartTime,
                EndTime = a.EndTime,
                RegistrationDeadline = a.RegistrationDeadline,
                MaxParticipants = a.MaxParticipants,
                CurrentParticipants = a.Registrations.Count(
                    r => r.Status != "Cancelled" && r.Status != "Rejected"),
                Status = a.Status,
                CreatedAt = a.CreatedAt
            })
            .FirstOrDefaultAsync();
    }
}