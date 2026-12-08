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

    public ActivitiesController(ApplicationDbContext context)
    {
        _context = context;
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

        var activity = new Activity
        {
            CategoryId = dto.CategoryId,
            OrganizerId = organizerId,
            ActivityName = dto.ActivityName.Trim(),
            Description = dto.Description?.Trim(),
            Location = dto.Location?.Trim(),
            StartTime = dto.StartTime,
            EndTime = dto.EndTime,
            RegistrationDeadline = dto.RegistrationDeadline,
            MaxParticipants = dto.MaxParticipants,
            Status = string.IsNullOrWhiteSpace(dto.Status) ? "Published" : dto.Status.Trim(),
            CreatedAt = DateTime.UtcNow
        };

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
        var activity = await _context.Activities.FindAsync(id);
        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        activity.CategoryId = dto.CategoryId;
        activity.ActivityName = dto.ActivityName.Trim();
        activity.Description = dto.Description?.Trim();
        activity.Location = dto.Location?.Trim();
        activity.StartTime = dto.StartTime;
        activity.EndTime = dto.EndTime;
        activity.RegistrationDeadline = dto.RegistrationDeadline;
        activity.MaxParticipants = dto.MaxParticipants;
        activity.Status = string.IsNullOrWhiteSpace(dto.Status) ? activity.Status : dto.Status.Trim();

        await _context.SaveChangesAsync();

        return Ok(await GetActivityDtoById(activity.ActivityId));
    }

    [HttpDelete("{id:int}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> DeleteActivity(int id)
    {
        var activity = await _context.Activities
            .Include(a => a.Registrations)
            .FirstOrDefaultAsync(a => a.ActivityId == id);
        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        if (activity.Registrations.Count > 0)
        {
            _context.Registrations.RemoveRange(activity.Registrations);
        }

        _context.Activities.Remove(activity);
        await _context.SaveChangesAsync();

        return NoContent();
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