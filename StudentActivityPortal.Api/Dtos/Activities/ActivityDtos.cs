using System.ComponentModel.DataAnnotations;

namespace StudentActivityPortal.Api.Dtos.Activities;

public class ActivityResponseDto
{
    public int ActivityId { get; set; }
    public int CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public int OrganizerId { get; set; }
    public string ActivityName { get; set; } = null!;
    public string? Description { get; set; }
    public string? Image { get; set; }
    public List<string> Images { get; set; } = new();
    public bool? IsCharged { get; set; }
    public string? Location { get; set; }
    public DateTime StartTime { get; set; }
    public DateTime EndTime { get; set; }
    public DateTime RegistrationDeadline { get; set; }
    public int MaxParticipants { get; set; }
    public int CurrentParticipants { get; set; }
    public string Status { get; set; } = null!;
    public DateTime CreatedAt { get; set; }
}

public class UpsertActivityDto
{
    [Required]
    public int CategoryId { get; set; }

    public int? OrganizerId { get; set; }

    [Required(ErrorMessage = "Tên hoạt động là bắt buộc.")]
    [MaxLength(200)]
    public string ActivityName { get; set; } = null!;

    public string? Description { get; set; }

    [MaxLength(500)]
    public string? Image { get; set; }

    public List<string>? Images { get; set; }

    public bool? IsCharged { get; set; }

    [MaxLength(200)]
    public string? Location { get; set; }

    [Required]
    public DateTime StartTime { get; set; }

    [Required]
    public DateTime EndTime { get; set; }

    [Required]
    public DateTime RegistrationDeadline { get; set; }

    [Range(1, 10000)]
    public int MaxParticipants { get; set; } = 50;

    [MaxLength(30)]
    public string Status { get; set; } = "Published";
}
