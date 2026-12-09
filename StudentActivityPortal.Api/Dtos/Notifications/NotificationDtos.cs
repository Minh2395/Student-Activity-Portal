using System.ComponentModel.DataAnnotations;

namespace StudentActivityPortal.Api.Dtos.Notifications;

public class CreateNotificationDto
{
    [Required(ErrorMessage = "Notification title is required.")]
    [MaxLength(200, ErrorMessage = "Title cannot exceed 200 characters.")]
    public string Title { get; set; } = null!;

    [Required(ErrorMessage = "Notification content is required.")]
    public string Content { get; set; } = null!;

    // If null or empty, send to all active users.
    // Otherwise, send only to the specified user IDs.
    public List<int>? RecipientUserIds { get; set; }

    public List<int>? UserIds { get; set; }
}

public class NotificationResponseDto
{
    public int NotificationRecipientId { get; set; }
    public int NotificationId { get; set; }
    public string Title { get; set; } = null!;
    public string Content { get; set; } = null!;
    public DateTime CreatedAt { get; set; }
    public bool IsRead { get; set; }
    public DateTime? ReadAt { get; set; }
    public int RecipientCount { get; set; }
    public int ReadCount { get; set; }
}
