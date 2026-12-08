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
    public async Task<IActionResult> GetMyNotifications()
    {
        if (!TryGetCurrentUserId(out int userId))
            return Unauthorized();

        var notifications = await _context.NotificationRecipients
            .AsNoTracking()
            .Include(nr => nr.Notification)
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
                ReadAt = nr.ReadAt
            })
            .ToListAsync();

        return Ok(notifications);
    }

    // GET: api/notifications?userId=1
    [HttpGet]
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

        var notifications = await _context.Notifications
            .AsNoTracking()
            .OrderByDescending(n => n.CreatedAt)
            .Select(n => new NotificationResponseDto
            {
                NotificationId = n.NotificationId,
                Title = n.Title,
                Content = n.Content,
                CreatedAt = n.CreatedAt,
                IsRead = n.NotificationRecipients.Any() && n.NotificationRecipients.All(nr => nr.IsRead),
                ReadAt = n.NotificationRecipients
                    .Where(nr => nr.ReadAt != null)
                    .OrderByDescending(nr => nr.ReadAt)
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
    public async Task<ActionResult<NotificationResponseDto>> GetNotification(
        int id,
        [FromQuery] int? userId = null)
    {
        var dto = await _context.Notifications
            .AsNoTracking()
            .Where(n => n.NotificationId == id)
            .Select(n => new NotificationResponseDto
            {
                NotificationId = n.NotificationId,
                Title = n.Title,
                Content = n.Content,
                CreatedAt = n.CreatedAt,
                IsRead = userId.HasValue
                    ? n.NotificationRecipients.Any(nr => nr.UserId == userId.Value && nr.IsRead)
                    : (n.NotificationRecipients.Any() && n.NotificationRecipients.All(nr => nr.IsRead)),
                ReadAt = userId.HasValue
                    ? n.NotificationRecipients
                        .Where(nr => nr.UserId == userId.Value)
                        .Select(nr => nr.ReadAt)
                        .FirstOrDefault()
                    : n.NotificationRecipients
                        .Where(nr => nr.ReadAt != null)
                        .OrderByDescending(nr => nr.ReadAt)
                        .Select(nr => nr.ReadAt)
                        .FirstOrDefault(),
                RecipientCount = n.NotificationRecipients.Count,
                ReadCount = n.NotificationRecipients.Count(nr => nr.IsRead)
            })
            .FirstOrDefaultAsync();

        if (dto == null)
        {
            return NotFound(new { message = "Không tìm thấy thông báo." });
        }

        return Ok(dto);
    }

    // POST: api/notifications
    [HttpPost]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> CreateNotification([FromBody] CreateNotificationDto dto)
    {
        var title = dto.Title?.Trim() ?? string.Empty;
        var content = dto.Content?.Trim() ?? string.Empty;

        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
        {
            return BadRequest(new { message = "Tiêu đề và nội dung không được để trống." });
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

        return Ok(new
        {
            message = $"Đã gửi thông báo đến {targetUserIds.Count} người dùng.",
            notificationId = notification.NotificationId,
            title = notification.Title,
            content = notification.Content,
            createdAt = notification.CreatedAt,
            recipientCount = targetUserIds.Count
        });
    }

    // PUT: api/notifications/5/read
    [HttpPut("{id:int}/read")]
    public async Task<IActionResult> MarkAsRead(int id, [FromQuery] int? userId = null)
    {
        var now = DateTime.UtcNow;

        if (TryGetCurrentUserId(out int currentUserId))
        {
            var recipient = await _context.NotificationRecipients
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

                return Ok(new
                {
                    message = "Đã đánh dấu đã đọc.",
                    notificationRecipientId = recipient.NotificationRecipientId,
                    notificationId = recipient.NotificationId,
                    isRead = recipient.IsRead,
                    readAt = recipient.ReadAt
                });
            }
        }

        var notification = await _context.Notifications
            .Include(n => n.NotificationRecipients)
            .FirstOrDefaultAsync(n => n.NotificationId == id);

        if (notification == null)
        {
            return NotFound(new { message = "Không tìm thấy thông báo." });
        }

        var targets = userId.HasValue
            ? notification.NotificationRecipients.Where(nr => nr.UserId == userId.Value).ToList()
            : notification.NotificationRecipients.ToList();

        foreach (var item in targets)
        {
            if (!item.IsRead)
            {
                item.IsRead = true;
                item.ReadAt = now;
            }
        }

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
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> DeleteNotification(int id)
    {
        var notification = await _context.Notifications
            .Include(n => n.NotificationRecipients)
            .FirstOrDefaultAsync(n => n.NotificationId == id);

        if (notification == null)
        {
            return NotFound(new { message = "Không tìm thấy thông báo." });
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
}