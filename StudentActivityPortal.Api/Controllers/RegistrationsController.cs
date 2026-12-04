using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudentActivityPortal.Api.Data;
using StudentActivityPortal.Api.Dtos.Activities;
using StudentActivityPortal.Api.Models.Entities;

namespace StudentActivityPortal.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class RegistrationsController : ControllerBase
{
    private readonly ApplicationDbContext _context;

    public RegistrationsController(ApplicationDbContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<RegistrationResponseDto>>> GetRegistrations(
        [FromQuery] int? studentId = null,
        [FromQuery] int? activityId = null)
    {
        var query = _context.Registrations.AsNoTracking();
        if (studentId.HasValue)
        {
            query = query.Where(r => r.StudentId == studentId.Value);
        }
        if (activityId.HasValue)
        {
            query = query.Where(r => r.ActivityId == activityId.Value);
        }

        var items = await query
            .OrderByDescending(r => r.RegisteredAt)
            .Select(r => new RegistrationResponseDto
            {
                RegistrationId = r.RegistrationId,
                StudentId = r.StudentId,
                StudentCode = r.Student.StudentCode,
                StudentName = r.Student.User.FullName,
                ActivityId = r.ActivityId,
                ActivityName = r.Activity.ActivityName,
                RegisteredAt = r.RegisteredAt,
                Status = r.Status
            })
            .ToListAsync();

        return Ok(items);
    }

    [HttpPost]
    public async Task<ActionResult<RegistrationResponseDto>> CreateRegistration(
        [FromBody] CreateRegistrationDto dto)
    {
        var activity = await _context.Activities.FindAsync(dto.ActivityId);
        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        if (!await _context.Students.AnyAsync(s => s.StudentId == dto.StudentId))
        {
            return NotFound(new { message = "Không tìm thấy sinh viên." });
        }

        var exists = await _context.Registrations.AnyAsync(
            r => r.StudentId == dto.StudentId
                && r.ActivityId == dto.ActivityId
                && r.Status != "Cancelled");
        if (exists)
        {
            return Conflict(new { message = "Sinh viên đã đăng ký hoạt động này." });
        }

        var activeCount = await _context.Registrations.CountAsync(
            r => r.ActivityId == dto.ActivityId
                && r.Status != "Cancelled"
                && r.Status != "Rejected");
        if (activeCount >= activity.MaxParticipants)
        {
            return BadRequest(new { message = "Hoạt động đã đủ số lượng tham gia." });
        }

        var registration = new Registration
        {
            StudentId = dto.StudentId,
            ActivityId = dto.ActivityId,
            RegisteredAt = DateTime.UtcNow,
            Status = "Pending"
        };

        _context.Registrations.Add(registration);
        await _context.SaveChangesAsync();

        var response = await _context.Registrations
            .AsNoTracking()
            .Where(r => r.RegistrationId == registration.RegistrationId)
            .Select(r => new RegistrationResponseDto
            {
                RegistrationId = r.RegistrationId,
                StudentId = r.StudentId,
                StudentCode = r.Student.StudentCode,
                StudentName = r.Student.User.FullName,
                ActivityId = r.ActivityId,
                ActivityName = r.Activity.ActivityName,
                RegisteredAt = r.RegisteredAt,
                Status = r.Status
            })
            .FirstAsync();

        return Ok(response);
    }

    [HttpPut("{id:int}/status")]
    public async Task<ActionResult<RegistrationResponseDto>> UpdateStatus(
        int id,
        [FromBody] UpdateRegistrationStatusDto dto)
    {
        var registration = await _context.Registrations.FindAsync(id);
        if (registration == null)
        {
            return NotFound(new { message = "Không tìm thấy đăng ký." });
        }

        registration.Status = dto.Status.Trim();
        await _context.SaveChangesAsync();

        var response = await _context.Registrations
            .AsNoTracking()
            .Where(r => r.RegistrationId == id)
            .Select(r => new RegistrationResponseDto
            {
                RegistrationId = r.RegistrationId,
                StudentId = r.StudentId,
                StudentCode = r.Student.StudentCode,
                StudentName = r.Student.User.FullName,
                ActivityId = r.ActivityId,
                ActivityName = r.Activity.ActivityName,
                RegisteredAt = r.RegisteredAt,
                Status = r.Status
            })
            .FirstAsync();

        return Ok(response);
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> DeleteRegistration(int id)
    {
        var registration = await _context.Registrations.FindAsync(id);
        if (registration == null)
        {
            return NotFound(new { message = "Không tìm thấy đăng ký." });
        }

        _context.Registrations.Remove(registration);
        await _context.SaveChangesAsync();

        return NoContent();
    }
}
