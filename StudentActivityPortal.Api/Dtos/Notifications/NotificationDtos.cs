using System.ComponentModel.DataAnnotations;

namespace StudentActivityPortal.Api.Dtos.Notifications;

public class CreateNotificationDto
{
    [Required(ErrorMessage = "Tiêu đề thông báo là bắt buộc.")]
    [MaxLength(200, ErrorMessage = "Tiêu đề tối đa 200 ký tự.")]
    public string Title { get; set; } = null!;

    [Required(ErrorMessage = "Nội dung thông báo là bắt buộc.")]
    public string Content { get; set; } = null!;

    // Nếu null hoặc rỗng -> gửi cho TẤT CẢ user đang hoạt động
    // Nếu có danh sách -> chỉ gửi cho các UserId này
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