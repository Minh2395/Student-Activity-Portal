using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudentActivityPortal.Api.Data;
using StudentActivityPortal.Api.Dtos.Notifications;
using StudentActivityPortal.Api.Models.Entities;

namespace StudentActivityPortal.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class NotificationsController : ControllerBase
{
    private readonly ApplicationDbContext _context;
    private readonly ILogger<NotificationsController> _logger;

    public NotificationsController(
        ApplicationDbContext context,
        ILogger<NotificationsController> logger)
    {
        _context = context;
        _logger = logger;
    }

    // GET: api/notifications/my
    [HttpGet("my")]
    public async Task<ActionResult<IEnumerable<NotificationResponseDto>>> GetMyNotifications()
    {
        if (!TryGetCurrentUserId(out int userId))
        {
            return Unauthorized(new { message = "Invalid user token." });
        }

        var notifications = await _context.NotificationRecipients
            .AsNoTracking()
            .Where(nr => nr.UserId == userId)
            .OrderByDescending(nr => nr.Notification.CreatedAt)
            .Select(nr => new NotificationResponseDto
            {
                NotificationRecipientId = nr.NotificationRecipientId,
                NotificationId = nr.NotificationId,
                Title = nr.Notification.Title,
                Content = nr.Notification.Content,
                CreatedAt = nr.Notification.CreatedAt,
                IsRead = nr.IsRead,
                ReadAt = nr.ReadAt,
                RecipientCount = nr.Notification.NotificationRecipients.Count,
                ReadCount = nr.Notification.NotificationRecipients.Count(x => x.IsRead)
            })
            .ToListAsync();

        return Ok(notifications);
    }

    // GET: api/notifications?userId=1
    [HttpGet]
    [Authorize(Roles = "Admin,Organizer")]
    public async Task<ActionResult<IEnumerable<NotificationResponseDto>>> GetNotifications(
        [FromQuery] int? userId = null)
    {
        if (userId.HasValue)
        {
            var userNotifications = await _context.NotificationRecipients
                .AsNoTracking()
                .Where(nr => nr.UserId == userId.Value)
                .OrderByDescending(nr => nr.Notification.CreatedAt)
                .Select(nr => new NotificationResponseDto
                {
                    NotificationRecipientId = nr.NotificationRecipientId,
                    NotificationId = nr.NotificationId,
                    Title = nr.Notification.Title,
                    Content = nr.Notification.Content,
                    CreatedAt = nr.Notification.CreatedAt,
                    IsRead = nr.IsRead,
                    ReadAt = nr.ReadAt,
                    RecipientCount = nr.Notification.NotificationRecipients.Count,
                    ReadCount = nr.Notification.NotificationRecipients.Count(x => x.IsRead)
                })
                .ToListAsync();

            return Ok(userNotifications);
        }

        TryGetCurrentUserId(out int currentUserId);

        var notifications = await _context.Notifications
            .AsNoTracking()
            .OrderByDescending(n => n.CreatedAt)
            .Select(n => new NotificationResponseDto
            {
                NotificationId = n.NotificationId,
                Title = n.Title,
                Content = n.Content,
                CreatedAt = n.CreatedAt,
                IsRead = n.NotificationRecipients.Any(nr => nr.UserId == currentUserId && nr.IsRead),
                ReadAt = n.NotificationRecipients
                    .Where(nr => nr.UserId == currentUserId)
                    .Select(nr => nr.ReadAt)
                    .FirstOrDefault(),
                RecipientCount = n.NotificationRecipients.Count,
                ReadCount = n.NotificationRecipients.Count(nr => nr.IsRead)
            })
            .ToListAsync();

        return Ok(notifications);
    }

    // GET: api/notifications/5
    [HttpGet("{id:int}")]
    public async Task<ActionResult<NotificationResponseDto>> GetNotification(int id)
    {
        if (!TryGetCurrentUserId(out int currentUserId))
        {
            return Unauthorized(new { message = "Invalid user token." });
        }

        if (IsManagerRole())
        {
            var managerDto = await _context.Notifications
                .AsNoTracking()
                .Where(n => n.NotificationId == id)
                .Select(n => new NotificationResponseDto
                {
                    NotificationId = n.NotificationId,
                    Title = n.Title,
                    Content = n.Content,
                    CreatedAt = n.CreatedAt,
                    IsRead = n.NotificationRecipients.Any(nr => nr.UserId == currentUserId && nr.IsRead),
                    ReadAt = n.NotificationRecipients
                        .Where(nr => nr.UserId == currentUserId)
                        .Select(nr => nr.ReadAt)
                        .FirstOrDefault(),
                    RecipientCount = n.NotificationRecipients.Count,
                    ReadCount = n.NotificationRecipients.Count(nr => nr.IsRead)
                })
                .FirstOrDefaultAsync();

            if (managerDto == null)
            {
                return NotFound(new { message = "Notification not found." });
            }

            return Ok(managerDto);
        }

        var recipientDto = await _context.NotificationRecipients
            .AsNoTracking()
            .Where(nr => nr.NotificationId == id && nr.UserId == currentUserId)
            .Select(nr => new NotificationResponseDto
            {
                NotificationRecipientId = nr.NotificationRecipientId,
                NotificationId = nr.NotificationId,
                Title = nr.Notification.Title,
                Content = nr.Notification.Content,
                CreatedAt = nr.Notification.CreatedAt,
                IsRead = nr.IsRead,
                ReadAt = nr.ReadAt,
                RecipientCount = nr.Notification.NotificationRecipients.Count,
                ReadCount = nr.Notification.NotificationRecipients.Count(x => x.IsRead)
            })
            .FirstOrDefaultAsync();

        if (recipientDto == null)
        {
            return NotFound(new { message = "Notification not found." });
        }

        return Ok(recipientDto);
    }

    // POST: api/notifications
    [HttpPost]
    [Authorize(Roles = "Admin,Organizer")]
    public async Task<ActionResult<NotificationResponseDto>> CreateNotification(
        [FromBody] CreateNotificationDto dto)
    {
        var title = dto.Title?.Trim() ?? string.Empty;
        var content = dto.Content?.Trim() ?? string.Empty;

        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
        {
            return BadRequest(new { message = "Title and content cannot be empty." });
        }

        var requestedIds = (dto.RecipientUserIds ?? dto.UserIds)?
            .Distinct()
            .ToList();

        List<int> targetUserIds;
        if (requestedIds != null && requestedIds.Count > 0)
        {
            targetUserIds = await _context.Users
                .Where(u => u.IsActive && requestedIds.Contains(u.UserId))
                .Select(u => u.UserId)
                .ToListAsync();
        }
        else
        {
            targetUserIds = await _context.Users
                .Where(u => u.IsActive)
                .Select(u => u.UserId)
                .ToListAsync();
        }

        var notification = new Notification
        {
            Title = title,
            Content = content,
            CreatedAt = DateTime.UtcNow
        };

        foreach (var uid in targetUserIds)
        {
            notification.NotificationRecipients.Add(new NotificationRecipient
            {
                UserId = uid,
                IsRead = false,
                ReadAt = null
            });
        }

        _context.Notifications.Add(notification);
        await _context.SaveChangesAsync();

        _logger.LogInformation(
            "Notification {NotificationId} created for {RecipientCount} users",
            notification.NotificationId,
            targetUserIds.Count);

        var response = new NotificationResponseDto
        {
            NotificationId = notification.NotificationId,
            Title = notification.Title,
            Content = notification.Content,
            CreatedAt = notification.CreatedAt,
            IsRead = false,
            ReadAt = null,
            RecipientCount = targetUserIds.Count,
            ReadCount = 0
        };

        return CreatedAtAction(
            nameof(GetNotification),
            new { id = notification.NotificationId },
            response);
    }

    // PUT: api/notifications/5/read
    [HttpPut("{id:int}/read")]
    public async Task<ActionResult<NotificationResponseDto>> MarkAsRead(int id)
    {
        if (!TryGetCurrentUserId(out int currentUserId))
        {
            return Unauthorized(new { message = "Invalid user token." });
        }

        var now = DateTime.UtcNow;

        var recipient = await _context.NotificationRecipients
            .Include(nr => nr.Notification)
                .ThenInclude(n => n.NotificationRecipients)
            .FirstOrDefaultAsync(nr =>
                (nr.NotificationRecipientId == id || nr.NotificationId == id) &&
                nr.UserId == currentUserId);

        if (recipient != null)
        {
            if (!recipient.IsRead)
            {
                recipient.IsRead = true;
                recipient.ReadAt = now;
                await _context.SaveChangesAsync();
            }

            return Ok(new NotificationResponseDto
            {
                NotificationRecipientId = recipient.NotificationRecipientId,
                NotificationId = recipient.NotificationId,
                Title = recipient.Notification.Title,
                Content = recipient.Notification.Content,
                CreatedAt = recipient.Notification.CreatedAt,
                IsRead = recipient.IsRead,
                ReadAt = recipient.ReadAt,
                RecipientCount = recipient.Notification.NotificationRecipients.Count,
                ReadCount = recipient.Notification.NotificationRecipients.Count(nr => nr.IsRead)
            });
        }

        if (!IsManagerRole())
        {
            return NotFound(new { message = "Notification recipient record not found." });
        }

        var notification = await _context.Notifications
            .Include(n => n.NotificationRecipients)
            .FirstOrDefaultAsync(n => n.NotificationId == id);

        if (notification == null)
        {
            return NotFound(new { message = "Notification not found." });
        }

        notification.NotificationRecipients.Add(new NotificationRecipient
        {
            UserId = currentUserId,
            IsRead = true,
            ReadAt = now
        });
        await _context.SaveChangesAsync();

        return Ok(new NotificationResponseDto
        {
            NotificationId = notification.NotificationId,
            Title = notification.Title,
            Content = notification.Content,
            CreatedAt = notification.CreatedAt,
            IsRead = true,
            ReadAt = now,
            RecipientCount = notification.NotificationRecipients.Count,
            ReadCount = notification.NotificationRecipients.Count(nr => nr.IsRead)
        });
    }

    // DELETE: api/notifications/5
    [HttpDelete("{id:int}")]
    [Authorize(Roles = "Admin,Organizer")]
    public async Task<IActionResult> DeleteNotification(int id)
    {
        var notification = await _context.Notifications
            .Include(n => n.NotificationRecipients)
            .FirstOrDefaultAsync(n => n.NotificationId == id);

        if (notification == null)
        {
            return NotFound(new { message = "Notification not found." });
        }

        if (notification.NotificationRecipients.Count > 0)
        {
            _context.NotificationRecipients.RemoveRange(notification.NotificationRecipients);
        }

        _context.Notifications.Remove(notification);
        await _context.SaveChangesAsync();

        _logger.LogInformation("Notification {NotificationId} deleted", id);
        return NoContent();
    }

    private bool TryGetCurrentUserId(out int userId)
    {
        var userIdClaim = User.FindFirstValue(ClaimTypes.NameIdentifier);
        return int.TryParse(userIdClaim, out userId);
    }

    private bool IsManagerRole()
    {
        return User.IsInRole("Admin") || User.IsInRole("Organizer");
    }
}
