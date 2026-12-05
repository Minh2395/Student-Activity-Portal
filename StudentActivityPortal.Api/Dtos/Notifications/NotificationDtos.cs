using System.ComponentModel.DataAnnotations;

namespace StudentActivityPortal.Api.Dtos.Notifications;

public class CreateNotificationDto
{
    [Required]
    public string Title { get; set; } = null!;

    [Required]
    public string Content { get; set; } = null!;

    // Nếu null hoặc rỗng -> gửi cho TẤT CẢ user đang hoạt động
    // Nếu có danh sách -> chỉ gửi cho các UserId này
    public List<int>? RecipientUserIds { get; set; }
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
}