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

    public NotificationsController(ApplicationDbContext context)
    {
        _context = context;
    }

    // Lấy danh sách thông báo của user đang đăng nhập
    [HttpGet("my")]
    public async Task<IActionResult> GetMyNotifications()
    {
        if (!TryGetCurrentUserId(out int userId))
            return Unauthorized();

        var notifications = await _context.NotificationRecipients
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

    // Đánh dấu 1 thông báo là đã đọc
    [HttpPut("{recipientId:int}/read")]
    public async Task<IActionResult> MarkAsRead(int recipientId)
    {
        if (!TryGetCurrentUserId(out int userId))
            return Unauthorized();

        var recipient = await _context.NotificationRecipients
            .FirstOrDefaultAsync(nr => nr.NotificationRecipientId == recipientId && nr.UserId == userId);

        if (recipient == null)
            return NotFound(new { message = "Không tìm thấy thông báo." });

        if (!recipient.IsRead)
        {
            recipient.IsRead = true;
            recipient.ReadAt = DateTime.UtcNow;
            await _context.SaveChangesAsync();
        }

        return Ok(new { message = "Đã đánh dấu đã đọc." });
    }

    // Admin gửi thông báo mới
    [HttpPost]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> CreateNotification([FromBody] CreateNotificationDto dto)
    {
        var notification = new Notification
        {
            Title = dto.Title.Trim(),
            Content = dto.Content.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        _context.Notifications.Add(notification);
        await _context.SaveChangesAsync();

        List<int> targetUserIds;
        if (dto.RecipientUserIds != null && dto.RecipientUserIds.Count > 0)
        {
            var distinctIds = dto.RecipientUserIds.Distinct().ToList();
            targetUserIds = await _context.Users
                .Where(u => u.IsActive && distinctIds.Contains(u.UserId))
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

        var recipients = targetUserIds.Select(uid => new NotificationRecipient
        {
            NotificationId = notification.NotificationId,
            UserId = uid,
            IsRead = false
        }).ToList();

        _context.NotificationRecipients.AddRange(recipients);
        await _context.SaveChangesAsync();

        return Ok(new
        {
            message = $"Đã gửi thông báo đến {recipients.Count} người dùng.",
            notificationId = notification.NotificationId
        });
    }

    private bool TryGetCurrentUserId(out int userId)
    {
        var userIdClaim = User.FindFirstValue(ClaimTypes.NameIdentifier);
        return int.TryParse(userIdClaim, out userId);
    }
}