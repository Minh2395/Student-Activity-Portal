using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudentActivityPortal.Api.Data;
using StudentActivityPortal.Api.Dtos.Activities;
using StudentActivityPortal.Api.Models.Entities;

namespace StudentActivityPortal.Api.Controllers;

public class RegisterCurrentUserDto
{
    public int ActivityId { get; set; }
    public int? UserId { get; set; }
}

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class RegistrationsController : ControllerBase
{
    private readonly ApplicationDbContext _context;

    public RegistrationsController(ApplicationDbContext context)
    {
        _context = context;
    }

    private static readonly HashSet<string> AllowedStatuses = new(StringComparer.OrdinalIgnoreCase)
    {
        "Pending",
        "Approved",
        "Rejected",
        "Attended"
    };

    private int? GetCurrentUserId()
    {
        var userIdClaim =
            User.FindFirstValue(ClaimTypes.NameIdentifier) ??
            User.FindFirstValue("sub") ??
            User.FindFirstValue("userId");

        return int.TryParse(userIdClaim, out var id) ? id : null;
    }

    private static IQueryable<RegistrationResponseDto> ProjectToDto(IQueryable<Registration> query)
    {
        return query.Select(r => new RegistrationResponseDto
        {
            RegistrationId = r.RegistrationId,
            StudentId = r.StudentId,
            StudentCode = r.Student.StudentCode,
            StudentName = r.Student.User.FullName,
            ActivityId = r.ActivityId,
            ActivityName = r.Activity.ActivityName,
            RegisteredAt = r.RegisteredAt,
            Status = r.Status,
            IsPayed = r.IsPayed,
            IsCharged = r.Activity.IsCharged
        });
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<RegistrationResponseDto>>> GetRegistrations(
        [FromQuery] int? studentId = null,
        [FromQuery] int? activityId = null)
    {
        var query = _context.Registrations.AsNoTracking();

        if (!User.IsInRole("Admin"))
        {
            var currentUserId = GetCurrentUserId();
            if (!currentUserId.HasValue)
            {
                return Unauthorized(new { message = "Không xác định được tài khoản đang đăng nhập." });
            }
            query = query.Where(r => r.Student.UserId == currentUserId.Value);
        }
        else if (studentId.HasValue)
        {
            query = query.Where(r => r.StudentId == studentId.Value);
        }

        if (activityId.HasValue)
        {
            query = query.Where(r => r.ActivityId == activityId.Value);
        }

        var items = await ProjectToDto(query.OrderByDescending(r => r.RegisteredAt))
            .ToListAsync();

        return Ok(items);
    }

    [HttpPost]
    [Authorize(Roles = "Admin")]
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
                && r.ActivityId == dto.ActivityId);
        if (exists)
        {
            return Conflict(new { message = "Sinh viên đã đăng ký hoạt động này." });
        }

        var activeCount = await _context.Registrations.CountAsync(
            r => r.ActivityId == dto.ActivityId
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
            Status = "Pending",
            IsPayed = false
        };

        _context.Registrations.Add(registration);
        await _context.SaveChangesAsync();

        var response = await ProjectToDto(
            _context.Registrations.AsNoTracking().Where(r => r.RegistrationId == registration.RegistrationId))
            .FirstAsync();

        return Ok(response);
    }

    [HttpPost("me")]
    public async Task<ActionResult<RegistrationResponseDto>> CreateRegistrationForCurrentUser(
        [FromBody] RegisterCurrentUserDto dto)
    {
        var activity = await _context.Activities.FindAsync(dto.ActivityId);
        if (activity == null)
        {
            return NotFound(new { message = "Không tìm thấy hoạt động." });
        }

        int? resolvedUserId = GetCurrentUserId() ?? dto.UserId;

        if (!resolvedUserId.HasValue)
        {
            return Unauthorized(new { message = "Không xác định được tài khoản đang đăng nhập." });
        }

        var student = await _context.Students
            .FirstOrDefaultAsync(s => s.UserId == resolvedUserId.Value);

        if (student == null)
        {
            var user = await _context.Users.FindAsync(resolvedUserId.Value);
            if (user == null)
            {
                return NotFound(new { message = "Không tìm thấy tài khoản người dùng." });
            }

            student = new Student
            {
                UserId = user.UserId,
                StudentCode = $"SV{user.UserId:D5}"
            };
            _context.Students.Add(student);
            await _context.SaveChangesAsync();
        }

        var exists = await _context.Registrations.AnyAsync(
            r => r.StudentId == student.StudentId
                && r.ActivityId == dto.ActivityId);
        if (exists)
        {
            return Conflict(new { message = "Bạn đã đăng ký hoạt động này." });
        }

        var activeCount = await _context.Registrations.CountAsync(
            r => r.ActivityId == dto.ActivityId
                && r.Status != "Rejected");
        if (activeCount >= activity.MaxParticipants)
        {
            return BadRequest(new { message = "Hoạt động đã đủ số lượng tham gia." });
        }

        var registration = new Registration
        {
            StudentId = student.StudentId,
            ActivityId = dto.ActivityId,
            RegisteredAt = DateTime.UtcNow,
            Status = "Pending",
            IsPayed = false
        };

        _context.Registrations.Add(registration);
        await _context.SaveChangesAsync();

        var response = await ProjectToDto(
            _context.Registrations.AsNoTracking().Where(r => r.RegistrationId == registration.RegistrationId))
            .FirstAsync();

        return Ok(response);
    }

    [HttpPut("{id:int}/status")]
    [Authorize(Roles = "Admin")]
    public async Task<ActionResult<RegistrationResponseDto>> UpdateStatus(
        int id,
        [FromBody] UpdateRegistrationStatusDto dto)
    {
        var trimmedStatus = dto.Status.Trim();
        if (!AllowedStatuses.Contains(trimmedStatus))
        {
            return BadRequest(new
            {
                message = "Trạng thái không hợp lệ. Chỉ chấp nhận: Pending, Approved, Rejected, Attended."
            });
        }

        var registration = await _context.Registrations.FindAsync(id);
        if (registration == null)
        {
            return NotFound(new { message = "Không tìm thấy đăng ký." });
        }

        registration.Status = trimmedStatus;
        await _context.SaveChangesAsync();

        var response = await ProjectToDto(
            _context.Registrations.AsNoTracking().Where(r => r.RegistrationId == id))
            .FirstAsync();

        return Ok(response);
    }

    [HttpPost("{id:int}/pay")]
    public async Task<IActionResult> SimulatePayment(int id)
    {
        var registration = await _context.Registrations
            .Include(r => r.Activity)
            .Include(r => r.Student)
            .FirstOrDefaultAsync(r => r.RegistrationId == id);

        if (registration == null)
        {
            return NotFound(new { message = "Không tìm thấy đăng ký." });
        }

        if (!User.IsInRole("Admin") && !User.IsInRole("Organizer"))
        {
            var currentUserId = GetCurrentUserId();
            if (!currentUserId.HasValue || registration.Student.UserId != currentUserId.Value)
            {
                return Forbid();
            }
        }

        if (registration.Activity.IsCharged != true)
        {
            return BadRequest(new { message = "Hoạt động này miễn phí, không cần thanh toán." });
        }

        if (registration.Status == "Rejected")
        {
            return BadRequest(new { message = "Không thể thanh toán cho đăng ký đã bị từ chối." });
        }

        if (registration.IsPayed)
        {
            return BadRequest(new { message = "Đăng ký này đã được thanh toán." });
        }

        var transactionCode = $"SIM-{Guid.NewGuid().ToString("N")[..12].ToUpperInvariant()}";
        var paidAt = DateTime.UtcNow;

        registration.IsPayed = true;
        await _context.SaveChangesAsync();

        return Ok(new
        {
            registrationId = registration.RegistrationId,
            status = registration.Status,
            isPayed = registration.IsPayed,
            paymentMethod = "VietQR",
            transactionCode,
            paidAt
        });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> DeleteRegistration(int id)
    {
        var registration = await _context.Registrations
            .Include(r => r.Student)
            .FirstOrDefaultAsync(r => r.RegistrationId == id);
        if (registration == null)
        {
            return NotFound(new { message = "Không tìm thấy đăng ký." });
        }

        if (!User.IsInRole("Admin"))
        {
            var currentUserId = GetCurrentUserId();
            if (!currentUserId.HasValue || registration.Student.UserId != currentUserId.Value)
            {
                return Forbid();
            }
        }

        _context.Registrations.Remove(registration);
        await _context.SaveChangesAsync();

        return NoContent();
    }
}